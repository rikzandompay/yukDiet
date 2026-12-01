use std::{collections::HashSet, sync::Arc, sync::Mutex as StdMutex, time::Duration};

use axum::{
    Json,
    extract::{Path, State},
    http::StatusCode,
};
use chrono::{DateTime, Utc};
use serde_json::Value;
use uuid::Uuid;

use crate::{
    AppState,
    domain::{
        models::{
            AnalyzeFoodRequest, AnalyzeFoodResponse, CreateFoodLogRequest, FoodItemDto, FoodLogDto,
        },
        nutrition::{AI_DAILY_RATE_LIMIT, should_warn_quota, single_item_cache_key},
    },
    error::AppError,
    middleware::auth::AuthUser,
    routes::{get_user_timezone, local_day_bounds},
    services::{
        gemini::{DailyRemainingContext, build_single_item_analysis},
        scheduler::claim_dispatch,
    },
};

struct AiInFlightGuard {
    user_id: Uuid,
    set: Arc<StdMutex<HashSet<Uuid>>>,
}

impl AiInFlightGuard {
    fn try_acquire(set: Arc<StdMutex<HashSet<Uuid>>>, user_id: Uuid) -> Option<Self> {
        let mut guard = set.lock().unwrap_or_else(|p| p.into_inner());
        if guard.insert(user_id) {
            drop(guard);
            Some(Self { user_id, set })
        } else {
            None
        }
    }
}

impl Drop for AiInFlightGuard {
    fn drop(&mut self) {
        if let Ok(mut guard) = self.set.lock() {
            guard.remove(&self.user_id);
        }
    }
}

fn is_valid_meal_type(meal: &str) -> bool {
    matches!(meal, "BREAKFAST" | "LUNCH" | "DINNER" | "SNACK")
}

pub async fn analyze_food(
    State(state): State<AppState>,
    auth: AuthUser,
    Json(req): Json<AnalyzeFoodRequest>,
) -> Result<Json<AnalyzeFoodResponse>, AppError> {
    if !state
        .rate_limiter
        .check(&format!("food_ai:{}", auth.user_id), 5, Duration::from_secs(60))
        .await
    {
        return Err(AppError::RateLimit(
            "Terlalu cepat mengirim analisis AI. Tunggu sebentar lalu coba lagi.".to_string(),
        ));
    }

    let _in_flight = AiInFlightGuard::try_acquire(state.ai_in_flight.clone(), auth.user_id)
        .ok_or_else(|| {
            AppError::RateLimit(
                "Analisis AI sebelumnya masih diproses. Tunggu hingga selesai.".to_string(),
            )
        })?;
    let raw_text = req.raw_text.trim();
    if raw_text.chars().count() < 2 || raw_text.chars().count() > 500 {
        return Err(AppError::Validation(
            "Teks makanan harus antara 2 sampai 500 karakter.".to_string(),
        ));
    }
    if !is_valid_meal_type(&req.meal_type) {
        return Err(AppError::Validation("Waktu makan tidak valid.".to_string()));
    }

    let tz = get_user_timezone(&state.pool, auth.user_id).await?;
    let today_local = Utc::now().with_timezone(&tz).date_naive();
    let (day_start, day_end) = local_day_bounds(tz, today_local);

    // Cek rate limit harian 20/hari sebelum memanggil Gemini (AGENTS.md §9)
    let used_today: i64 = sqlx::query_scalar(
        "SELECT COUNT(*) FROM public.ai_usage_logs
         WHERE user_id = $1 AND created_at >= $2 AND created_at < $3",
    )
    .bind(auth.user_id)
    .bind(day_start)
    .bind(day_end)
    .fetch_one(&state.pool)
    .await?;

    if used_today >= AI_DAILY_RATE_LIMIT {
        return Err(AppError::RateLimit(
            "Batas analisis AI hari ini (20 kali) sudah habis. Gunakan Input Manual.".to_string(),
        ));
    }

    // Ambil target aktif & konsumsi hari ini untuk konteks sisa kuota
    let target: (i32, f64, f64, f64) = sqlx::query_as(
        "SELECT target_calories, target_carbs_g::float8, target_protein_g::float8, target_fat_g::float8
         FROM public.daily_targets
         WHERE user_id = $1 AND is_active = TRUE
         LIMIT 1",
    )
    .bind(auth.user_id)
    .fetch_optional(&state.pool)
    .await?
    .unwrap_or((1800, 180.0, 135.0, 60.0));

    let consumed: (i64, f64, f64, f64) = sqlx::query_as(
        "SELECT COALESCE(SUM(total_calories), 0),
                COALESCE(SUM(total_carbs_g), 0),
                COALESCE(SUM(total_protein_g), 0),
                COALESCE(SUM(total_fat_g), 0)
         FROM public.food_logs
         WHERE user_id = $1 AND logged_at >= $2 AND logged_at < $3",
    )
    .bind(auth.user_id)
    .bind(day_start)
    .bind(day_end)
    .fetch_one(&state.pool)
    .await?;

    let rem_ctx = DailyRemainingContext {
        remaining_calories: target.0 - consumed.0 as i32,
        remaining_carbs_g: target.1 - consumed.1,
        remaining_protein_g: target.2 - consumed.2,
        remaining_fat_g: target.3 - consumed.3,
    };

    // 1. Cek smart food_cache jika input item tunggal
    if let Some(cache_key) = single_item_cache_key(raw_text) {
        let cached: Option<(Value,)> =
            sqlx::query_as("SELECT food_data FROM public.food_cache WHERE normalized_key = $1")
                .bind(&cache_key)
                .fetch_optional(&state.pool)
                .await?;

        if let Some((food_data,)) = cached
            && let Ok(item) = serde_json::from_value::<FoodItemDto>(food_data)
        {
            sqlx::query(
                "UPDATE public.food_cache SET hit_count = hit_count + 1, updated_at = NOW() WHERE normalized_key = $1",
            )
            .bind(&cache_key)
            .execute(&state.pool)
            .await?;

            let cal_after = consumed.0 as i32 + item.calories;
            let carbs_after = consumed.1 + item.carbs_g;
            let quota_warning = should_warn_quota(target.0, cal_after, target.1 as i32, carbs_after);

            let advice = if quota_warning {
                format!(
                    "Setelah menu ini sisa kalori harianmu {} kkal dan karbo {:.0} g. Makan berikutnya fokus ke protein dan sayur ya.",
                    (target.0 - cal_after).max(0),
                    (target.1 - carbs_after).max(0.0)
                )
            } else {
                format!(
                    "Porsi {} aman untuk target harianmu. Kamu bisa sesuaikan porsi atau metode masak di bawah sebelum menyimpan.",
                    item.name
                )
            };

            let analysis = build_single_item_analysis(item, advice, quota_warning);
            return Ok(Json(AnalyzeFoodResponse {
                analysis,
                remaining_ai_quota: (AI_DAILY_RATE_LIMIT - used_today).max(0),
                from_cache: true,
            }));
        }
    }

    // 2. Reservasi slot kuota AI sebelum memanggil Gemini agar kebal race condition (TOCTOU)
    let usage_id: Uuid =
        sqlx::query_scalar("INSERT INTO public.ai_usage_logs (user_id) VALUES ($1) RETURNING id")
            .bind(auth.user_id)
            .fetch_one(&state.pool)
            .await?;

    // 3. Panggil Gemini AI melalui GeminiService (rollback slot bila upstream down)
    let mut analysis = match state
        .gemini
        .analyze_food(&req.meal_type, raw_text, &rem_ctx)
        .await
    {
        Ok(res) => res,
        Err(err) => {
            if matches!(err, AppError::Upstream(_)) {
                let _ = sqlx::query("DELETE FROM public.ai_usage_logs WHERE id = $1")
                    .bind(usage_id)
                    .execute(&state.pool)
                    .await;
            }
            return Err(err);
        }
    };

    // Hitung ulang quotaWarning secara deterministik di server
    let cal_after = consumed.0 as i32 + analysis.summary.total_calories;
    let carbs_after = consumed.1 + analysis.summary.total_carbs_g;
    analysis.quota_warning = should_warn_quota(target.0, cal_after, target.1 as i32, carbs_after);

    // Simpan ke food_cache jika hasil tepat 1 item dan cocok sebagai single-item key
    if analysis.items.len() == 1
        && let Some(cache_key) = single_item_cache_key(raw_text)
        && let Ok(food_json) = serde_json::to_value(&analysis.items[0])
    {
        let _ = sqlx::query(
            "INSERT INTO public.food_cache (normalized_key, food_data)
             VALUES ($1, $2)
             ON CONFLICT (normalized_key) DO UPDATE
             SET hit_count = public.food_cache.hit_count + 1, updated_at = NOW()",
        )
        .bind(&cache_key)
        .bind(&food_json)
        .execute(&state.pool)
        .await;
    }

    Ok(Json(AnalyzeFoodResponse {
        analysis,
        remaining_ai_quota: (AI_DAILY_RATE_LIMIT - (used_today + 1)).max(0),
        from_cache: false,
    }))
}

pub async fn create_food_log(
    State(state): State<AppState>,
    auth: AuthUser,
    Json(req): Json<CreateFoodLogRequest>,
) -> Result<Json<FoodLogDto>, AppError> {
    if !is_valid_meal_type(&req.meal_type) {
        return Err(AppError::Validation("Waktu makan tidak valid.".to_string()));
    }
    let trimmed_input = req.raw_input_text.trim();
    if trimmed_input.is_empty() || trimmed_input.chars().count() > 500 {
        return Err(AppError::Validation(
            "Nama makanan harus antara 1 sampai 500 karakter.".to_string(),
        ));
    }
    if req
        .ai_advice
        .as_deref()
        .is_some_and(|s| s.chars().count() > 1000)
    {
        return Err(AppError::Validation("Saran AI terlalu panjang.".to_string()));
    }
    if req.total_calories < 0
        || req.total_calories > 20_000
        || !req.total_carbs_g.is_finite()
        || !req.total_protein_g.is_finite()
        || !req.total_fat_g.is_finite()
        || req.total_carbs_g < 0.0
        || req.total_carbs_g > 3000.0
        || req.total_protein_g < 0.0
        || req.total_protein_g > 1500.0
        || req.total_fat_g < 0.0
        || req.total_fat_g > 1500.0
    {
        return Err(AppError::Validation(
            "Nilai kalori atau makro berada di luar batas wajar.".to_string(),
        ));
    }
    if req.items_json.is_empty() || req.items_json.len() > 25 {
        return Err(AppError::Validation(
            "Jumlah item makanan harus antara 1 sampai 25.".to_string(),
        ));
    }

    let items_val = serde_json::to_value(&req.items_json)
        .map_err(|_| AppError::Validation("Format item makanan tidak valid.".to_string()))?;

    let row: (Uuid, DateTime<Utc>) = sqlx::query_as(
        "INSERT INTO public.food_logs (
             user_id, meal_type, raw_input_text, total_calories,
             total_carbs_g, total_protein_g, total_fat_g, ai_advice, items_json
         ) VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9)
         RETURNING id, logged_at",
    )
    .bind(auth.user_id)
    .bind(&req.meal_type)
    .bind(req.raw_input_text.trim())
    .bind(req.total_calories)
    .bind(req.total_carbs_g)
    .bind(req.total_protein_g)
    .bind(req.total_fat_g)
    .bind(req.ai_advice.as_deref())
    .bind(&items_val)
    .fetch_one(&state.pool)
    .await?;

    if state.fcm.is_configured() {
        let state_bg = state.clone();
        let user_id = auth.user_id;
        tokio::spawn(async move {
            let quota_on: bool = sqlx::query_scalar(
                "SELECT COALESCE((SELECT quota_alert_on FROM public.notification_preferences WHERE user_id = $1), TRUE)",
            )
            .bind(user_id)
            .fetch_one(&state_bg.pool)
            .await
            .unwrap_or(true);

            if !quota_on {
                return;
            }

            let target: Option<(i32, f64)> = sqlx::query_as(
                "SELECT target_calories, target_carbs_g::float8
                 FROM public.daily_targets
                 WHERE user_id = $1 AND is_active = TRUE
                 LIMIT 1",
            )
            .bind(user_id)
            .fetch_optional(&state_bg.pool)
            .await
            .ok()
            .flatten();

            let Some((target_cal, target_carbs)) = target else {
                return;
            };

            let Ok(tz) = get_user_timezone(&state_bg.pool, user_id).await else {
                return;
            };
            let today_local = Utc::now().with_timezone(&tz).date_naive();
            let (day_start, day_end) = local_day_bounds(tz, today_local);

            let consumed: (i64, f64) = sqlx::query_as(
                "SELECT COALESCE(SUM(total_calories), 0), COALESCE(SUM(total_carbs_g), 0)
                 FROM public.food_logs
                 WHERE user_id = $1 AND logged_at >= $2 AND logged_at < $3",
            )
            .bind(user_id)
            .bind(day_start)
            .bind(day_end)
            .fetch_one(&state_bg.pool)
            .await
            .unwrap_or((0, 0.0));

            if should_warn_quota(target_cal, consumed.0 as i32, target_carbs as i32, consumed.1) {
                let key = format!("quota-{today_local}");
                if let Ok(true) = claim_dispatch(&state_bg.pool, user_id, &key).await {
                    let rem = (target_cal - consumed.0 as i32).max(0);
                    let body = if rem == 0 {
                        "Asupan harianmu sudah mencapai target kalori. Pilih menu ringan bila masih lapar."
                            .to_string()
                    } else {
                        format!(
                            "Sisa kuota kalorimu tinggal {rem} kkal hari ini. Cek ringkasan di beranda."
                        )
                    };
                    let _ = state_bg
                        .fcm
                        .send_push_to_user(
                            &state_bg.pool,
                            user_id,
                            "Kuota hampir habis",
                            &body,
                            "/home",
                            false,
                        )
                        .await;
                }
            }
        });
    }

    Ok(Json(FoodLogDto {
        id: row.0,
        meal_type: req.meal_type,
        raw_input_text: req.raw_input_text,
        total_calories: req.total_calories,
        total_carbs_g: req.total_carbs_g,
        total_protein_g: req.total_protein_g,
        total_fat_g: req.total_fat_g,
        ai_advice: req.ai_advice,
        items_json: req.items_json,
        logged_at: row.1,
    }))
}

pub async fn delete_food_log(
    State(state): State<AppState>,
    auth: AuthUser,
    Path(id): Path<Uuid>,
) -> Result<StatusCode, AppError> {
    let res = sqlx::query("DELETE FROM public.food_logs WHERE id = $1 AND user_id = $2")
        .bind(id)
        .bind(auth.user_id)
        .execute(&state.pool)
        .await?;

    if res.rows_affected() == 0 {
        return Err(AppError::NotFound("Catatan makanan tidak ditemukan.".to_string()));
    }
    Ok(StatusCode::NO_CONTENT)
}

pub async fn frequent_foods(
    State(state): State<AppState>,
    auth: AuthUser,
) -> Result<Json<Vec<String>>, AppError> {
    let rows: Vec<(String,)> = sqlx::query_as(
        "SELECT raw_input_text
         FROM public.food_logs
         WHERE user_id = $1
         GROUP BY raw_input_text
         ORDER BY COUNT(*) DESC, MAX(logged_at) DESC
         LIMIT 6",
    )
    .bind(auth.user_id)
    .fetch_all(&state.pool)
    .await?;

    Ok(Json(rows.into_iter().map(|(s,)| s).collect()))
}
