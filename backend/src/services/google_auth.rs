use std::{sync::Arc, time::{Duration, Instant}};

use jsonwebtoken::{Algorithm, DecodingKey, Validation, decode, decode_header, jwk::JwkSet};
use serde::Deserialize;
use tokio::sync::RwLock;

use crate::error::AppError;

const GOOGLE_JWKS_URL: &str = "https://www.googleapis.com/oauth2/v3/certs";

#[derive(Debug, Clone)]
pub struct VerifiedGoogleUser {
    pub sub: String,
    pub email: String,
    pub name: Option<String>,
    pub picture: Option<String>,
}

#[derive(Debug, Deserialize)]
struct GoogleClaims {
    sub: String,
    email: String,
    email_verified: Option<bool>,
    name: Option<String>,
    picture: Option<String>,
    iss: String,
    aud: String,
}

#[derive(Clone)]
pub struct GoogleAuthVerifier {
    http: reqwest::Client,
    allowed_client_ids: Vec<String>,
    cache: Arc<RwLock<Option<(JwkSet, Instant)>>>,
    last_forced_refresh: Arc<RwLock<Option<Instant>>>,
}

impl GoogleAuthVerifier {
    pub fn new(http: reqwest::Client, allowed_client_ids: Vec<String>) -> Self {
        Self {
            http,
            allowed_client_ids,
            cache: Arc::new(RwLock::new(None)),
            last_forced_refresh: Arc::new(RwLock::new(None)),
        }
    }

    async fn get_jwks(&self, force_refresh: bool) -> Result<JwkSet, AppError> {
        {
            let guard = self.cache.read().await;
            if let Some((jwks, fetched_at)) = &*guard {
                if !force_refresh && fetched_at.elapsed() < Duration::from_secs(3600) {
                    return Ok(jwks.clone());
                }
                if force_refresh {
                    let forced = self.last_forced_refresh.read().await;
                    if let Some(last_at) = *forced
                        && last_at.elapsed() < Duration::from_secs(60)
                    {
                        return Ok(jwks.clone());
                    }
                }
            }
        }

        if force_refresh {
            *self.last_forced_refresh.write().await = Some(Instant::now());
        }

        let jwks = self
            .http
            .get(GOOGLE_JWKS_URL)
            .timeout(Duration::from_secs(10))
            .send()
            .await
            .map_err(|_| AppError::Upstream("Gagal menghubungi layanan Google Auth.".to_string()))?
            .error_for_status()
            .map_err(|_| AppError::Upstream("Layanan sertifikat Google tidak tersedia.".to_string()))?
            .json::<JwkSet>()
            .await
            .map_err(|_| AppError::Upstream("Format sertifikat Google tidak valid.".to_string()))?;

        let mut guard = self.cache.write().await;
        *guard = Some((jwks.clone(), Instant::now()));
        Ok(jwks)
    }

    pub async fn verify_id_token(&self, id_token: &str) -> Result<VerifiedGoogleUser, AppError> {
        if self.allowed_client_ids.is_empty() {
            return Err(AppError::Internal(
                "GOOGLE_CLIENT_IDS belum dikonfigurasi di server.".to_string(),
            ));
        }
        let header = decode_header(id_token)
            .map_err(|_| AppError::Unauthorized("Token Google tidak valid.".to_string()))?;
        let kid = header
            .kid
            .ok_or_else(|| AppError::Unauthorized("Header kid token Google hilang.".to_string()))?;

        let mut jwks = self.get_jwks(false).await?;
        let mut jwk = jwks.find(&kid).cloned();
        if jwk.is_none() {
            jwks = self.get_jwks(true).await?;
            jwk = jwks.find(&kid).cloned();
        }
        let jwk = jwk.ok_or_else(|| {
            AppError::Unauthorized("Kunci verifikasi Google tidak ditemukan.".to_string())
        })?;

        let decoding_key = DecodingKey::from_jwk(&jwk)
            .map_err(|_| AppError::Unauthorized("Kunci publik Google tidak valid.".to_string()))?;

        let mut validation = Validation::new(Algorithm::RS256);
        validation.validate_exp = true;
        validation.set_audience(&self.allowed_client_ids);
        validation.set_issuer(&["https://accounts.google.com", "accounts.google.com"]);

        let decoded = decode::<GoogleClaims>(id_token, &decoding_key, &validation)
            .map_err(|_| AppError::Unauthorized("Verifikasi token Google gagal.".to_string()))?;

        let claims = decoded.claims;
        if claims.email_verified != Some(true) {
            return Err(AppError::Unauthorized(
                "Email Google belum terverifikasi.".to_string(),
            ));
        }
        if claims.iss != "https://accounts.google.com" && claims.iss != "accounts.google.com" {
            return Err(AppError::Unauthorized(
                "Issuer token Google tidak valid.".to_string(),
            ));
        }
        if !self.allowed_client_ids.contains(&claims.aud) {
            return Err(AppError::Unauthorized(
                "Client ID Google tidak diizinkan.".to_string(),
            ));
        }

        Ok(VerifiedGoogleUser {
            sub: claims.sub,
            email: claims.email,
            name: claims.name,
            picture: claims.picture,
        })
    }
}
