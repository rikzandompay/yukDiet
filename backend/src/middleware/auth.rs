use axum::{
    extract::{FromRef, FromRequestParts},
    http::{StatusCode, header::AUTHORIZATION, request::Parts},
};
use chrono::{Duration, Utc};
use jsonwebtoken::{Algorithm, DecodingKey, EncodingKey, Header, Validation, decode, encode};
use serde::{Deserialize, Serialize};
use sqlx::PgPool;
use uuid::Uuid;

use crate::error::AppError;

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct JwtClaims {
    pub sub: Uuid,
    pub email: String,
    #[serde(default = "default_ver")]
    pub ver: i32,
    pub exp: usize,
    pub iat: usize,
}

fn default_ver() -> i32 {
    1
}

#[derive(Debug, Clone)]
pub struct AuthUser {
    pub user_id: Uuid,
    pub email: String,
}

#[derive(Clone)]
pub struct JwtSecret(pub String);

pub fn issue_jwt(
    user_id: Uuid,
    email: &str,
    token_version: i32,
    secret: &str,
) -> Result<String, AppError> {
    let now = Utc::now();
    let exp = now + Duration::days(7);
    let claims = JwtClaims {
        sub: user_id,
        email: email.to_string(),
        ver: token_version,
        iat: now.timestamp() as usize,
        exp: exp.timestamp() as usize,
    };
    encode(
        &Header::new(Algorithm::HS256),
        &claims,
        &EncodingKey::from_secret(secret.as_bytes()),
    )
    .map_err(|_| AppError::Internal("Gagal membuat token sesi.".to_string()))
}

pub fn verify_jwt_claims(token: &str, secret: &str) -> Result<JwtClaims, AppError> {
    let mut validation = Validation::new(Algorithm::HS256);
    validation.validate_exp = true;
    validation.leeway = 5;
    let data = decode::<JwtClaims>(
        token,
        &DecodingKey::from_secret(secret.as_bytes()),
        &validation,
    )
    .map_err(|_| AppError::Unauthorized("Sesi tidak valid atau sudah berakhir.".to_string()))?;

    Ok(data.claims)
}

impl<S> FromRequestParts<S> for AuthUser
where
    S: Send + Sync,
    JwtSecret: FromRef<S>,
    PgPool: FromRef<S>,
{
    type Rejection = (StatusCode, AppError);

    async fn from_request_parts(parts: &mut Parts, state: &S) -> Result<Self, Self::Rejection> {
        let secret = JwtSecret::from_ref(state);
        let pool = PgPool::from_ref(state);
        let auth_header = parts
            .headers
            .get(AUTHORIZATION)
            .and_then(|v| v.to_str().ok())
            .ok_or_else(|| {
                (
                    StatusCode::UNAUTHORIZED,
                    AppError::Unauthorized("Header Authorization wajib disertakan.".to_string()),
                )
            })?;

        let token = auth_header.strip_prefix("Bearer ").ok_or_else(|| {
            (
                StatusCode::UNAUTHORIZED,
                AppError::Unauthorized("Format token harus Bearer <token>.".to_string()),
            )
        })?;

        let claims = verify_jwt_claims(token.trim(), &secret.0)
            .map_err(|err| (StatusCode::UNAUTHORIZED, err))?;

        let db_ver: Option<(i32,)> =
            sqlx::query_as("SELECT token_version FROM public.users WHERE id = $1")
                .bind(claims.sub)
                .fetch_optional(&pool)
                .await
                .map_err(|_| {
                    (
                        StatusCode::INTERNAL_SERVER_ERROR,
                        AppError::Internal("Gagal memverifikasi sesi.".to_string()),
                    )
                })?;

        let Some((current_ver,)) = db_ver else {
            return Err((
                StatusCode::UNAUTHORIZED,
                AppError::Unauthorized("Akun tidak ditemukan atau sesi berakhir.".to_string()),
            ));
        };

        if current_ver != claims.ver {
            return Err((
                StatusCode::UNAUTHORIZED,
                AppError::Unauthorized("Sesi telah dicabut. Silakan masuk ulang.".to_string()),
            ));
        }

        Ok(AuthUser {
            user_id: claims.sub,
            email: claims.email,
        })
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    const TEST_SECRET: &str = "0123456789abcdef0123456789abcdef";

    #[test]
    fn test_issue_and_verify_jwt_valid() {
        let uid = Uuid::new_v4();
        let token = issue_jwt(uid, "user@example.com", 2, TEST_SECRET).unwrap();
        let claims = verify_jwt_claims(&token, TEST_SECRET).unwrap();
        assert_eq!(claims.sub, uid);
        assert_eq!(claims.ver, 2);
    }

    #[test]
    fn test_verify_jwt_rejects_wrong_secret() {
        let token = issue_jwt(Uuid::new_v4(), "u@example.com", 1, TEST_SECRET).unwrap();
        assert!(verify_jwt_claims(&token, "wrong-secret-0123456789abcdef012345").is_err());
    }

    #[test]
    fn test_verify_jwt_rejects_expired_token() {
        let now = Utc::now().timestamp();
        let claims = JwtClaims {
            sub: Uuid::new_v4(),
            email: "u@example.com".into(),
            ver: 1,
            iat: (now - 3600) as usize,
            exp: (now - 120) as usize,
        };
        let token = encode(
            &Header::new(Algorithm::HS256),
            &claims,
            &EncodingKey::from_secret(TEST_SECRET.as_bytes()),
        )
        .unwrap();
        assert!(verify_jwt_claims(&token, TEST_SECRET).is_err());
    }

    #[test]
    fn test_verify_jwt_rejects_alg_none() {
        let unsigned = "eyJhbGciOiJub25lIiwidHlwIjoiSldUIn0.eyJzdWIiOiIwMDAwMDAwMC0wMDAwLTAwMDAtMDAwMC0wMDAwMDAwMDAwMDAiLCJlbWFpbCI6ImFAYi5jbyIsInZlciI6MSwiaWF0IjoxNzAwMDAwMDAwLCJleHAiOjk5OTk5OTk5OTl9.";
        assert!(verify_jwt_claims(unsigned, TEST_SECRET).is_err());
    }
}
