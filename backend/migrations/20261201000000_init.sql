-- yukDiet PostgreSQL Schema (Rust Axum + SQLx Backend)
-- Sesuai PRD v1.0 & AGENTS.md

-- 1. Tabel Akun Pengguna (Google Sign-In Only)
CREATE TABLE IF NOT EXISTS public.users (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    google_sub TEXT UNIQUE NOT NULL,
    email TEXT UNIQUE NOT NULL,
    full_name TEXT,
    avatar_url TEXT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 2. Tabel Profil Fisik Pengguna
CREATE TABLE IF NOT EXISTS public.user_profiles (
    user_id UUID PRIMARY KEY REFERENCES public.users(id) ON DELETE CASCADE,
    full_name TEXT,
    gender TEXT CHECK (gender IN ('MALE', 'FEMALE')) NOT NULL,
    birth_date DATE NOT NULL,
    height_cm DOUBLE PRECISION NOT NULL CHECK (height_cm BETWEEN 100 AND 250),
    current_weight_kg DOUBLE PRECISION NOT NULL CHECK (current_weight_kg BETWEEN 30 AND 300),
    target_weight_kg DOUBLE PRECISION NOT NULL CHECK (target_weight_kg BETWEEN 30 AND 300),
    last_calibrated_kg DOUBLE PRECISION NOT NULL CHECK (last_calibrated_kg BETWEEN 30 AND 300),
    activity_level TEXT CHECK (activity_level IN ('SEDENTARY', 'LIGHT', 'MODERATE', 'ACTIVE')) NOT NULL,
    timezone TEXT NOT NULL DEFAULT 'Asia/Jakarta',
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 3. Tabel Target Harian (BMR, TDEE, Kalori & Makro)
CREATE TABLE IF NOT EXISTS public.daily_targets (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
    bmr INTEGER NOT NULL,
    tdee INTEGER NOT NULL,
    target_calories INTEGER NOT NULL,
    target_carbs_g INTEGER NOT NULL,
    target_protein_g INTEGER NOT NULL,
    target_fat_g INTEGER NOT NULL,
    target_water_ml INTEGER NOT NULL,
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE UNIQUE INDEX IF NOT EXISTS idx_daily_targets_one_active_per_user
    ON public.daily_targets(user_id)
    WHERE is_active = TRUE;

-- 4. Tabel Log Makanan Harian
CREATE TABLE IF NOT EXISTS public.food_logs (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
    meal_type TEXT CHECK (meal_type IN ('BREAKFAST', 'LUNCH', 'DINNER', 'SNACK')) NOT NULL,
    raw_input_text TEXT NOT NULL,
    total_calories INTEGER NOT NULL CHECK (total_calories >= 0),
    total_carbs_g DOUBLE PRECISION NOT NULL CHECK (total_carbs_g >= 0),
    total_protein_g DOUBLE PRECISION NOT NULL CHECK (total_protein_g >= 0),
    total_fat_g DOUBLE PRECISION NOT NULL CHECK (total_fat_g >= 0),
    ai_advice TEXT,
    items_json JSONB NOT NULL,
    logged_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 5. Tabel Smart Cache Gizi (Server-side untuk hemat kuota AI)
CREATE TABLE IF NOT EXISTS public.food_cache (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    normalized_key TEXT UNIQUE NOT NULL,
    food_data JSONB NOT NULL,
    hit_count INTEGER NOT NULL DEFAULT 1,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 6. Tabel Log Minum Air
CREATE TABLE IF NOT EXISTS public.water_logs (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
    amount_ml INTEGER NOT NULL CHECK (amount_ml > 0 AND amount_ml <= 5000),
    logged_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 7. Tabel Log Berat Badan
CREATE TABLE IF NOT EXISTS public.weight_logs (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
    weight_kg DOUBLE PRECISION NOT NULL CHECK (weight_kg BETWEEN 30 AND 300),
    note TEXT,
    logged_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 8. Tabel Log Olahraga Mingguan (FR-08)
CREATE TABLE IF NOT EXISTS public.workout_logs (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
    workout_key TEXT NOT NULL,
    workout_title TEXT NOT NULL,
    category TEXT CHECK (category IN ('CARDIO', 'STRENGTH', 'MOBILITY')) NOT NULL,
    duration_minutes INTEGER NOT NULL CHECK (duration_minutes > 0),
    estimated_calories_burned INTEGER NOT NULL CHECK (estimated_calories_burned >= 0),
    completed_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 9. Tabel Preferensi Notifikasi
CREATE TABLE IF NOT EXISTS public.notification_preferences (
    user_id UUID PRIMARY KEY REFERENCES public.users(id) ON DELETE CASCADE,
    meal_reminder_on BOOLEAN NOT NULL DEFAULT TRUE,
    breakfast_time TEXT NOT NULL DEFAULT '07:30',
    lunch_time TEXT NOT NULL DEFAULT '12:00',
    dinner_time TEXT NOT NULL DEFAULT '18:30',
    water_reminder_on BOOLEAN NOT NULL DEFAULT TRUE,
    water_interval_hours INTEGER NOT NULL DEFAULT 2 CHECK (water_interval_hours IN (1, 2, 3)),
    weigh_in_reminder_on BOOLEAN NOT NULL DEFAULT TRUE,
    weigh_in_day_of_week INTEGER NOT NULL DEFAULT 1 CHECK (weigh_in_day_of_week BETWEEN 1 AND 7),
    workout_reminder_on BOOLEAN NOT NULL DEFAULT TRUE,
    quota_alert_on BOOLEAN NOT NULL DEFAULT TRUE,
    re_engagement_on BOOLEAN NOT NULL DEFAULT TRUE,
    quiet_hours_start TEXT NOT NULL DEFAULT '22:00',
    quiet_hours_end TEXT NOT NULL DEFAULT '06:00',
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 10. Tabel Token Perangkat Firebase FCM
CREATE TABLE IF NOT EXISTS public.user_device_tokens (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
    fcm_token TEXT NOT NULL,
    platform TEXT CHECK (platform IN ('ANDROID', 'IOS')) NOT NULL,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    UNIQUE (user_id, fcm_token)
);

-- 11. Tabel Audit Rate Limit Analisis AI (20/hari per pengguna)
CREATE TABLE IF NOT EXISTS public.ai_usage_logs (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- Index untuk mempercepat query harian & grafik
CREATE INDEX IF NOT EXISTS idx_food_logs_user_date ON public.food_logs(user_id, logged_at DESC);
CREATE INDEX IF NOT EXISTS idx_water_logs_user_date ON public.water_logs(user_id, logged_at DESC);
CREATE INDEX IF NOT EXISTS idx_weight_logs_user_date ON public.weight_logs(user_id, logged_at DESC);
CREATE INDEX IF NOT EXISTS idx_workout_logs_user_date ON public.workout_logs(user_id, completed_at DESC);
CREATE INDEX IF NOT EXISTS idx_device_tokens_user ON public.user_device_tokens(user_id);
CREATE INDEX IF NOT EXISTS idx_ai_usage_user_date ON public.ai_usage_logs(user_id, created_at DESC);
