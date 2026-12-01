use std::collections::HashSet;

use axum::{
    Json,
    extract::{Query, State},
};
use chrono::{DateTime, Datelike, Duration, NaiveDate, Utc};
use serde::Deserialize;
use serde_json::Value;
use uuid::Uuid;

use crate::{
    AppState,
    domain::{
        models::{
            DailyTargetDto, DashboardResponseDto, FoodItemDto, FoodLogDto, UserProfileDto,
            WorkoutLogDto,
        },
        nutrition::{AI_DAILY_RATE_LIMIT, ActivityLevel, Gender, should_warn_quota},
    },
    error::AppError,
    middleware::auth::AuthUser,
    routes::local_day_bounds,
};

#[derive(Deserialize)]
pub struct DashboardQuery {
    pub date: Option<NaiveDate>,
}

pub async fn get_dashboard(
    State(state): State<AppState>,
    auth: AuthUser,
    Query(query): Query<DashboardQuery>,
) -> Result<Json<DashboardResponseDto>, AppError> {
    let profile_fut = sqlx::query_as::<
        _,
        (
            Uuid,
            Option<String>,
            String,
            NaiveDate,
            f64,
            f64,
            f64,
            f64,
            String,
            String,
        ),
    >(
        "SELECT user_id, full_name, gender, birth_date, height_cm, current_weight_kg,
                target_weight_kg, last_calibrated_kg, activity_level, timezone
         FROM public.user_profiles
         WHERE user_id = $1",
    )
    .bind(auth.user_id)
    .fetch_optional(&state.pool);

    let target_fut = sqlx::query_as::<_, (Uuid, i32, i32, i32, i32, i32, i32, i32)>(
        "SELECT id, bmr, tdee, target_calories, target_carbs_g, target_protein_g, target_fat_g, target_water_ml
         FROM public.daily_targets
         WHERE user_id = $1 AND is_active = TRUE
         LIMIT 1",
    )
    .bind(auth.user_id)
    .fetch_one(&state.pool);

    let (p_row_opt, t_row) = tokio::try_join!(profile_fut, target_fut)?;
    let p_row = p_row_opt.ok_or_else(|| AppError::NotFound("Profil belum lengkap.".to_string()))?;

    let tz: chrono_tz::Tz = p_row.9.parse().unwrap_or(chrono_tz::Asia::Jakarta);
    let tz_name = tz.name();
    let today_local = Utc::now().with_timezone(&tz).date_naive();
    let min_date = NaiveDate::from_ymd_opt(2020, 1, 1).expect("valid min date");
    let max_date = today_local + Duration::days(2);
    let selected_date = query.date.unwrap_or(today_local);
    if selected_date < min_date || selected_date > max_date {
        return Err(AppError::Validation("Tanggal di luar rentang yang diizinkan.".to_string()));
    }
    let (day_start, day_end) = local_day_bounds(tz, selected_date);
    let days_from_monday = selected_date.weekday().num_days_from_monday() as i64;
    let week_start_date = selected_date - Duration::days(days_from_monday);
    let week_end_date = week_start_date + Duration::days(6);
    let (week_start_utc, _) = local_day_bounds(tz, week_start_date);
    let (_, week_end_utc) = local_day_bounds(tz, week_end_date);
    let (streak_start_utc, _) = local_day_bounds(tz, today_local - Duration::days(60));
    let (today_start_utc, today_end_utc) = local_day_bounds(tz, today_local);

    let food_fut = sqlx::query_as::<
        _,
        (
            Uuid,
            String,
            String,
            i32,
            f64,
            f64,
            f64,
            Option<String>,
            Value,
            DateTime<Utc>,
        ),
    >(
        "SELECT id, meal_type, raw_input_text, total_calories, total_carbs_g,
                total_protein_g, total_fat_g, ai_advice, items_json, logged_at
         FROM public.food_logs
         WHERE user_id = $1 AND logged_at >= $2 AND logged_at < $3
         ORDER BY logged_at ASC
         LIMIT 100",
    )
    .bind(auth.user_id)
    .bind(day_start)
    .bind(day_end)
    .fetch_all(&state.pool);

    let water_fut = sqlx::query_scalar::<_, i64>(
        "SELECT COALESCE(SUM(amount_ml), 0)
         FROM public.water_logs
         WHERE user_id = $1 AND logged_at >= $2 AND logged_at < $3",
    )
    .bind(auth.user_id)
    .bind(day_start)
    .bind(day_end)
    .fetch_one(&state.pool);

    let week_dates_fut = sqlx::query_scalar::<_, NaiveDate>(
        "SELECT DISTINCT (logged_at AT TIME ZONE $4)::date AS d
         FROM public.food_logs
         WHERE user_id = $1 AND logged_at >= $2 AND logged_at < $3
         ORDER BY d ASC
         LIMIT 7",
    )
    .bind(auth.user_id)
    .bind(week_start_utc)
    .bind(week_end_utc)
    .bind(tz_name)
    .fetch_all(&state.pool);

    let streak_dates_fut = sqlx::query_scalar::<_, NaiveDate>(
        "SELECT DISTINCT (logged_at AT TIME ZONE $4)::date AS d
         FROM public.food_logs
         WHERE user_id = $1 AND logged_at >= $2 AND logged_at < $3
         LIMIT 61",
    )
    .bind(auth.user_id)
    .bind(streak_start_utc)
    .bind(today_end_utc)
    .bind(tz_name)
    .fetch_all(&state.pool);

    let workout_fut = sqlx::query_as::<_, (Uuid, String, String, String, i32, i32, DateTime<Utc>)>(
        "SELECT id, workout_key, workout_title, category, duration_minutes,
                estimated_calories_burned, completed_at
         FROM public.workout_logs
         WHERE user_id = $1 AND completed_at >= $2 AND completed_at < $3
         ORDER BY completed_at DESC
         LIMIT 50",
    )
    .bind(auth.user_id)
    .bind(week_start_utc)
    .bind(week_end_utc)
    .fetch_all(&state.pool);

    let ai_quota_fut = sqlx::query_scalar::<_, i64>(
        "SELECT COUNT(*) FROM public.ai_usage_logs
         WHERE user_id = $1 AND created_at >= $2 AND created_at < $3",
    )
    .bind(auth.user_id)
    .bind(today_start_utc)
    .bind(today_end_utc)
    .fetch_one(&state.pool);

    let (food_rows, water_ml, logged_dates_week, recent_dates, workout_rows, used_ai) =
        tokio::try_join!(
            food_fut,
            water_fut,
            week_dates_fut,
            streak_dates_fut,
            workout_fut,
            ai_quota_fut,
        )?;

    let mut consumed_calories = 0i32;
    let mut consumed_carbs_g = 0.0f64;
    let mut consumed_protein_g = 0.0f64;
    let mut consumed_fat_g = 0.0f64;
    let mut food_logs = Vec::with_capacity(food_rows.len());

    for r in food_rows {
        consumed_calories = consumed_calories.saturating_add(r.3);
        consumed_carbs_g += r.4;
        consumed_protein_g += r.5;
        consumed_fat_g += r.6;
        let items: Vec<FoodItemDto> = serde_json::from_value(r.8).unwrap_or_default();
        food_logs.push(FoodLogDto {
            id: r.0,
            meal_type: r.1,
            raw_input_text: r.2,
            total_calories: r.3,
            total_carbs_g: r.4,
            total_protein_g: r.5,
            total_fat_g: r.6,
            ai_advice: r.7,
            items_json: items,
            logged_at: r.9,
        });
    }

    let logged_recent: HashSet<NaiveDate> = recent_dates.into_iter().collect();
    let mut streak_days = 0i32;
    let mut cursor = if logged_recent.contains(&today_local) {
        today_local
    } else {
        today_local - Duration::days(1)
    };
    while logged_recent.contains(&cursor) {
        streak_days += 1;
        cursor -= Duration::days(1);
    }

    let workout_logs_week = workout_rows
        .into_iter()
        .map(|r| WorkoutLogDto {
            id: r.0,
            workout_key: r.1,
            workout_title: r.2,
            category: r.3,
            duration_minutes: r.4,
            estimated_calories_burned: r.5,
            completed_at: r.6,
        })
        .collect();

    let quota_warning = should_warn_quota(
        t_row.3,
        consumed_calories,
        t_row.4,
        consumed_carbs_g,
    );

    let gender = Gender::from_db(&p_row.2)
        .ok_or_else(|| AppError::Internal("Data gender tidak valid.".to_string()))?;
    let activity_level = ActivityLevel::from_db(&p_row.8)
        .ok_or_else(|| AppError::Internal("Data aktivitas tidak valid.".to_string()))?;

    Ok(Json(DashboardResponseDto {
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
        date: selected_date,
        consumed_calories,
        consumed_carbs_g: (consumed_carbs_g * 10.0).round() / 10.0,
        consumed_protein_g: (consumed_protein_g * 10.0).round() / 10.0,
        consumed_fat_g: (consumed_fat_g * 10.0).round() / 10.0,
        water_ml: water_ml as i32,
        streak_days,
        quota_warning,
        logged_dates_week,
        food_logs,
        workout_logs_week,
        remaining_ai_quota: (AI_DAILY_RATE_LIMIT - used_ai).max(0),
    }))
}
