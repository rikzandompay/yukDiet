use std::{
    collections::HashSet,
    sync::{Arc, Mutex as StdMutex},
};

use axum::{
    Router,
    extract::{DefaultBodyLimit, FromRef, Request},
    http::{HeaderValue, Method, header},
    middleware::{Next, from_fn},
    response::Response,
};
use sqlx::PgPool;
use tower_http::cors::CorsLayer;
use uuid::Uuid;

use crate::{
    config::AppConfig,
    middleware::{auth::JwtSecret, rate_limit::RateLimiter},
    services::{fcm::FcmService, gemini::GeminiService, google_auth::GoogleAuthVerifier},
};

pub mod config;
pub mod domain;
pub mod error;
pub mod middleware;
pub mod routes;
pub mod services;

#[derive(Clone)]
pub struct AppState {
    pub pool: PgPool,
    pub jwt_secret: JwtSecret,
    pub google: GoogleAuthVerifier,
    pub gemini: GeminiService,
    pub fcm: FcmService,
    pub rate_limiter: RateLimiter,
    pub ai_in_flight: Arc<StdMutex<HashSet<Uuid>>>,
    pub allowed_origins: Vec<String>,
}

impl FromRef<AppState> for JwtSecret {
    fn from_ref(state: &AppState) -> Self {
        state.jwt_secret.clone()
    }
}

impl FromRef<AppState> for PgPool {
    fn from_ref(state: &AppState) -> Self {
        state.pool.clone()
    }
}

impl AppState {
    pub fn from_config(pool: PgPool, cfg: &AppConfig) -> Self {
        let http = reqwest::Client::new();
        Self {
            pool,
            jwt_secret: JwtSecret(cfg.jwt_secret.clone()),
            google: GoogleAuthVerifier::new(http.clone(), cfg.google_client_ids.clone()),
            gemini: GeminiService::new(
                http.clone(),
                cfg.gemini_api_key.clone(),
                cfg.gemini_model.clone(),
            ),
            fcm: FcmService::from_config(http, cfg),
            rate_limiter: RateLimiter::new(),
            ai_in_flight: Arc::new(StdMutex::new(HashSet::new())),
            allowed_origins: cfg.allowed_origins.clone(),
        }
    }
}

async fn security_headers(req: Request, next: Next) -> Response {
    let is_api = req.uri().path().starts_with("/api/");
    let mut resp = next.run(req).await;
    let headers = resp.headers_mut();
    headers.insert(
        header::X_CONTENT_TYPE_OPTIONS,
        HeaderValue::from_static("nosniff"),
    );
    headers.insert(header::X_FRAME_OPTIONS, HeaderValue::from_static("DENY"));
    headers.insert(
        header::REFERRER_POLICY,
        HeaderValue::from_static("no-referrer"),
    );
    if is_api {
        headers.insert(header::CACHE_CONTROL, HeaderValue::from_static("no-store"));
    }
    resp
}

pub fn build_router(state: AppState) -> Router {
    let origins: Vec<HeaderValue> = state
        .allowed_origins
        .iter()
        .filter_map(|o| HeaderValue::from_str(o).ok())
        .collect();

    let cors = CorsLayer::new()
        .allow_origin(origins)
        .allow_methods([Method::GET, Method::POST, Method::PUT, Method::DELETE])
        .allow_headers([header::AUTHORIZATION, header::CONTENT_TYPE]);

    Router::new()
        .merge(routes::router())
        .layer(DefaultBodyLimit::max(64 * 1024))
        .layer(from_fn(security_headers))
        .layer(cors)
        .with_state(state)
}

#[cfg(test)]
mod tests {
    use super::*;
    use axum::{
        body::Body,
        http::{Request, StatusCode},
    };
    use tower::ServiceExt;

    fn test_state() -> AppState {
        let pool = PgPool::connect_lazy("postgres://user:pass@localhost:5432/yukdiet").unwrap();
        AppState {
            pool,
            jwt_secret: JwtSecret("0123456789abcdef0123456789abcdef".to_string()),
            google: GoogleAuthVerifier::new(reqwest::Client::new(), vec!["test-client".into()]),
            gemini: GeminiService::new(
                reqwest::Client::new(),
                String::new(),
                "gemini-3.8-flash".into(),
            ),
            fcm: FcmService::unconfigured(reqwest::Client::new()),
            rate_limiter: RateLimiter::new(),
            ai_in_flight: Arc::new(StdMutex::new(HashSet::new())),
            allowed_origins: vec![],
        }
    }

    #[tokio::test]
    async fn test_health_endpoint_ok_and_security_headers() {
        let app = build_router(test_state());
        let resp = app
            .oneshot(
                Request::builder()
                    .uri("/health")
                    .header("origin", "https://evil.example")
                    .body(Body::empty())
                    .unwrap(),
            )
            .await
            .unwrap();
        assert_eq!(resp.status(), StatusCode::OK);
        assert_eq!(
            resp.headers().get("x-content-type-options").unwrap(),
            "nosniff"
        );
        assert_eq!(resp.headers().get("x-frame-options").unwrap(), "DENY");
        assert!(resp.headers().get("access-control-allow-origin").is_none());
    }

    #[tokio::test]
    async fn test_protected_endpoint_requires_jwt() {
        let app = build_router(test_state());
        let resp = app
            .oneshot(
                Request::builder()
                    .uri("/api/v1/dashboard")
                    .body(Body::empty())
                    .unwrap(),
            )
            .await
            .unwrap();
        assert_eq!(resp.status(), StatusCode::UNAUTHORIZED);
        assert_eq!(resp.headers().get("cache-control").unwrap(), "no-store");
    }

    #[tokio::test]
    async fn test_test_push_requires_jwt() {
        let app = build_router(test_state());
        let resp = app
            .oneshot(
                Request::builder()
                    .method("POST")
                    .uri("/api/v1/notifications/test-push")
                    .body(Body::empty())
                    .unwrap(),
            )
            .await
            .unwrap();
        assert_eq!(resp.status(), StatusCode::UNAUTHORIZED);
    }

    #[tokio::test]
    async fn test_oversized_body_rejected_with_413() {
        let app = build_router(test_state());
        let big_body = vec![b'a'; 70 * 1024];
        let resp = app
            .oneshot(
                Request::builder()
                    .method("POST")
                    .uri("/api/v1/auth/google")
                    .header("content-type", "application/json")
                    .body(Body::from(big_body))
                    .unwrap(),
            )
            .await
            .unwrap();
        assert_eq!(resp.status(), StatusCode::PAYLOAD_TOO_LARGE);
    }
}
