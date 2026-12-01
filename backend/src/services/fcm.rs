use std::{fs, sync::Arc, time::Duration};

use chrono::{Timelike, Utc};
use chrono_tz::Tz;
use jsonwebtoken::{Algorithm, EncodingKey, Header, encode};
use serde::{Deserialize, Serialize};
use serde_json::json;
use sqlx::PgPool;
use tokio::sync::RwLock;
use uuid::Uuid;

use crate::{config::AppConfig, domain::nutrition::is_within_quiet_hours, error::AppError};

const FCM_SCOPE: &str = "https://www.googleapis.com/auth/firebase.messaging";
const DEFAULT_TOKEN_URI: &str = "https://oauth2.googleapis.com/token";

#[derive(Clone, Debug, Deserialize)]
pub struct ServiceAccountCredentials {
    pub project_id: String,
    pub client_email: String,
    pub private_key: String,
    pub token_uri: Option<String>,
}

#[derive(Clone)]
struct CachedToken {
    token: String,
    expires_at_epoch: i64,
}

#[derive(Serialize)]
struct GoogleJwtClaims<'a> {
    iss: &'a str,
    scope: &'a str,
    aud: &'a str,
    iat: i64,
    exp: i64,
}

#[derive(Deserialize)]
struct OAuthTokenResponse {
    access_token: String,
    expires_in: i64,
}

#[derive(Clone)]
pub struct FcmService {
    http: reqwest::Client,
    project_id: Option<String>,
    static_access_token: Option<String>,
    service_account: Option<ServiceAccountCredentials>,
    cached_token: Arc<RwLock<Option<CachedToken>>>,
}

impl FcmService {
    pub fn from_config(http: reqwest::Client, cfg: &AppConfig) -> Self {
        let mut service_account = None;

        if let Some(raw_json) = &cfg.fcm_service_account_json {
            match serde_json::from_str::<ServiceAccountCredentials>(raw_json) {
                Ok(creds) => service_account = Some(creds),
                Err(e) => tracing::warn!(error = %e, "FCM_SERVICE_ACCOUNT_JSON tidak valid"),
            }
        } else if let Some(path) = &cfg.fcm_service_account_path {
            match fs::read_to_string(path) {
                Ok(content) => match serde_json::from_str::<ServiceAccountCredentials>(&content) {
                    Ok(creds) => service_account = Some(creds),
                    Err(e) => tracing::warn!(error = %e, %path, "Format service account JSON tidak valid"),
                },
                Err(_) => tracing::info!(%path, "File FCM service account belum ditemukan; push server nonaktif kecuali token statis tersedia"),
            }
        }

        let project_id = cfg
            .fcm_project_id
            .clone()
            .or_else(|| service_account.as_ref().map(|sa| sa.project_id.clone()));

        Self {
            http,
            project_id,
            static_access_token: cfg.fcm_access_token.clone(),
            service_account,
            cached_token: Arc::new(RwLock::new(None)),
        }
    }

    pub fn unconfigured(http: reqwest::Client) -> Self {
        Self {
            http,
            project_id: None,
            static_access_token: None,
            service_account: None,
            cached_token: Arc::new(RwLock::new(None)),
        }
    }

    pub fn is_configured(&self) -> bool {
        self.project_id.is_some()
            && (self.service_account.is_some() || self.static_access_token.is_some())
    }

    async fn resolve_access_token(&self) -> Option<String> {
        if let Some(sa) = &self.service_account {
            let now = Utc::now().timestamp();
            {
                let guard = self.cached_token.read().await;
                if let Some(cached) = guard.as_ref()
                    && cached.expires_at_epoch > now + 300
                {
                    return Some(cached.token.clone());
                }
            }

            if let Ok(fresh) = self.fetch_oauth_token(sa).await {
                let token_val = fresh.token.clone();
                let mut guard = self.cached_token.write().await;
                *guard = Some(fresh);
                return Some(token_val);
            }
        }

        self.static_access_token.clone()
    }

    async fn fetch_oauth_token(
        &self,
        sa: &ServiceAccountCredentials,
    ) -> Result<CachedToken, AppError> {
        let assertion = build_google_jwt_assertion(sa, Utc::now().timestamp())?;
        let token_uri = sa.token_uri.as_deref().unwrap_or(DEFAULT_TOKEN_URI);
        let body = format!(
            "grant_type=urn%3Aietf%3Aparams%3Aoauth%3Agrant-type%3Ajwt-bearer&assertion={assertion}"
        );

        let resp = self
            .http
            .post(token_uri)
            .header("Content-Type", "application/x-www-form-urlencoded")
            .timeout(Duration::from_secs(10))
            .body(body)
            .send()
            .await
            .map_err(|_| AppError::Upstream("Gagal meminta OAuth2 token FCM.".to_string()))?;

        if !resp.status().is_success() {
            return Err(AppError::Upstream(
                "OAuth2 Google menolak service account FCM.".to_string(),
            ));
        }

        let parsed = resp
            .json::<OAuthTokenResponse>()
            .await
            .map_err(|_| AppError::Upstream("Respons OAuth2 FCM tidak valid.".to_string()))?;

        let now = Utc::now().timestamp();
        Ok(CachedToken {
            token: parsed.access_token,
            expires_at_epoch: now + parsed.expires_in,
        })
    }

    pub async fn send_push_to_user(
        &self,
        pool: &PgPool,
        user_id: Uuid,
        title: &str,
        body: &str,
        route: &str,
        bypass_quiet_hours: bool,
    ) -> Result<usize, AppError> {
        let Some(project_id) = &self.project_id else {
            return Ok(0);
        };
        let Some(access_token) = self.resolve_access_token().await else {
            return Ok(0);
        };

        if !bypass_quiet_hours {
            let tz_pref: Option<(String, String, String)> = sqlx::query_as(
                "SELECT up.timezone, np.quiet_hours_start, np.quiet_hours_end
                 FROM public.user_profiles up
                 JOIN public.notification_preferences np ON np.user_id = up.user_id
                 WHERE up.user_id = $1",
            )
            .bind(user_id)
            .fetch_optional(pool)
            .await?;

            if let Some((tz_name, q_start, q_end)) = tz_pref {
                let tz: Tz = tz_name.parse().unwrap_or(chrono_tz::Asia::Jakarta);
                let local_now = Utc::now().with_timezone(&tz);
                let mins = (local_now.hour() * 60 + local_now.minute()) as i32;
                if is_within_quiet_hours(mins, &q_start, &q_end) {
                    return Ok(0);
                }
            }
        }

        let tokens: Vec<(String,)> =
            sqlx::query_as("SELECT fcm_token FROM public.user_device_tokens WHERE user_id = $1")
                .bind(user_id)
                .fetch_all(pool)
                .await?;

        if tokens.is_empty() {
            return Ok(0);
        }

        let url = format!("https://fcm.googleapis.com/v1/projects/{project_id}/messages:send");
        let mut sent = 0usize;

        for (token,) in tokens {
            let payload = build_fcm_message_payload(&token, title, body, route);

            let res = self
                .http
                .post(&url)
                .bearer_auth(&access_token)
                .timeout(Duration::from_secs(10))
                .json(&payload)
                .send()
                .await;

            if let Ok(r) = res {
                let status = r.status();
                if status.is_success() {
                    sent += 1;
                } else if status.as_u16() == 404 || status.as_u16() == 400 {
                    let body_text = r.text().await.unwrap_or_default();
                    if status.as_u16() == 404
                        || body_text.contains("UNREGISTERED")
                        || body_text.contains("registration token is not a valid FCM registration token")
                    {
                        let _ = sqlx::query(
                            "DELETE FROM public.user_device_tokens WHERE user_id = $1 AND fcm_token = $2",
                        )
                        .bind(user_id)
                        .bind(&token)
                        .execute(pool)
                        .await;
                    }
                }
            }
        }

        Ok(sent)
    }
}

pub fn build_fcm_message_payload(
    token: &str,
    title: &str,
    body: &str,
    route: &str,
) -> serde_json::Value {
    json!({
        "message": {
            "token": token,
            "notification": {
                "title": title,
                "body": body,
            },
            "data": {
                "route": route,
            },
            "android": {
                "priority": "high",
                "notification": {
                    "channel_id": "fcm_updates_v2",
                    "notification_priority": "PRIORITY_MAX",
                    "visibility": "PUBLIC",
                    "sound": "default",
                }
            }
        }
    })
}

pub fn build_google_jwt_assertion(
    sa: &ServiceAccountCredentials,
    now_epoch: i64,
) -> Result<String, AppError> {
    let aud = sa.token_uri.as_deref().unwrap_or(DEFAULT_TOKEN_URI);
    let claims = GoogleJwtClaims {
        iss: &sa.client_email,
        scope: FCM_SCOPE,
        aud,
        iat: now_epoch,
        exp: now_epoch + 3600,
    };

    let key = EncodingKey::from_rsa_pem(sa.private_key.as_bytes()).map_err(|_| {
        AppError::Internal("Private key RSA pada FCM service account tidak valid.".to_string())
    })?;

    encode(&Header::new(Algorithm::RS256), &claims, &key)
        .map_err(|_| AppError::Internal("Gagal menandatangani JWT service account FCM.".to_string()))
}

#[cfg(test)]
mod tests {
    use super::*;

    fn base_cfg() -> AppConfig {
        AppConfig {
            database_url: "postgres://localhost/test".into(),
            port: 8080,
            jwt_secret: "0123456789abcdef0123456789abcdef".into(),
            google_client_ids: vec![],
            gemini_api_key: String::new(),
            gemini_model: "gemini-3.8-flash".into(),
            fcm_project_id: None,
            fcm_access_token: None,
            fcm_service_account_path: None,
            fcm_service_account_json: None,
            allowed_origins: vec![],
        }
    }

    #[test]
    fn test_service_account_json_parsing_and_configured_flag() {
        let sa_json = r#"{
            "project_id": "yukdiet-647e8",
            "client_email": "firebase-adminsdk@yukdiet-647e8.iam.gserviceaccount.com",
            "private_key": "not-a-real-pem"
        }"#;

        let mut cfg = base_cfg();
        cfg.fcm_service_account_json = Some(sa_json.to_string());
        let fcm = FcmService::from_config(reqwest::Client::new(), &cfg);
        assert!(fcm.is_configured());
        assert_eq!(fcm.project_id.as_deref(), Some("yukdiet-647e8"));
    }

    #[test]
    fn test_unconfigured_fcm_returns_false() {
        let fcm = FcmService::unconfigured(reqwest::Client::new());
        assert!(!fcm.is_configured());
    }

    #[test]
    fn test_invalid_pem_rejected_cleanly() {
        let sa = ServiceAccountCredentials {
            project_id: "yukdiet-647e8".into(),
            client_email: "firebase-adminsdk@yukdiet-647e8.iam.gserviceaccount.com".into(),
            private_key: "INVALID_PEM".into(),
            token_uri: None,
        };
        let res = build_google_jwt_assertion(&sa, 1_700_000_000);
        assert!(res.is_err());
    }

    #[test]
    fn test_build_fcm_payload_sets_high_priority_public_and_v2_channel() {
        let payload = build_fcm_message_payload(
            "dev-token-1",
            "Waktunya makan siang!",
            "Catat menumu.",
            "/log-food",
        );
        assert_eq!(payload["message"]["token"], "dev-token-1");
        assert_eq!(payload["message"]["android"]["priority"], "high");
        assert_eq!(
            payload["message"]["android"]["notification"]["channel_id"],
            "fcm_updates_v2"
        );
        assert_eq!(
            payload["message"]["android"]["notification"]["notification_priority"],
            "PRIORITY_MAX"
        );
        assert_eq!(
            payload["message"]["android"]["notification"]["visibility"],
            "PUBLIC"
        );
        assert_eq!(
            payload["message"]["android"]["notification"]["sound"],
            "default"
        );
    }
}
