use chrono::{DateTime, NaiveDate, Utc};
use serde::{Deserialize, Serialize};
use uuid::Uuid;

use super::nutrition::{ActivityLevel, Gender};

#[derive(Debug, Clone, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct AuthUserDto {
    pub id: Uuid,
    pub email: String,
    pub full_name: Option<String>,
    pub avatar_url: Option<String>,
    pub has_profile: bool,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct GoogleAuthRequest {
    pub id_token: String,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct AuthResponse {
    pub access_token: String,
    pub user: AuthUserDto,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct UserProfileDto {
    pub user_id: Uuid,
    pub full_name: Option<String>,
    pub gender: Gender,
    pub birth_date: NaiveDate,
    pub height_cm: f64,
    pub current_weight_kg: f64,
    pub target_weight_kg: f64,
    pub last_calibrated_kg: f64,
    pub activity_level: ActivityLevel,
    pub timezone: String,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct DailyTargetDto {
    pub id: Uuid,
    pub bmr: i32,
    pub tdee: i32,
    pub target_calories: i32,
    pub target_carbs_g: i32,
    pub target_protein_g: i32,
    pub target_fat_g: i32,
    pub target_water_ml: i32,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct OnboardingRequest {
    pub full_name: Option<String>,
    pub gender: Gender,
    pub birth_date: NaiveDate,
    pub height_cm: f64,
    pub current_weight_kg: f64,
    pub target_weight_kg: f64,
    pub activity_level: ActivityLevel,
    pub timezone: Option<String>,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct OnboardingResponse {
    pub profile: UserProfileDto,
    pub target: DailyTargetDto,
    pub hit_safe_minimum: bool,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct FoodItemDto {
    pub name: String,
    pub portion_desc: String,
    #[serde(default)]
    pub cooking_method: String,
    pub calories: i32,
    pub carbs_g: f64,
    pub protein_g: f64,
    pub fat_g: f64,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct FoodAnalysisSummaryDto {
    pub total_calories: i32,
    pub total_carbs_g: f64,
    pub total_protein_g: f64,
    pub total_fat_g: f64,
}

/// Kontrak JSON 1:1 sesuai PRD §6.3
#[derive(Debug, Clone, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct FoodAnalysisResultDto {
    pub items: Vec<FoodItemDto>,
    pub summary: FoodAnalysisSummaryDto,
    pub adjustment_advice: String,
    pub quota_warning: bool,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct AnalyzeFoodRequest {
    pub meal_type: String,
    pub raw_text: String,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct AnalyzeFoodResponse {
    #[serde(flatten)]
    pub analysis: FoodAnalysisResultDto,
    pub remaining_ai_quota: i64,
    pub from_cache: bool,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct CreateFoodLogRequest {
    pub meal_type: String,
    pub raw_input_text: String,
    pub total_calories: i32,
    pub total_carbs_g: f64,
    pub total_protein_g: f64,
    pub total_fat_g: f64,
    pub ai_advice: Option<String>,
    pub items_json: Vec<FoodItemDto>,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct FoodLogDto {
    pub id: Uuid,
    pub meal_type: String,
    pub raw_input_text: String,
    pub total_calories: i32,
    pub total_carbs_g: f64,
    pub total_protein_g: f64,
    pub total_fat_g: f64,
    pub ai_advice: Option<String>,
    pub items_json: Vec<FoodItemDto>,
    pub logged_at: DateTime<Utc>,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct CreateWaterLogRequest {
    pub amount_ml: i32,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct WaterLogDto {
    pub id: Uuid,
    pub amount_ml: i32,
    pub logged_at: DateTime<Utc>,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct CreateWeightLogRequest {
    pub weight_kg: f64,
    pub note: Option<String>,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct WeightLogDto {
    pub id: Uuid,
    pub weight_kg: f64,
    pub note: Option<String>,
    pub logged_at: DateTime<Utc>,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct WeightLogResponse {
    pub log: WeightLogDto,
    pub should_recalibrate: bool,
    pub delta_from_calibration_kg: f64,
    pub proposed_target: Option<DailyTargetDto>,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct RecalibrateRequest {
    pub weight_kg: f64,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct CreateWorkoutLogRequest {
    pub workout_key: String,
    pub workout_title: String,
    pub category: String,
    pub duration_minutes: i32,
    pub estimated_calories_burned: i32,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct WorkoutLogDto {
    pub id: Uuid,
    pub workout_key: String,
    pub workout_title: String,
    pub category: String,
    pub duration_minutes: i32,
    pub estimated_calories_burned: i32,
    pub completed_at: DateTime<Utc>,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct NotificationPreferencesDto {
    pub meal_reminder_on: bool,
    pub breakfast_time: String,
    pub lunch_time: String,
    pub dinner_time: String,
    pub water_reminder_on: bool,
    pub water_interval_hours: i32,
    pub weigh_in_reminder_on: bool,
    pub weigh_in_day_of_week: i32,
    pub workout_reminder_on: bool,
    pub quota_alert_on: bool,
    pub re_engagement_on: bool,
    pub quiet_hours_start: String,
    pub quiet_hours_end: String,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct RegisterDeviceTokenRequest {
    pub fcm_token: String,
    pub platform: String,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct DashboardResponseDto {
    pub profile: UserProfileDto,
    pub target: DailyTargetDto,
    pub date: NaiveDate,
    pub consumed_calories: i32,
    pub consumed_carbs_g: f64,
    pub consumed_protein_g: f64,
    pub consumed_fat_g: f64,
    pub water_ml: i32,
    pub streak_days: i32,
    pub quota_warning: bool,
    pub logged_dates_week: Vec<NaiveDate>,
    pub food_logs: Vec<FoodLogDto>,
    pub workout_logs_week: Vec<WorkoutLogDto>,
    pub remaining_ai_quota: i64,
}
