use std::time::Duration;

use axum::{Json, extract::State, http::StatusCode};
use serde::Serialize;

use crate::{
    AppState,
    domain::{
        models::{NotificationPreferencesDto, RegisterDeviceTokenRequest},
        nutrition::parse_hhmm_minutes,
    },
    error::AppError,
    middleware::auth::AuthUser,
};

pub async fn get_preferences(
    State(state): State<AppState>,
    auth: AuthUser,
) -> Result<Json<NotificationPreferencesDto>, AppError> {
    sqlx::query(
        "INSERT INTO public.notification_preferences (user_id) VALUES ($1) ON CONFLICT (user_id) DO NOTHING",
    )
    .bind(auth.user_id)
    .execute(&state.pool)
    .await?;

    let row: (bool, String, String, String, bool, i32, bool, i32, bool, bool, bool, String, String) =
        sqlx::query_as(
            "SELECT meal_reminder_on, breakfast_time, lunch_time, dinner_time,
                    water_reminder_on, water_interval_hours,
                    weigh_in_reminder_on, weigh_in_day_of_week,
                    workout_reminder_on, quota_alert_on, re_engagement_on,
                    quiet_hours_start, quiet_hours_end
             FROM public.notification_preferences
             WHERE user_id = $1",
        )
        .bind(auth.user_id)
        .fetch_one(&state.pool)
        .await?;

    Ok(Json(NotificationPreferencesDto {
        meal_reminder_on: row.0,
        breakfast_time: row.1,
        lunch_time: row.2,
        dinner_time: row.3,
        water_reminder_on: row.4,
        water_interval_hours: row.5,
        weigh_in_reminder_on: row.6,
        weigh_in_day_of_week: row.7,
        workout_reminder_on: row.8,
        quota_alert_on: row.9,
        re_engagement_on: row.10,
        quiet_hours_start: row.11,
        quiet_hours_end: row.12,
    }))
}

pub async fn update_preferences(
    State(state): State<AppState>,
    auth: AuthUser,
    Json(req): Json<NotificationPreferencesDto>,
) -> Result<Json<NotificationPreferencesDto>, AppError> {
    for hhmm in [
        &req.breakfast_time,
        &req.lunch_time,
        &req.dinner_time,
        &req.quiet_hours_start,
        &req.quiet_hours_end,
    ] {
        if parse_hhmm_minutes(hhmm).is_none() {
            return Err(AppError::Validation("Format jam harus HH:mm.".to_string()));
        }
    }
    if !matches!(req.water_interval_hours, 1 | 2 | 3) {
        return Err(AppError::Validation("Interval air harus 1, 2, atau 3 jam.".to_string()));
    }
    if !(1..=7).contains(&req.weigh_in_day_of_week) {
        return Err(AppError::Validation("Hari timbang harus 1 sampai 7.".to_string()));
    }

    sqlx::query(
        "INSERT INTO public.notification_preferences (
             user_id, meal_reminder_on, breakfast_time, lunch_time, dinner_time,
             water_reminder_on, water_interval_hours, weigh_in_reminder_on, weigh_in_day_of_week,
             workout_reminder_on, quota_alert_on, re_engagement_on,
             quiet_hours_start, quiet_hours_end, updated_at
         ) VALUES ($1,$2,$3,$4,$5,$6,$7,$8,$9,$10,$11,$12,$13,$14,NOW())
         ON CONFLICT (user_id) DO UPDATE SET
             meal_reminder_on = EXCLUDED.meal_reminder_on,
             breakfast_time = EXCLUDED.breakfast_time,
             lunch_time = EXCLUDED.lunch_time,
             dinner_time = EXCLUDED.dinner_time,
             water_reminder_on = EXCLUDED.water_reminder_on,
             water_interval_hours = EXCLUDED.water_interval_hours,
             weigh_in_reminder_on = EXCLUDED.weigh_in_reminder_on,
             weigh_in_day_of_week = EXCLUDED.weigh_in_day_of_week,
             workout_reminder_on = EXCLUDED.workout_reminder_on,
             quota_alert_on = EXCLUDED.quota_alert_on,
             re_engagement_on = EXCLUDED.re_engagement_on,
             quiet_hours_start = EXCLUDED.quiet_hours_start,
             quiet_hours_end = EXCLUDED.quiet_hours_end,
             updated_at = NOW()",
    )
    .bind(auth.user_id)
    .bind(req.meal_reminder_on)
    .bind(&req.breakfast_time)
    .bind(&req.lunch_time)
    .bind(&req.dinner_time)
    .bind(req.water_reminder_on)
    .bind(req.water_interval_hours)
    .bind(req.weigh_in_reminder_on)
    .bind(req.weigh_in_day_of_week)
    .bind(req.workout_reminder_on)
    .bind(req.quota_alert_on)
    .bind(req.re_engagement_on)
    .bind(&req.quiet_hours_start)
    .bind(&req.quiet_hours_end)
    .execute(&state.pool)
    .await?;

    Ok(Json(req))
}

pub async fn upsert_device_token(
    State(state): State<AppState>,
    auth: AuthUser,
    Json(req): Json<RegisterDeviceTokenRequest>,
) -> Result<StatusCode, AppError> {
    let token = req.fcm_token.trim();
    if token.is_empty() || token.len() > 512 {
        return Err(AppError::Validation("FCM token tidak valid.".to_string()));
    }
    if !matches!(req.platform.as_str(), "ANDROID" | "IOS") {
        return Err(AppError::Validation("Platform harus ANDROID atau IOS.".to_string()));
    }

    let mut tx = state.pool.begin().await?;

    sqlx::query(
        "INSERT INTO public.user_device_tokens (user_id, fcm_token, platform)
         VALUES ($1, $2, $3)
         ON CONFLICT (user_id, fcm_token) DO UPDATE SET updated_at = NOW()",
    )
    .bind(auth.user_id)
    .bind(token)
    .bind(&req.platform)
    .execute(&mut *tx)
    .await?;

    // Batasi maksimal 5 token perangkat terbaru per user untuk mencegah spam FCM
    sqlx::query(
        "DELETE FROM public.user_device_tokens
         WHERE id IN (
             SELECT id FROM public.user_device_tokens
             WHERE user_id = $1
             ORDER BY updated_at DESC
             OFFSET 5
         )",
    )
    .bind(auth.user_id)
    .execute(&mut *tx)
    .await?;

    tx.commit().await?;

    Ok(StatusCode::NO_CONTENT)
}

pub async fn delete_device_token(
    State(state): State<AppState>,
    auth: AuthUser,
) -> Result<StatusCode, AppError> {
    sqlx::query("DELETE FROM public.user_device_tokens WHERE user_id = $1")
        .bind(auth.user_id)
        .execute(&state.pool)
        .await?;
    Ok(StatusCode::NO_CONTENT)
}

#[derive(Debug, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct TestPushResponse {
    pub configured: bool,
    pub sent_count: usize,
    pub message: String,
}

pub async fn test_push(
    State(state): State<AppState>,
    auth: AuthUser,
) -> Result<Json<TestPushResponse>, AppError> {
    if !state
        .rate_limiter
        .check(&format!("test_push:{}", auth.user_id), 3, Duration::from_secs(60))
        .await
    {
        return Err(AppError::RateLimit(
            "Maksimal 3 tes push per menit. Tunggu sebentar ya.".to_string(),
        ));
    }

    if !state.fcm.is_configured() {
        return Ok(Json(TestPushResponse {
            configured: false,
            sent_count: 0,
            message: "Server belum memiliki kredensial Firebase Service Account (firebase-service-account.json)."
                .to_string(),
        }));
    }

    let sent_count = state
        .fcm
        .send_push_to_user(
            &state.pool,
            auth.user_id,
            "Tes Notifikasi yukDiet",
            "Push notification dari server Rust berhasil terhubung ke perangkatmu.",
            "/home",
            true,
        )
        .await?;

    let message = if sent_count > 0 {
        format!("Tes push berhasil dikirim ke {sent_count} perangkat.")
    } else {
        "Belum ada token perangkat terdaftar atau pengiriman ditolak oleh FCM."
            .to_string()
    };

    Ok(Json(TestPushResponse {
        configured: true,
        sent_count,
        message,
    }))
}
