use axum::{Json, extract::State};
use chrono::{NaiveDate, Utc};
use chrono_tz::Tz;
use uuid::Uuid;

use crate::{
    AppState,
    domain::{
        models::{DailyTargetDto, OnboardingRequest, OnboardingResponse, UserProfileDto},
        nutrition::{ActivityLevel, Gender, calculate_age, calculate_nutrition_plan},
    },
    error::AppError,
    middleware::auth::AuthUser,
};

pub async fn get_profile(
    State(state): State<AppState>,
    auth: AuthUser,
) -> Result<Json<OnboardingResponse>, AppError> {
    let p_row: (Uuid, Option<String>, String, NaiveDate, f64, f64, f64, f64, String, String) =
        sqlx::query_as(
            "SELECT user_id, full_name, gender, birth_date, height_cm, current_weight_kg,
                    target_weight_kg, last_calibrated_kg, activity_level, timezone
             FROM public.user_profiles
             WHERE user_id = $1",
        )
        .bind(auth.user_id)
        .fetch_one(&state.pool)
        .await?;

    let t_row: (Uuid, i32, i32, i32, i32, i32, i32, i32) = sqlx::query_as(
        "SELECT id, bmr, tdee, target_calories, target_carbs_g, target_protein_g, target_fat_g, target_water_ml
         FROM public.daily_targets
         WHERE user_id = $1 AND is_active = TRUE
         LIMIT 1",
    )
    .bind(auth.user_id)
    .fetch_one(&state.pool)
    .await?;

    let gender = Gender::from_db(&p_row.2)
        .ok_or_else(|| AppError::Internal("Data gender tidak valid.".to_string()))?;
    let activity_level = ActivityLevel::from_db(&p_row.8)
        .ok_or_else(|| AppError::Internal("Data aktivitas tidak valid.".to_string()))?;

    let hit_safe_minimum = (t_row.3 == 1500 && gender == Gender::Male)
        || (t_row.3 == 1200 && gender == Gender::Female);

    Ok(Json(OnboardingResponse {
        profile: UserProfileDto {
            user_id: p_row.0,
            full_name: p_row.1,
            gender,
            birth_date: p_row.3,
            height_cm: p_row.4,
            current_weight_kg: p_row.5,
            target_weight_kg: p_row.6,
            last_calibrated_kg: p_row.7,
            activity_level,
            timezone: p_row.9,
        },
        target: DailyTargetDto {
            id: t_row.0,
            bmr: t_row.1,
            tdee: t_row.2,
            target_calories: t_row.3,
            target_carbs_g: t_row.4,
            target_protein_g: t_row.5,
            target_fat_g: t_row.6,
            target_water_ml: t_row.7,
        },
        hit_safe_minimum,
    }))
}

pub async fn complete_onboarding(
    State(state): State<AppState>,
    auth: AuthUser,
    Json(req): Json<OnboardingRequest>,
) -> Result<Json<OnboardingResponse>, AppError> {
    if !(100.0..=250.0).contains(&req.height_cm) {
        return Err(AppError::Validation("Tinggi badan harus antara 100 dan 250 cm.".to_string()));
    }
    if !(30.0..=300.0).contains(&req.current_weight_kg)
        || !(30.0..=300.0).contains(&req.target_weight_kg)
    {
        return Err(AppError::Validation("Berat badan harus antara 30 dan 300 kg.".to_string()));
    }
    if (req.current_weight_kg - req.target_weight_kg).abs() < 0.1 {
        return Err(AppError::Validation(
            "Berat target harus berbeda dari berat badan saat ini.".to_string(),
        ));
    }

    let tz_str = req
        .timezone
        .as_deref()
        .map(str::trim)
        .filter(|s| !s.is_empty())
        .unwrap_or("Asia/Jakarta");
    let tz: Tz = tz_str
        .parse()
        .map_err(|_| AppError::Validation("Timezone tidak valid.".to_string()))?;

    let today_local = Utc::now().with_timezone(&tz).date_naive();
    let age_years = calculate_age(req.birth_date, today_local);
    if !(13..=110).contains(&age_years) {
        return Err(AppError::Validation("Usia pengguna harus antara 13 dan 110 tahun.".to_string()));
    }

    let plan = calculate_nutrition_plan(
        req.gender,
        age_years,
        req.height_cm,
        req.current_weight_kg,
        req.activity_level,
    );

    let mut tx = state.pool.begin().await?;

    let full_name = req
        .full_name
        .as_deref()
        .map(str::trim)
        .filter(|s| !s.is_empty())
        .map(ToOwned::to_owned);

    sqlx::query(
        "INSERT INTO public.user_profiles (
             user_id, full_name, gender, birth_date, height_cm,
             current_weight_kg, target_weight_kg, last_calibrated_kg,
             activity_level, timezone
         ) VALUES ($1, $2, $3, $4, $5, $6, $7, $6, $8, $9)
         ON CONFLICT (user_id) DO UPDATE SET
             full_name = COALESCE(EXCLUDED.full_name, public.user_profiles.full_name),
             gender = EXCLUDED.gender,
             birth_date = EXCLUDED.birth_date,
             height_cm = EXCLUDED.height_cm,
             current_weight_kg = EXCLUDED.current_weight_kg,
             target_weight_kg = EXCLUDED.target_weight_kg,
             last_calibrated_kg = EXCLUDED.last_calibrated_kg,
             activity_level = EXCLUDED.activity_level,
             timezone = EXCLUDED.timezone,
             updated_at = NOW()",
    )
    .bind(auth.user_id)
    .bind(&full_name)
    .bind(req.gender.as_str())
    .bind(req.birth_date)
    .bind(req.height_cm)
    .bind(req.current_weight_kg)
    .bind(req.target_weight_kg)
    .bind(req.activity_level.as_str())
    .bind(tz_str)
    .execute(&mut *tx)
    .await?;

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

    // Catat berat awal hanya jika belum ada log berat sama sekali
    let has_weight: bool =
        sqlx::query_scalar("SELECT EXISTS(SELECT 1 FROM public.weight_logs WHERE user_id = $1)")
            .bind(auth.user_id)
            .fetch_one(&mut *tx)
            .await?;
    if !has_weight {
        sqlx::query(
            "INSERT INTO public.weight_logs (user_id, weight_kg, note) VALUES ($1, $2, $3)",
        )
        .bind(auth.user_id)
        .bind(req.current_weight_kg)
        .bind("Berat awal onboarding")
        .execute(&mut *tx)
        .await?;
    }

    sqlx::query(
        "INSERT INTO public.notification_preferences (user_id) VALUES ($1) ON CONFLICT (user_id) DO NOTHING",
    )
    .bind(auth.user_id)
    .execute(&mut *tx)
    .await?;

    tx.commit().await?;

    Ok(Json(OnboardingResponse {
        profile: UserProfileDto {
            user_id: auth.user_id,
            full_name,
            gender: req.gender,
            birth_date: req.birth_date,
            height_cm: req.height_cm,
            current_weight_kg: req.current_weight_kg,
            target_weight_kg: req.target_weight_kg,
            last_calibrated_kg: req.current_weight_kg,
            activity_level: req.activity_level,
            timezone: tz_str.to_string(),
        },
        target: DailyTargetDto {
            id: target_id,
            bmr: plan.bmr,
            tdee: plan.tdee,
            target_calories: plan.target_calories,
            target_carbs_g: plan.target_carbs_g,
            target_protein_g: plan.target_protein_g,
            target_fat_g: plan.target_fat_g,
            target_water_ml: plan.target_water_ml,
        },
        hit_safe_minimum: plan.hit_safe_minimum,
    }))
}
