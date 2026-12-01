use chrono::NaiveDate;
use serde::{Deserialize, Serialize};

pub const DAILY_DEFICIT_KCAL: f64 = 500.0;
pub const MIN_CALORIES_MALE: f64 = 1500.0;
pub const MIN_CALORIES_FEMALE: f64 = 1200.0;
pub const CARBS_RATIO: f64 = 0.40;
pub const PROTEIN_RATIO: f64 = 0.30;
pub const FAT_RATIO: f64 = 0.30;
pub const WATER_ML_PER_KG: f64 = 35.0;
pub const QUOTA_WARNING_THRESHOLD: f64 = 0.20;
pub const RECALIBRATION_DELTA_KG: f64 = 2.0;
pub const AI_DAILY_RATE_LIMIT: i64 = 20;

#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "SCREAMING_SNAKE_CASE")]
pub enum Gender {
    Male,
    Female,
}

impl Gender {
    pub fn as_str(&self) -> &'static str {
        match self {
            Self::Male => "MALE",
            Self::Female => "FEMALE",
        }
    }

    pub fn from_db(s: &str) -> Option<Self> {
        match s {
            "MALE" => Some(Self::Male),
            "FEMALE" => Some(Self::Female),
            _ => None,
        }
    }
}

#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "SCREAMING_SNAKE_CASE")]
pub enum ActivityLevel {
    Sedentary,
    Light,
    Moderate,
    Active,
}

impl ActivityLevel {
    pub fn factor(&self) -> f64 {
        match self {
            Self::Sedentary => 1.2,
            Self::Light => 1.375,
            Self::Moderate => 1.55,
            Self::Active => 1.725,
        }
    }

    pub fn as_str(&self) -> &'static str {
        match self {
            Self::Sedentary => "SEDENTARY",
            Self::Light => "LIGHT",
            Self::Moderate => "MODERATE",
            Self::Active => "ACTIVE",
        }
    }

    pub fn from_db(s: &str) -> Option<Self> {
        match s {
            "SEDENTARY" => Some(Self::Sedentary),
            "LIGHT" => Some(Self::Light),
            "MODERATE" => Some(Self::Moderate),
            "ACTIVE" => Some(Self::Active),
            _ => None,
        }
    }
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct NutritionPlan {
    pub bmr: i32,
    pub tdee: i32,
    pub target_calories: i32,
    pub target_carbs_g: i32,
    pub target_protein_g: i32,
    pub target_fat_g: i32,
    pub target_water_ml: i32,
    pub hit_safe_minimum: bool,
}

pub fn round_half_up(value: f64) -> i32 {
    (value + 1e-9).round() as i32
}

pub fn calculate_age(birth_date: NaiveDate, today: NaiveDate) -> i32 {
    use chrono::Datelike;
    let mut age = today.year() - birth_date.year();
    if (today.month(), today.day()) < (birth_date.month(), birth_date.day()) {
        age -= 1;
    }
    age.max(0)
}

/// Menghitung BMR, TDEE, Target Defisit Aman, Makro, dan Target Air (Mifflin-St Jeor).
/// Pembulatan dilakukan hanya di akhir (half-up), dan makro dihitung dari target kalori bulat.
pub fn calculate_nutrition_plan(
    gender: Gender,
    age_years: i32,
    height_cm: f64,
    weight_kg: f64,
    activity: ActivityLevel,
) -> NutritionPlan {
    let gender_offset = match gender {
        Gender::Male => 5.0,
        Gender::Female => -161.0,
    };
    let bmr_raw = (10.0 * weight_kg) + (6.25 * height_cm) - (5.0 * age_years as f64) + gender_offset;
    let tdee_raw = bmr_raw * activity.factor();
    let min_kcal = match gender {
        Gender::Male => MIN_CALORIES_MALE,
        Gender::Female => MIN_CALORIES_FEMALE,
    };
    let deficit_raw = tdee_raw - DAILY_DEFICIT_KCAL;
    let hit_safe_minimum = deficit_raw < min_kcal;
    let target_calories = round_half_up(deficit_raw.max(min_kcal));

    let target_carbs_g = round_half_up((CARBS_RATIO * target_calories as f64) / 4.0);
    let target_protein_g = round_half_up((PROTEIN_RATIO * target_calories as f64) / 4.0);
    let target_fat_g = round_half_up((FAT_RATIO * target_calories as f64) / 9.0);
    let target_water_ml = round_half_up(weight_kg * WATER_ML_PER_KG);

    NutritionPlan {
        bmr: round_half_up(bmr_raw),
        tdee: round_half_up(tdee_raw),
        target_calories,
        target_carbs_g,
        target_protein_g,
        target_fat_g,
        target_water_ml,
        hit_safe_minimum,
    }
}

pub fn should_warn_quota(
    target_calories: i32,
    consumed_calories_after: i32,
    target_carbs_g: i32,
    consumed_carbs_after: f64,
) -> bool {
    if target_calories <= 0 || target_carbs_g <= 0 {
        return false;
    }
    let rem_cal_ratio = (target_calories - consumed_calories_after) as f64 / target_calories as f64;
    let rem_carb_ratio = (target_carbs_g as f64 - consumed_carbs_after) / target_carbs_g as f64;
    rem_cal_ratio < QUOTA_WARNING_THRESHOLD || rem_carb_ratio < QUOTA_WARNING_THRESHOLD
}

pub fn needs_recalibration(current_weight_kg: f64, last_calibrated_kg: f64) -> bool {
    (current_weight_kg - last_calibrated_kg).abs() >= RECALIBRATION_DELTA_KG - 1e-9
}

pub fn estimate_workout_calories(met: f64, weight_kg: f64, duration_minutes: i32) -> i32 {
    if met <= 0.0 || weight_kg <= 0.0 || duration_minutes <= 0 {
        return 0;
    }
    round_half_up(met * weight_kg * (duration_minutes as f64 / 60.0))
}

pub fn parse_hhmm_minutes(hhmm: &str) -> Option<i32> {
    let mut parts = hhmm.trim().split(':');
    let h = parts.next()?.parse::<i32>().ok()?;
    let m = parts.next()?.parse::<i32>().ok()?;
    if (0..=23).contains(&h) && (0..=59).contains(&m) {
        Some(h * 60 + m)
    } else {
        None
    }
}

/// Menangani rentang Quiet Hours termasuk yang melewati tengah malam (mis. 22:00 - 06:00).
pub fn is_within_quiet_hours(minute_of_day: i32, start_hhmm: &str, end_hhmm: &str) -> bool {
    let Some(start) = parse_hhmm_minutes(start_hhmm) else {
        return false;
    };
    let Some(end) = parse_hhmm_minutes(end_hhmm) else {
        return false;
    };
    if start == end {
        return false;
    }
    if start < end {
        minute_of_day >= start && minute_of_day < end
    } else {
        minute_of_day >= start || minute_of_day < end
    }
}

/// Menghasilkan cache key hanya untuk input makanan tunggal (tanpa pemisah koma/"dan").
pub fn single_item_cache_key(raw_text: &str) -> Option<String> {
    let lower = raw_text.trim().to_lowercase();
    if lower.is_empty()
        || lower.contains(',')
        || lower.contains(';')
        || lower.contains('\n')
        || lower.split_whitespace().any(|w| w == "dan" || w == "serta")
    {
        return None;
    }
    let normalized: String = lower
        .chars()
        .map(|c| if c.is_ascii_alphanumeric() { c } else { '_' })
        .collect();
    let collapsed: Vec<&str> = normalized.split('_').filter(|s| !s.is_empty()).collect();
    if collapsed.is_empty() {
        None
    } else {
        Some(collapsed.join("_"))
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn test_vector_male_moderate() {
        let plan = calculate_nutrition_plan(Gender::Male, 30, 175.0, 80.0, ActivityLevel::Moderate);
        assert_eq!(plan.bmr, 1749);
        assert_eq!(plan.tdee, 2711);
        assert_eq!(plan.target_calories, 2211);
        assert_eq!(plan.target_carbs_g, 221);
        assert_eq!(plan.target_protein_g, 166);
        assert_eq!(plan.target_fat_g, 74);
        assert_eq!(plan.target_water_ml, 2800);
        assert!(!plan.hit_safe_minimum);
    }

    #[test]
    fn test_vector_female_light() {
        let plan = calculate_nutrition_plan(Gender::Female, 25, 160.0, 60.0, ActivityLevel::Light);
        assert_eq!(plan.bmr, 1314);
        assert_eq!(plan.tdee, 1807);
        assert_eq!(plan.target_calories, 1307);
        assert_eq!(plan.target_carbs_g, 131);
        assert_eq!(plan.target_protein_g, 98);
        assert_eq!(plan.target_fat_g, 44);
        assert_eq!(plan.target_water_ml, 2100);
        assert!(!plan.hit_safe_minimum);
    }

    #[test]
    fn test_vector_female_hits_safe_minimum() {
        let plan =
            calculate_nutrition_plan(Gender::Female, 40, 150.0, 50.0, ActivityLevel::Sedentary);
        assert_eq!(plan.bmr, 1077);
        assert_eq!(plan.tdee, 1292);
        assert_eq!(plan.target_calories, 1200);
        assert_eq!(plan.target_carbs_g, 120);
        assert_eq!(plan.target_protein_g, 90);
        assert_eq!(plan.target_fat_g, 40);
        assert_eq!(plan.target_water_ml, 1750);
        assert!(plan.hit_safe_minimum);
    }

    #[test]
    fn test_vector_male_hits_safe_minimum() {
        let plan = calculate_nutrition_plan(Gender::Male, 50, 160.0, 52.0, ActivityLevel::Sedentary);
        assert_eq!(plan.target_calories, 1500);
        assert!(plan.hit_safe_minimum);
    }

    #[test]
    fn test_age_birthday_boundary() {
        let bday = NaiveDate::from_ymd_opt(1996, 5, 14).unwrap();
        let before = NaiveDate::from_ymd_opt(2026, 5, 13).unwrap();
        let exact = NaiveDate::from_ymd_opt(2026, 5, 14).unwrap();
        assert_eq!(calculate_age(bday, before), 29);
        assert_eq!(calculate_age(bday, exact), 30);
    }

    #[test]
    fn test_half_up_rounding() {
        assert_eq!(round_half_up(2.5), 3);
        assert_eq!(round_half_up(2.49), 2);
    }

    #[test]
    fn test_quota_warning_threshold() {
        assert!(!should_warn_quota(2000, 1500, 200, 150.0));
        assert!(should_warn_quota(2000, 1620, 200, 120.0)); // cal < 20% left
        assert!(should_warn_quota(2000, 1000, 200, 170.0)); // carbs < 20% left
    }

    #[test]
    fn test_quiet_hours_midnight_crossing() {
        assert!(is_within_quiet_hours(23 * 60, "22:00", "06:00"));
        assert!(is_within_quiet_hours(0, "22:00", "06:00"));
        assert!(is_within_quiet_hours(5 * 60 + 59, "22:00", "06:00"));
        assert!(!is_within_quiet_hours(6 * 60, "22:00", "06:00"));
        assert!(!is_within_quiet_hours(14 * 60, "22:00", "06:00"));
    }

    #[test]
    fn test_single_item_cache_key() {
        assert_eq!(
            single_item_cache_key("Nasi Merah 100g"),
            Some("nasi_merah_100g".to_string())
        );
        assert_eq!(
            single_item_cache_key("nasi merah 1 centong, tempe goreng 2 potong"),
            None
        );
        assert_eq!(single_item_cache_key("nasi putih dan telur"), None);
    }
}
