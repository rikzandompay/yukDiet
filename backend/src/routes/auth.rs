use std::time::Duration;

use axum::{
    Json,
    extract::State,
    http::{HeaderMap, StatusCode},
};
use uuid::Uuid;

use crate::{
    AppState,
    domain::models::{AuthResponse, AuthUserDto, GoogleAuthRequest},
    error::AppError,
    middleware::auth::{AuthUser, issue_jwt},
};

fn extract_client_ip(headers: &HeaderMap) -> String {
    if let Some(xff) = headers.get("x-forwarded-for").and_then(|v| v.to_str().ok())
        && let Some(first) = xff.split(',').next().map(str::trim).filter(|s| !s.is_empty())
    {
        return first.to_string();
    }
    if let Some(real_ip) = headers.get("x-real-ip").and_then(|v| v.to_str().ok()) {
        let trimmed = real_ip.trim();
        if !trimmed.is_empty() {
            return trimmed.to_string();
        }
    }
    "unknown".to_string()
}

pub async fn google_sign_in(
    State(state): State<AppState>,
    headers: HeaderMap,
    Json(req): Json<GoogleAuthRequest>,
) -> Result<Json<AuthResponse>, AppError> {
    let client_ip = extract_client_ip(&headers);
    if !state
        .rate_limiter
        .check(&format!("auth:{client_ip}"), 15, Duration::from_secs(60))
        .await
    {
        return Err(AppError::RateLimit(
            "Terlalu banyak percobaan masuk. Coba beberapa saat lagi.".to_string(),
        ));
    }

    let id_token = req.id_token.trim();
    if id_token.is_empty() || id_token.len() > 8192 {
        return Err(AppError::Validation(
            "Google ID token tidak valid.".to_string(),
        ));
    }

    let verified = state.google.verify_id_token(id_token).await?;

    let row: (Uuid, String, Option<String>, Option<String>, i32) = sqlx::query_as(
        "INSERT INTO public.users (google_sub, email, full_name, avatar_url)
         VALUES ($1, $2, $3, $4)
         ON CONFLICT (google_sub) DO UPDATE
         SET email = EXCLUDED.email,
             full_name = COALESCE(EXCLUDED.full_name, public.users.full_name),
             avatar_url = COALESCE(EXCLUDED.avatar_url, public.users.avatar_url),
             updated_at = NOW()
         RETURNING id, email, full_name, avatar_url, token_version",
    )
    .bind(&verified.sub)
    .bind(&verified.email)
    .bind(&verified.name)
    .bind(&verified.picture)
    .fetch_one(&state.pool)
    .await?;

    let has_profile: bool = sqlx::query_scalar(
        "SELECT EXISTS(SELECT 1 FROM public.user_profiles WHERE user_id = $1)",
    )
    .bind(row.0)
    .fetch_one(&state.pool)
    .await?;

    let access_token = issue_jwt(row.0, &row.1, row.4, &state.jwt_secret.0)?;

    Ok(Json(AuthResponse {
        access_token,
        user: AuthUserDto {
            id: row.0,
            email: row.1,
            full_name: row.2,
            avatar_url: row.3,
            has_profile,
        },
    }))
}

pub async fn me(
    State(state): State<AppState>,
    auth: AuthUser,
) -> Result<Json<AuthUserDto>, AppError> {
    let row: Option<(Uuid, String, Option<String>, Option<String>)> = sqlx::query_as(
        "SELECT id, email, full_name, avatar_url FROM public.users WHERE id = $1",
    )
    .bind(auth.user_id)
    .fetch_optional(&state.pool)
    .await?;

    let Some(row) = row else {
        return Err(AppError::Unauthorized(
            "Sesi berakhir atau pengguna tidak ditemukan.".to_string(),
        ));
    };

    let has_profile: bool = sqlx::query_scalar(
        "SELECT EXISTS(SELECT 1 FROM public.user_profiles WHERE user_id = $1)",
    )
    .bind(auth.user_id)
    .fetch_one(&state.pool)
    .await?;

    Ok(Json(AuthUserDto {
        id: row.0,
        email: row.1,
        full_name: row.2,
        avatar_url: row.3,
        has_profile,
    }))
}

pub async fn logout(
    State(state): State<AppState>,
    auth: AuthUser,
) -> Result<StatusCode, AppError> {
    let mut tx = state.pool.begin().await?;
    sqlx::query(
        "UPDATE public.users
         SET token_version = token_version + 1, updated_at = NOW()
         WHERE id = $1",
    )
    .bind(auth.user_id)
    .execute(&mut *tx)
    .await?;

    sqlx::query("DELETE FROM public.user_device_tokens WHERE user_id = $1")
        .bind(auth.user_id)
        .execute(&mut *tx)
        .await?;

    tx.commit().await?;
    Ok(StatusCode::NO_CONTENT)
}
