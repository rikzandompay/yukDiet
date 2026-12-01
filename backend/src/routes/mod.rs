use axum::{
    Router,
    routing::{delete, get, post, put},
};
use chrono::{DateTime, Duration, LocalResult, NaiveDate, TimeZone, Utc};
use chrono_tz::Tz;
use sqlx::PgPool;
use uuid::Uuid;

use crate::{AppState, error::AppError};

pub mod auth;
pub mod dashboard;
pub mod food;
pub mod health;
pub mod onboarding;
pub mod settings;
pub mod water;
pub mod weight;
pub mod workouts;

pub fn router() -> Router<AppState> {
    Router::new()
        .route("/health", get(health::health_check))
        .route("/api/v1/auth/google", post(auth::google_sign_in))
        .route("/api/v1/auth/me", get(auth::me))
        .route("/api/v1/auth/logout", post(auth::logout))
        .route("/api/v1/profile", get(onboarding::get_profile))
        .route("/api/v1/onboarding", put(onboarding::complete_onboarding))
        .route("/api/v1/dashboard", get(dashboard::get_dashboard))
        .route("/api/v1/food/analyze", post(food::analyze_food))
        .route("/api/v1/food/logs", post(food::create_food_log))
        .route("/api/v1/food/logs/{id}", delete(food::delete_food_log))
        .route("/api/v1/food/frequent", get(food::frequent_foods))
        .route("/api/v1/water", get(water::list_water_logs).post(water::add_water_log))
        .route("/api/v1/water/{id}", delete(water::delete_water_log))
        .route("/api/v1/weight", get(weight::list_weight_logs).post(weight::add_weight_log))
        .route("/api/v1/weight/recalibrate", post(weight::recalibrate))
        .route("/api/v1/workouts", get(workouts::list_week_workouts).post(workouts::log_workout))
        .route("/api/v1/workouts/{id}", delete(workouts::delete_workout))
        .route(
            "/api/v1/notifications/preferences",
            get(settings::get_preferences).put(settings::update_preferences),
        )
        .route(
            "/api/v1/notifications/test-push",
            post(settings::test_push),
        )
        .route(
            "/api/v1/devices/token",
            put(settings::upsert_device_token).delete(settings::delete_device_token),
        )
}

pub async fn get_user_timezone(pool: &PgPool, user_id: Uuid) -> Result<Tz, AppError> {
    let tz_str: Option<(String,)> =
        sqlx::query_as("SELECT timezone FROM public.user_profiles WHERE user_id = $1")
            .bind(user_id)
            .fetch_optional(pool)
            .await?;
    let parsed = tz_str
        .and_then(|(s,)| s.parse::<Tz>().ok())
        .unwrap_or(chrono_tz::Asia::Jakarta);
    Ok(parsed)
}

pub fn local_day_bounds(tz: Tz, local_date: NaiveDate) -> (DateTime<Utc>, DateTime<Utc>) {
    let start_naive = local_date.and_hms_opt(0, 0, 0).expect("valid midnight");
    let next_naive = (local_date + Duration::days(1))
        .and_hms_opt(0, 0, 0)
        .expect("valid next midnight");

    let start_utc = match tz.from_local_datetime(&start_naive) {
        LocalResult::Single(dt) | LocalResult::Ambiguous(dt, _) => dt.with_timezone(&Utc),
        LocalResult::None => Utc.from_utc_datetime(&start_naive),
    };
    let end_utc = match tz.from_local_datetime(&next_naive) {
        LocalResult::Single(dt) | LocalResult::Ambiguous(dt, _) => dt.with_timezone(&Utc),
        LocalResult::None => Utc.from_utc_datetime(&next_naive),
    };
    (start_utc, end_utc)
}
