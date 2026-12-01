use axum::{Json, extract::State};
use chrono::{DateTime, NaiveDate, Utc};
use uuid::Uuid;

use crate::{
    AppState,
    domain::{
        models::{
            CreateWeightLogRequest, DailyTargetDto, RecalibrateRequest, WeightLogDto,
            WeightLogResponse,
        },
        nutrition::{
            ActivityLevel, Gender, calculate_age, calculate_nutrition_plan, needs_recalibration,
        },
    },
    error::AppError,
    middleware::auth::AuthUser,
};

pub async fn list_weight_logs(
    State(state): State<AppState>,
    auth: AuthUser,
) -> Result<Json<Vec<WeightLogDto>>, AppError> {
    let rows: Vec<(Uuid, f64, Option<String>, DateTime<Utc>)> = sqlx::query_as(
        "SELECT id, weight_kg, note, logged_at
         FROM public.weight_logs
         WHERE user_id = $1
         ORDER BY logged_at DESC
         LIMIT 200",
    )
    .bind(auth.user_id)
    .fetch_all(&state.pool)
    .await?;

    Ok(Json(
        rows.into_iter()
            .map(|r| WeightLogDto {
                id: r.0,
                weight_kg: r.1,
                note: r.2,
                logged_at: r.3,
            })
            .collect(),
    ))
}

pub async fn add_weight_log(
    State(state): State<AppState>,
    auth: AuthUser,
    Json(req): Json<CreateWeightLogRequest>,
) -> Result<Json<WeightLogResponse>, AppError> {
    if !req.weight_kg.is_finite() || !(30.0..=300.0).contains(&req.weight_kg) {
        return Err(AppError::Validation(
            "Berat badan harus antara 30 dan 300 kg.".to_string(),
        ));
    }

    let note = req
        .note
        .as_deref()
        .map(str::trim)
        .filter(|s| !s.is_empty())
        .map(ToOwned::to_owned);
    if note.as_deref().is_some_and(|n| n.chars().count() > 300) {
        return Err(AppError::Validation(
            "Catatan berat badan maksimal 300 karakter.".to_string(),
        ));
    }

    let mut tx = state.pool.begin().await?;

    let row: (Uuid, DateTime<Utc>) = sqlx::query_as(
        "INSERT INTO public.weight_logs (user_id, weight_kg, note)
         VALUES ($1, $2, $3)
         RETURNING id, logged_at",
    )
    .bind(auth.user_id)
    .bind(req.weight_kg)
    .bind(&note)
    .fetch_one(&mut *tx)
    .await?;

    let prof: (String, NaiveDate, f64, f64, String, String) = sqlx::query_as(
        "UPDATE public.user_profiles
         SET current_weight_kg = $2, updated_at = NOW()
         WHERE user_id = $1
         RETURNING gender, birth_date, height_cm, last_calibrated_kg, activity_level, timezone",
    )
    .bind(auth.user_id)
    .bind(req.weight_kg)
    .fetch_one(&mut *tx)
    .await?;

    tx.commit().await?;

    let delta = req.weight_kg - prof.3;
    let should_recalibrate = needs_recalibration(req.weight_kg, prof.3);

    let proposed_target = if should_recalibrate {
        let gender = Gender::from_db(&prof.0)
            .ok_or_else(|| AppError::Internal("Data gender tidak valid.".to_string()))?;
        let activity = ActivityLevel::from_db(&prof.4)
            .ok_or_else(|| AppError::Internal("Data aktivitas tidak valid.".to_string()))?;
        let tz: chrono_tz::Tz = prof.5.parse().unwrap_or(chrono_tz::Asia::Jakarta);
        let today = Utc::now().with_timezone(&tz).date_naive();
        let age = calculate_age(prof.1, today);
        let plan = calculate_nutrition_plan(gender, age, prof.2, req.weight_kg, activity);
        Some(DailyTargetDto {
            id: Uuid::nil(),
            bmr: plan.bmr,
            tdee: plan.tdee,
            target_calories: plan.target_calories,
            target_carbs_g: plan.target_carbs_g,
            target_protein_g: plan.target_protein_g,
            target_fat_g: plan.target_fat_g,
            target_water_ml: plan.target_water_ml,
        })
    } else {
        None
    };

    Ok(Json(WeightLogResponse {
        log: WeightLogDto {
            id: row.0,
            weight_kg: req.weight_kg,
            note,
            logged_at: row.1,
        },
        should_recalibrate,
        delta_from_calibration_kg: (delta * 10.0).round() / 10.0,
        proposed_target,
    }))
}

pub async fn recalibrate(
    State(state): State<AppState>,
    auth: AuthUser,
    Json(req): Json<RecalibrateRequest>,
) -> Result<Json<DailyTargetDto>, AppError> {
    if !(30.0..=300.0).contains(&req.weight_kg) {
        return Err(AppError::Validation(
            "Berat badan harus antara 30 dan 300 kg.".to_string(),
        ));
    }

    let mut tx = state.pool.begin().await?;

    let prof: (String, NaiveDate, f64, String, String) = sqlx::query_as(
        "SELECT gender, birth_date, height_cm, activity_level, timezone
         FROM public.user_profiles
         WHERE user_id = $1
         FOR UPDATE",
    )
    .bind(auth.user_id)
    .fetch_one(&mut *tx)
    .await?;

    let gender = Gender::from_db(&prof.0)
        .ok_or_else(|| AppError::Internal("Data gender tidak valid.".to_string()))?;
    let activity = ActivityLevel::from_db(&prof.3)
        .ok_or_else(|| AppError::Internal("Data aktivitas tidak valid.".to_string()))?;
    let tz: chrono_tz::Tz = prof.4.parse().unwrap_or(chrono_tz::Asia::Jakarta);
    let today = Utc::now().with_timezone(&tz).date_naive();
    let age = calculate_age(prof.1, today);
    let plan = calculate_nutrition_plan(gender, age, prof.2, req.weight_kg, activity);

    sqlx::query("UPDATE public.daily_targets SET is_active = FALSE WHERE user_id = $1 AND is_active = TRUE")
        .bind(auth.user_id)
        .execute(&mut *tx)
        .await?;

    let target_id: Uuid = sqlx::query_scalar(
        "INSERT INTO public.daily_targets (
             user_id, bmr, tdee, target_calories,
             target_carbs_g, target_protein_g, target_fat_g, target_water_ml, is_active
         ) VALUES ($1, $2, $3, $4, $5, $6, $7, $8, TRUE)
         RETURNING id",
    )
    .bind(auth.user_id)
    .bind(plan.bmr)
    .bind(plan.tdee)
    .bind(plan.target_calories)
    .bind(plan.target_carbs_g)
    .bind(plan.target_protein_g)
    .bind(plan.target_fat_g)
    .bind(plan.target_water_ml)
    .fetch_one(&mut *tx)
    .await?;

    sqlx::query(
        "UPDATE public.user_profiles
         SET current_weight_kg = $2, last_calibrated_kg = $2, updated_at = NOW()
         WHERE user_id = $1",
    )
    .bind(auth.user_id)
    .bind(req.weight_kg)
    .execute(&mut *tx)
    .await?;

    tx.commit().await?;

    Ok(Json(DailyTargetDto {
        id: target_id,
        bmr: plan.bmr,
        tdee: plan.tdee,
        target_calories: plan.target_calories,
        target_carbs_g: plan.target_carbs_g,
        target_protein_g: plan.target_protein_g,
        target_fat_g: plan.target_fat_g,
        target_water_ml: plan.target_water_ml,
    }))
}
