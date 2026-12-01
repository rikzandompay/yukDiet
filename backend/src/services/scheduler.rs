use std::time::Duration;

use chrono::{Datelike, Timelike, Utc, Weekday};
use chrono_tz::Tz;
use sqlx::PgPool;
use uuid::Uuid;

use crate::AppState;

pub fn spawn_push_scheduler(state: AppState) {
    if !state.fcm.is_configured() {
        tracing::info!("FCM service account / token belum terpasang; push scheduler idle");
        return;
    }

    tokio::spawn(async move {
        let mut ticker = tokio::time::interval(Duration::from_secs(900));
        loop {
            ticker.tick().await;
            if let Err(err) = run_scheduler_tick(&state).await {
                tracing::warn!(error = %err, "Gagal menjalankan tick push scheduler");
            }
        }
    });
}

pub async fn claim_dispatch(
    pool: &PgPool,
    user_id: Uuid,
    dispatch_key: &str,
) -> Result<bool, sqlx::Error> {
    let row: Option<(String,)> = sqlx::query_as(
        "INSERT INTO public.push_dispatch_logs (user_id, dispatch_key)
         VALUES ($1, $2)
         ON CONFLICT (user_id, dispatch_key) DO NOTHING
         RETURNING dispatch_key",
    )
    .bind(user_id)
    .bind(dispatch_key)
    .fetch_optional(pool)
    .await?;
    Ok(row.is_some())
}

async fn run_scheduler_tick(state: &AppState) -> Result<(), sqlx::Error> {
    let users: Vec<(Uuid, String, bool)> = sqlx::query_as(
        "SELECT DISTINCT u.user_id,
                COALESCE(up.timezone, 'Asia/Jakarta'),
                COALESCE(np.re_engagement_on, TRUE)
         FROM public.user_device_tokens u
         LEFT JOIN public.user_profiles up ON up.user_id = u.user_id
         LEFT JOIN public.notification_preferences np ON np.user_id = u.user_id",
    )
    .fetch_all(&state.pool)
    .await?;

    let now_utc = Utc::now();

    for (user_id, tz_name, re_engagement_on) in users {
        let tz: Tz = tz_name.parse().unwrap_or(chrono_tz::Asia::Jakarta);
        let local_now = now_utc.with_timezone(&tz);
        let hour = local_now.hour();

        if local_now.weekday() == Weekday::Sun && (19..=21).contains(&hour) {
            let iso = local_now.iso_week();
            let key = format!("weekly-{}-W{:02}", iso.year(), iso.week());
            if claim_dispatch(&state.pool, user_id, &key).await? {
                let meals: i64 = sqlx::query_scalar(
                    "SELECT COUNT(*) FROM public.food_logs
                     WHERE user_id = $1 AND logged_at >= NOW() - INTERVAL '7 days'",
                )
                .bind(user_id)
                .fetch_one(&state.pool)
                .await
                .unwrap_or(0);

                let workouts: i64 = sqlx::query_scalar(
                    "SELECT COUNT(*) FROM public.workout_logs
                     WHERE user_id = $1 AND completed_at >= NOW() - INTERVAL '7 days'",
                )
                .bind(user_id)
                .fetch_one(&state.pool)
                .await
                .unwrap_or(0);

                let body = format!(
                    "Minggu ini kamu mencatat {meals} kali makan dan {workouts} sesi olahraga. Cek progres berat badanmu!"
                );
                let _ = state
                    .fcm
                    .send_push_to_user(
                        &state.pool,
                        user_id,
                        "Ringkasan Diet Mingguan",
                        &body,
                        "/progress",
                        false,
                    )
                    .await;
            }
        }

        if re_engagement_on && (18..=21).contains(&hour) {
            let recent_meals: i64 = sqlx::query_scalar(
                "SELECT COUNT(*) FROM public.food_logs
                 WHERE user_id = $1 AND logged_at >= NOW() - INTERVAL '24 hours'",
            )
            .bind(user_id)
            .fetch_one(&state.pool)
            .await
            .unwrap_or(0);

            if recent_meals == 0 {
                let key = format!("reengage-{}", local_now.date_naive());
                if claim_dispatch(&state.pool, user_id, &key).await? {
                    let _ = state
                        .fcm
                        .send_push_to_user(
                            &state.pool,
                            user_id,
                            "Belum ada catatan hari ini",
                            "Yuk catat menu makanmu hari ini agar streak tetap terjaga.",
                            "/log-food",
                            false,
                        )
                        .await;
                }
            }
        }
    }

    Ok(())
}
