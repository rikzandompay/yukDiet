use std::env;

#[derive(Clone, Debug)]
pub struct AppConfig {
    pub database_url: String,
    pub port: u16,
    pub jwt_secret: String,
    pub google_client_ids: Vec<String>,
    pub gemini_api_key: String,
    pub gemini_model: String,
    pub fcm_project_id: Option<String>,
    pub fcm_access_token: Option<String>,
    pub fcm_service_account_path: Option<String>,
    pub fcm_service_account_json: Option<String>,
    pub allowed_origins: Vec<String>,
}

impl AppConfig {
    pub fn from_env() -> Result<Self, String> {
        let database_url =
            env::var("DATABASE_URL").map_err(|_| "DATABASE_URL wajib diisi".to_string())?;
        let jwt_secret =
            env::var("JWT_SECRET").map_err(|_| "JWT_SECRET wajib diisi".to_string())?;
        if jwt_secret.len() < 32 {
            return Err("JWT_SECRET minimal 32 karakter".to_string());
        }

        let port = env::var("PORT")
            .ok()
            .and_then(|v| v.parse::<u16>().ok())
            .unwrap_or(8080);

        let google_client_ids = env::var("GOOGLE_CLIENT_IDS")
            .unwrap_or_default()
            .split(',')
            .map(str::trim)
            .filter(|s| !s.is_empty())
            .map(ToOwned::to_owned)
            .collect();

        let gemini_api_key = env::var("GEMINI_API_KEY").unwrap_or_default();
        let gemini_model =
            env::var("GEMINI_MODEL").unwrap_or_else(|_| "gemini-3.8-flash".to_string());
        let fcm_project_id = env::var("FCM_PROJECT_ID")
            .ok()
            .map(|s| s.trim().to_string())
            .filter(|s| !s.is_empty());
        let fcm_access_token = env::var("FCM_ACCESS_TOKEN")
            .ok()
            .map(|s| s.trim().to_string())
            .filter(|s| !s.is_empty());
        let fcm_service_account_path = env::var("FCM_SERVICE_ACCOUNT_PATH")
            .ok()
            .map(|s| s.trim().to_string())
            .filter(|s| !s.is_empty());
        let fcm_service_account_json = env::var("FCM_SERVICE_ACCOUNT_JSON")
            .ok()
            .map(|s| s.trim().to_string())
            .filter(|s| !s.is_empty());
        let allowed_origins = env::var("ALLOWED_ORIGINS")
            .unwrap_or_default()
            .split(',')
            .map(str::trim)
            .filter(|s| !s.is_empty())
            .map(ToOwned::to_owned)
            .collect();

        Ok(Self {
            database_url,
            port,
            jwt_secret,
            google_client_ids,
            gemini_api_key,
            gemini_model,
            fcm_project_id,
            fcm_access_token,
            fcm_service_account_path,
            fcm_service_account_json,
            allowed_origins,
        })
    }
}
