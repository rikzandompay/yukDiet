use axum::{
    Json,
    extract::{Path, State},
    http::StatusCode,
};
use chrono::{DateTime, Utc};
use uuid::Uuid;

use crate::{
    AppState,
    domain::models::{CreateWaterLogRequest, WaterLogDto},
    error::AppError,
    middleware::auth::AuthUser,
    routes::{get_user_timezone, local_day_bounds},
};

pub async fn list_water_logs(
    State(state): State<AppState>,
    auth: AuthUser,
) -> Result<Json<Vec<WaterLogDto>>, AppError> {
    let tz = get_user_timezone(&state.pool, auth.user_id).await?;
    let today_local = Utc::now().with_timezone(&tz).date_naive();
    let (day_start, day_end) = local_day_bounds(tz, today_local);

    let rows: Vec<(Uuid, i32, DateTime<Utc>)> = sqlx::query_as(
        "SELECT id, amount_ml, logged_at
         FROM public.water_logs
         WHERE user_id = $1 AND logged_at >= $2 AND logged_at < $3
         ORDER BY logged_at DESC",
    )
    .bind(auth.user_id)
    .bind(day_start)
    .bind(day_end)
    .fetch_all(&state.pool)
    .await?;

    Ok(Json(
        rows.into_iter()
            .map(|r| WaterLogDto {
                id: r.0,
                amount_ml: r.1,
                logged_at: r.2,
            })
            .collect(),
    ))
}

pub async fn add_water_log(
    State(state): State<AppState>,
    auth: AuthUser,
    Json(req): Json<CreateWaterLogRequest>,
) -> Result<Json<WaterLogDto>, AppError> {
    if req.amount_ml <= 0 || req.amount_ml > 5000 {
        return Err(AppError::Validation(
            "Jumlah air harus antara 1 dan 5.000 ml.".to_string(),
        ));
    }

    let row: (Uuid, DateTime<Utc>) = sqlx::query_as(
        "INSERT INTO public.water_logs (user_id, amount_ml)
         VALUES ($1, $2)
         RETURNING id, logged_at",
    )
    .bind(auth.user_id)
    .bind(req.amount_ml)
    .fetch_one(&state.pool)
    .await?;

    Ok(Json(WaterLogDto {
        id: row.0,
        amount_ml: req.amount_ml,
        logged_at: row.1,
    }))
}

pub async fn delete_water_log(
    State(state): State<AppState>,
    auth: AuthUser,
    Path(id): Path<Uuid>,
) -> Result<StatusCode, AppError> {
    let res = sqlx::query("DELETE FROM public.water_logs WHERE id = $1 AND user_id = $2")
        .bind(id)
        .bind(auth.user_id)
        .execute(&state.pool)
        .await?;

    if res.rows_affected() == 0 {
        return Err(AppError::NotFound("Catatan air tidak ditemukan.".to_string()));
    }
    Ok(StatusCode::NO_CONTENT)
}
