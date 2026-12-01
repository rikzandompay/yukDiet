use axum::{
    Json,
    extract::{Path, State},
    http::StatusCode,
};
use chrono::{DateTime, Datelike, Duration, Utc};
use uuid::Uuid;

use crate::{
    AppState,
    domain::models::{CreateWorkoutLogRequest, WorkoutLogDto},
    error::AppError,
    middleware::auth::AuthUser,
    routes::{get_user_timezone, local_day_bounds},
};

pub async fn list_week_workouts(
    State(state): State<AppState>,
    auth: AuthUser,
) -> Result<Json<Vec<WorkoutLogDto>>, AppError> {
    let tz = get_user_timezone(&state.pool, auth.user_id).await?;
    let today_local = Utc::now().with_timezone(&tz).date_naive();
    let days_from_monday = today_local.weekday().num_days_from_monday() as i64;
    let week_start = today_local - Duration::days(days_from_monday);
    let week_end = week_start + Duration::days(6);
    let (start_utc, _) = local_day_bounds(tz, week_start);
    let (_, end_utc) = local_day_bounds(tz, week_end);

    let rows: Vec<(Uuid, String, String, String, i32, i32, DateTime<Utc>)> = sqlx::query_as(
        "SELECT id, workout_key, workout_title, category, duration_minutes,
                estimated_calories_burned, completed_at
         FROM public.workout_logs
         WHERE user_id = $1 AND completed_at >= $2 AND completed_at < $3
         ORDER BY completed_at DESC",
    )
    .bind(auth.user_id)
    .bind(start_utc)
    .bind(end_utc)
    .fetch_all(&state.pool)
    .await?;

    Ok(Json(
        rows.into_iter()
            .map(|r| WorkoutLogDto {
                id: r.0,
                workout_key: r.1,
                workout_title: r.2,
                category: r.3,
                duration_minutes: r.4,
                estimated_calories_burned: r.5,
                completed_at: r.6,
            })
            .collect(),
    ))
}

pub async fn log_workout(
    State(state): State<AppState>,
    auth: AuthUser,
    Json(req): Json<CreateWorkoutLogRequest>,
) -> Result<Json<WorkoutLogDto>, AppError> {
    if !matches!(req.category.as_str(), "CARDIO" | "STRENGTH" | "MOBILITY") {
        return Err(AppError::Validation("Kategori olahraga tidak valid.".to_string()));
    }
    if req.duration_minutes <= 0
        || req.duration_minutes > 1440
        || req.estimated_calories_burned < 0
        || req.estimated_calories_burned > 10_000
    {
        return Err(AppError::Validation(
            "Durasi harus 1 sampai 1.440 menit dan kalori 0 sampai 10.000 kkal.".to_string(),
        ));
    }
    if req.workout_key.trim().is_empty()
        || req.workout_key.trim().chars().count() > 100
        || req.workout_title.trim().is_empty()
        || req.workout_title.trim().chars().count() > 150
    {
        return Err(AppError::Validation("Nama latihan tidak valid.".to_string()));
    }

    let row: (Uuid, DateTime<Utc>) = sqlx::query_as(
        "INSERT INTO public.workout_logs (
             user_id, workout_key, workout_title, category,
             duration_minutes, estimated_calories_burned
         ) VALUES ($1, $2, $3, $4, $5, $6)
         RETURNING id, completed_at",
    )
    .bind(auth.user_id)
    .bind(req.workout_key.trim())
    .bind(req.workout_title.trim())
    .bind(&req.category)
    .bind(req.duration_minutes)
    .bind(req.estimated_calories_burned)
    .fetch_one(&state.pool)
    .await?;

    Ok(Json(WorkoutLogDto {
        id: row.0,
        workout_key: req.workout_key,
        workout_title: req.workout_title,
        category: req.category,
        duration_minutes: req.duration_minutes,
        estimated_calories_burned: req.estimated_calories_burned,
        completed_at: row.1,
    }))
}

pub async fn delete_workout(
    State(state): State<AppState>,
    auth: AuthUser,
    Path(id): Path<Uuid>,
) -> Result<StatusCode, AppError> {
    let res = sqlx::query("DELETE FROM public.workout_logs WHERE id = $1 AND user_id = $2")
        .bind(id)
        .bind(auth.user_id)
        .execute(&state.pool)
        .await?;

    if res.rows_affected() == 0 {
        return Err(AppError::NotFound("Log olahraga tidak ditemukan.".to_string()));
    }
    Ok(StatusCode::NO_CONTENT)
}
