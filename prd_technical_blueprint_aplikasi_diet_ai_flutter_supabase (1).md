# Product Requirements Document (PRD) & Technical Blueprint

## Aplikasi Diet Penurun Berat Badan Berbasis AI Nutritionist & Smart Reminder

**Versi Dokumen:** 1.0 (MVP Blueprint - Mobile)
**Tech Stack Utama:** Flutter (Dart), Rust (Axum 0.8 + SQLx 0.8), PostgreSQL 16, Google Sign-In Only, Gemini API, Local Notifications + Firebase FCM
**Target Platform:** Android & iOS (Native Mobile App)

## 1. Ringkasan Eksekutif & Visi Produk

### 1.1 Latar Belakang Masalah

Banyak orang gagal menurunkan berat badan bukan karena kurang niat, melainkan karena dua hambatan utama:

1. **Friksi Pencatatan Makanan:** Menghitung kalori makanan lokal Indonesia (seperti nasi merah, tempe goreng, sayur sop) secara manual terasa rumit dan memakan waktu.

2. **Kurangnya Konsistensi:** Pengguna sering lupa mencatat makan, lupa minum air, atau tidak sadar bahwa asupan karbohidrat/kalori hariannya sudah hampir melewati batas.

### 1.2 Solusi Produk

Membangun aplikasi mobile *cross-platform* berbasis **Flutter** dan **Backend Rust (Axum + PostgreSQL)** dengan autentikasi **Google Sign-In Only** yang menggabungkan:

* **AI Nutritionist (Natural Language Logging):** Pengguna cukup mengetik menu harian secara bebas; AI memecah item, mengestimasi kalori & makronutrisi standar porsi Indonesia, serta memberikan **saran penyesuaian porsi/menu** secara *real-time* berdasarkan sisa kuota harian pengguna.

* **Hybrid Smart Notification (Offline-First + Firebase FCM):** Sistem pengingat terjadwal menggunakan *Local Notification* bawaan Android/iOS untuk jadwal harian agar tetap berbunyi akurat saat offline, dipadukan dengan **Firebase Cloud Messaging (FCM)** untuk push dari server (ringkasan progres mingguan, pengingat lintas perangkat, dan re-engagement) dengan penghormatan penuh terhadap *Quiet Hours*.

### 1.3 Batasan Ruang Lingkup (Scope)

* **In-Scope (MVP):** Autentikasi, Onboarding & Kalkulator Metabolisme, Smart Food Logging (AI + Cache + Manual), Water Tracker, Weight Tracker & Auto-Recalibration, Rekomendasi Olahraga berbasis Level Aktivitas, Dashboard Harian, dan Sistem Notifikasi Lokal & Event-Based.

* **Out-of-Scope (Fase 2):** *Barcode scanner*, *image-to-calorie* (foto makanan), *Intermittent Fasting timer*, integrasi Google Health Connect / Apple HealthKit, dan fitur komunitas.

## 2. Kebutuhan Fungsional (Functional Requirements)

### FR-01: Onboarding & Mesin Kalkulasi Metabolisme

Pengguna baru wajib mengisi data profil: usia, jenis kelamin, tinggi badan (cm), berat badan saat ini (kg), berat badan target (kg), dan tingkat aktivitas fisik.

Sistem menghitung target harian menggunakan persamaan **Mifflin-St Jeor**:

* **BMR Pria:**
  

  $$
  BMR = (10 \times \text{berat}_{\text{kg}}) + (6.25 \times \text{tinggi}_{\text{cm}}) - (5 \times \text{usia}) + 5
  $$

* **BMR Wanita:**
  

  $$
  BMR = (10 \times \text{berat}_{\text{kg}}) + (6.25 \times \text{tinggi}_{\text{cm}}) - (5 \times \text{usia}) - 161
  $$

* **TDEE (Total Daily Energy Expenditure):**
  

  $$
  TDEE = BMR \times \text{Faktor Aktivitas}
  $$

  
  *(Sedentary:* $1.2$*, Light:* $1.375$*, Moderate:* $1.55$*, Active:* $1.725$*)*

* **Target Defisit Kalori Aman:**
  

  $$
  \text{Target Kalori} = \max(TDEE - 500,\ BMR_{min})
  $$

  
  *(Batas aman minimum* $1.200$ *kkal untuk wanita dan* $1.500$ *kkal untuk pria).*

* **Distribusi Makronutrisi Default (Diet Penurunan Berat Badan):**

  * **Karbohidrat (**$40\%$**):** $\frac{0.40 \times \text{Target Kalori}}{4}\text{ gram}$

  * **Protein (**$30\%$**):** $\frac{0.30 \times \text{Target Kalori}}{4}\text{ gram}$

  * **Lemak (**$30\%$**):** $\frac{0.30 \times \text{Target Kalori}}{9}\text{ gram}$

* **Target Air Harian:**
  

  $$
  \text{Target Air (ml)} = \text{berat}_{\text{kg}} \times 35
  $$

### FR-02: Smart Food & Calorie Logging (AI-Powered)

* **Input Bahasa Natural:** Pengguna memilih waktu makan (*Sarapan, Makan Siang, Makan Malam, Camilan*) lalu mengetik teks bebas, contoh: *"nasi merah 1 centong, tempe goreng 2 potong, sayur sop"*.

* **AI Parsing & Context-Aware Adjustment:** Aplikasi memanggil **Endpoint Rust `POST /api/v1/food/analyze`** dengan membawa teks makanan dan konteks sisa kalori/makro hari ini. AI mengembalikan:

  1. Rincian kalori, karbohidrat, protein, dan lemak per item makanan.

  2. Asumsi porsi dan metode memasak (digoreng/dikukus/direbus).

  3. **Saran Penyesuaian:** Rekomendasi konkret untuk makan berikutnya atau substitusi porsi.

* **Koreksi Cepat (Interactive Preview):** Sebelum disimpan ke database, pengguna dapat mengubah pengali porsi (misal $0.5\times$, $1\times$, $1.5\times$) atau mengganti metode masak (*goreng* $\rightarrow$ *kukus*) dan angka total langsung terhitung ulang di sisi klien.

### FR-03: Smart Caching (JSONB) & Fallback Manual

* Item makanan tunggal yang sering diinput disimpan ke tabel `food_cache` di PostgreSQL untuk menghemat kuota API AI dan mempercepat respons.

* Menyediakan tab **Input Manual** bagi pengguna yang ingin memasukkan angka kalori langsung dari label kemasan.

### FR-04: Water Intake Tracker

* Menampilkan progres minum air harian dalam bentuk visual gelas/liter.

* Tombol *Quick-Add* (`+250 ml` / `+1 Gelas`, `+500 ml`) dan fitur *Undo* jika salah tekan.

### FR-05: Weight & Progress Tracking + Auto-Recalibration

* Pencatatan berat badan berkala dengan grafik garis (*line chart*) membandingkan tren berat aktual terhadap garis target.

* **Auto-Recalibration:** Jika selisih berat badan terbaru mencapai $\ge 2\text{ kg}$ dari berat saat kalibrasi terakhir, sistem memunculkan modal penawaran hitung ulang BMR, TDEE, dan target makro agar penurunan berat badan tidak mengalami *plateau*.

### FR-06: Sistem Notifikasi Cerdas (Local & Event-Based)

| Kategori | Pemicu (Trigger) | Mekanisme | Contoh Pesan | 
| ----- | ----- | ----- | ----- | 
| **Jadwal Makan** | Jam tetap (bisa diatur user) | Local Notification (Harian) | *"Waktunya makan siang! Catat menumu agar AI bisa hitung sisa kuotamu."* | 
| **Pengingat Air** | Interval tiap 2 jam (di luar jam tidur) | Local Notification (Terjadwal) | *"Sudah minum air? Targetmu hari ini kurang 750 ml lagi."* | 
| **Timbang Mingguan** | Mingguan (mis. Senin 07:00) | Local Notification (Mingguan) | *"Saatnya cek progres berat badan minggu ini!"* | 
| **Pengingat Olahraga** | Hari latihan sesuai `activity_level` | Local Notification (Mingguan) | *"Waktunya bergerak 30 menit. Target mingguanmu masih 2 sesi lagi!"* | 
| **Peringatan Kuota** | Saat simpan makanan & sisa karbo/kalori $< 20\%$ | Instant Local Notification / In-App Banner | *"Sisa karbohidratmu tinggal 22g hari ini. Makan malam nanti fokus ke protein & sayur ya!"* | 
| **Re-engagement & Digest** | Tidak membuka app $> 24$ jam / ringkasan mingguan | Local Notification + Firebase FCM (Hybrid) | *"Ringkasan progres minggu ini: streak 6 harimu terjaga. Cek tren beratmu!"* | 

* Pengguna dapat mengatur *toggle* aktif/nonaktif per kategori dan menentukan **Quiet Hours** (misal 22:00 – 06:00).

### FR-07: Dashboard Harian

* Ringkasan *Calorie Ring* (Kalori Masuk vs Sisa Kalori).

* *Progress Bar* untuk Karbohidrat, Protein, dan Lemak.

* Kartu **Daily AI Insight** (status gizi hari ini secara singkat).

* Widget *Quick-Add* Air Minum, kartu ringkas **Olahraga Hari Ini**, & *Streak Counter*.

### FR-08: Rekomendasi Olahraga & Pelacak Sesi Mingguan

* **Rekomendasi Terkurasi per Level Aktivitas:** Berdasarkan `activity_level` dari onboarding (`SEDENTARY` 2–3 sesi ringan/minggu, `LIGHT` 2–3 sesi, `MODERATE` 3–5 sesi, `ACTIVE` 5–6 sesi), sistem menampilkan katalog latihan lokal terkurasi (*Kardio, Kekuatan, Mobilitas*) lengkap dengan durasi dan estimasi pembakaran kalori berbasis nilai **MET** ($\text{kkal} \approx \text{MET} \times \text{berat}_{\text{kg}} \times \text{jam}$).

* **Checklist & Progres Mingguan:** Pengguna dapat menandai sesi sebagai selesai (`workout_logs`) dan memantau progres target sesi mingguan pada *Weekly Activity Hero Card*.

* **Aturan Anti-Double-Counting TDEE:** Kalori yang terbakar dari olahraga ditampilkan sebagai estimasi aktivitas mingguan dan **tidak otomatis ditambahkan** ke kuota makan harian, karena faktor aktivitas sudah diperhitungkan di dalam TDEE saat kalibrasi target.

## 3. Alur Pengguna (User Flows)

### 3.1 Alur Onboarding

`Splash Screen` $\rightarrow$ `Login (Google Sign-In Only)` $\rightarrow$ `Form Profil Fisik` $\rightarrow$ `Kalkulasi Otomatis (BMR/TDEE/Makro)` $\rightarrow$ `Layar Konfirmasi Target` $\rightarrow$ `Request Izin Notifikasi (Android 13+ / iOS) & Atur Jam Makan` $\rightarrow$ `Penjadwalan Local Notifications` $\rightarrow$ `Dashboard`

### 3.2 Alur Pencatatan Makanan AI (Core Loop)

`Dashboard` $\rightarrow$ `Tap "+ Catat Makan"` $\rightarrow$ `Pilih Waktu Makan & Ketik Menu` $\rightarrow$ `POST /api/v1/food/analyze` $\rightarrow$ `Tampil Preview Rincian Gizi + Saran Penyesuaian AI` $\rightarrow$ `(Opsional) Edit Porsi/Cara Masak` $\rightarrow$ `Tap "Simpan"` $\rightarrow$ `POST /api/v1/food/logs (PostgreSQL) & Reset Re-Engagement` $\rightarrow$ `Update State Dashboard`

### 3.3 Alur Auto-Recalibration Berat Badan

`Tap Notif Timbang / Tab Progres` $\rightarrow$ `Input Berat Terbaru` $\rightarrow$ `Insert ke weight_logs` $\rightarrow$ `Cek Delta >= 2 kg?` $\rightarrow$ *(Jika Ya)* `Dialog Update Target Kalori` $\rightarrow$ `User Konfirmasi` $\rightarrow$ `Update daily_targets & user_profiles`

## 4. Arsitektur Tech Stack (Flutter + Rust Ecosystem)

| Layer | Teknologi / Package | Alasan Pemilihan | 
| ----- | ----- | ----- | 
| **Mobile Framework** | **Flutter (Dart 3.x)** | Satu *codebase* untuk Android & iOS dengan performa 60fps dan akses penuh ke API notifikasi native. | 
| **State Management** | **Riverpod (`flutter_riverpod`)** | *Compile-safe*, mudah diuji, dan sangat rapi untuk mengelola *async state* dari REST API Rust & AI. | 
| **Routing / Navigasi** | **GoRouter (`go_router`)** | Mendukung *deep linking* (penting saat user klik notifikasi langsung diarahkan ke halaman catat makan) serta proteksi rute otomatis (*auth guard*). | 
| **Visualisasi Grafik** | **FL Chart (`fl_chart`)** | Grafik tren berat badan dan *progress ring* kalori yang sangat fleksibel dan mulus. | 
| **Auth Klien** | **`google_sign_in`** | Google Sign-In Only yang mengirimkan `idToken` ke backend Rust (`POST /api/v1/auth/google`). | 
| **Backend & Database** | **Rust (`Axum 0.8` + `SQLx 0.8` + PostgreSQL 16)** | Menyediakan REST API `/api/v1/*`, verifikasi Google JWKS, penerbitan HS256 JWT, dan migrasi SQLx terstruktur di `backend/`. | 
| **AI & Push Server** | **Rust Services (`GEMINI_API_KEY` + FCM HTTP v1)** | Menyimpan rahasia server secara aman di environment backend agar tidak bisa dibongkar dari file APK/IPA Flutter. | 
| **AI Engine** | **Google Gemini API** | Mendukung *Structured Outputs* (JSON Schema), respons cepat, dan ramah *free-tier*. | 
| **Notifikasi Lokal** | **`flutter_local_notifications` + `timezone`** | Menjadwalkan pengingat makan, minum, olahraga, dan timbang secara akurat di perangkat lokal tanpa butuh internet. | 
| **Push Notification** | **`firebase_core` + `firebase_messaging` (FCM)** | Mengirim push notification dari server (ringkasan mingguan, re-engagement lintas perangkat) dengan deep linking ke `GoRouter`. | 
| **Penyimpanan Lokal** | **`shared_preferences`** | Menyimpan token sesi JWT, preferensi *Quiet Hours*, dan *snooze* kalibrasi lokal agar cepat diakses. | 

## 5. Rancangan Database PostgreSQL (`backend/migrations/`)

Skema ini siap dijalankan langsung di **Supabase SQL Editor** dan sudah dilengkapi proteksi **Row Level Security (RLS)** agar tiap pengguna hanya bisa mengakses datanya sendiri.

```
-- 1. Tabel Profil Pengguna (terhubung ke auth.users Supabase)
CREATE TABLE public.user_profiles (
    id UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
    full_name TEXT,
    gender TEXT CHECK (gender IN ('MALE', 'FEMALE')) NOT NULL,
    birth_date DATE NOT NULL,
    height_cm NUMERIC(5,2) NOT NULL,
    current_weight_kg NUMERIC(5,2) NOT NULL,
    target_weight_kg NUMERIC(5,2) NOT NULL,
    last_calibrated_kg NUMERIC(5,2) NOT NULL,
    activity_level TEXT CHECK (activity_level IN ('SEDENTARY', 'LIGHT', 'MODERATE', 'ACTIVE')) NOT NULL,
    timezone TEXT DEFAULT 'Asia/Jakarta',
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- 2. Tabel Target Harian (BMR, TDEE, Kalori & Makro)
CREATE TABLE public.daily_targets (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
    bmr INTEGER NOT NULL,
    tdee INTEGER NOT NULL,
    target_calories INTEGER NOT NULL,
    target_carbs_g INTEGER NOT NULL,
    target_protein_g INTEGER NOT NULL,
    target_fat_g INTEGER NOT NULL,
    target_water_ml INTEGER NOT NULL,
    is_active BOOLEAN DEFAULT TRUE,
    created_at TIMESTAMPTZ DEFAULT NOW()
);

-- 3. Tabel Log Makanan Harian
CREATE TABLE public.food_logs (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
    meal_type TEXT CHECK (meal_type IN ('BREAKFAST', 'LUNCH', 'DINNER', 'SNACK')) NOT NULL,
    raw_input_text TEXT NOT NULL,
    total_calories INTEGER NOT NULL,
    total_carbs_g NUMERIC(6,2) NOT NULL,
    total_protein_g NUMERIC(6,2) NOT NULL,
    total_fat_g NUMERIC(6,2) NOT NULL,
    ai_advice TEXT,
    items_json JSONB NOT NULL, -- Menyimpan rincian array item makanan dari AI
    logged_at TIMESTAMPTZ DEFAULT NOW()
);

-- 4. Tabel Smart Cache Gizi (Untuk hemat kuota API AI)
CREATE TABLE public.food_cache (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    normalized_key TEXT UNIQUE NOT NULL, -- mis. "nasi_merah_100g"
    food_data JSONB NOT NULL,            -- { name, portionDesc, calories, carbsG, proteinG, fatG }
    hit_count INTEGER DEFAULT 1,
    updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- 5. Tabel Log Minum Air
CREATE TABLE public.water_logs (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
    amount_ml INTEGER NOT NULL,
    logged_at TIMESTAMPTZ DEFAULT NOW()
);

-- 6. Tabel Log Berat Badan
CREATE TABLE public.weight_logs (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
    weight_kg NUMERIC(5,2) NOT NULL,
    note TEXT,
    logged_at TIMESTAMPTZ DEFAULT NOW()
);

-- 7. Tabel Preferensi Notifikasi
CREATE TABLE public.notification_preferences (
    user_id UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
    meal_reminder_on BOOLEAN DEFAULT TRUE,
    breakfast_time TIME DEFAULT '07:30',
    lunch_time TIME DEFAULT '12:00',
    dinner_time TIME DEFAULT '18:30',
    water_reminder_on BOOLEAN DEFAULT TRUE,
    water_interval_hours INTEGER DEFAULT 2,
    weigh_in_reminder_on BOOLEAN DEFAULT TRUE,
    weigh_in_day_of_week INTEGER DEFAULT 1, -- 1 = Senin
    quota_alert_on BOOLEAN DEFAULT TRUE,
    quiet_hours_start TIME DEFAULT '22:00',
    quiet_hours_end TIME DEFAULT '06:00',
    updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- 8. Tabel Log Olahraga Mingguan
CREATE TABLE public.workout_logs (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
    workout_key TEXT NOT NULL,
    workout_title TEXT NOT NULL,
    category TEXT CHECK (category IN ('CARDIO', 'STRENGTH', 'MOBILITY')) NOT NULL,
    duration_minutes INTEGER NOT NULL,
    estimated_calories_burned INTEGER NOT NULL,
    completed_at TIMESTAMPTZ DEFAULT NOW()
);

-- 9. Tabel Token Perangkat Firebase FCM (untuk Push Server)
CREATE TABLE public.user_device_tokens (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
    fcm_token TEXT NOT NULL,
    platform TEXT CHECK (platform IN ('ANDROID', 'IOS')) NOT NULL,
    updated_at TIMESTAMPTZ DEFAULT NOW(),
    UNIQUE (user_id, fcm_token)
);

-- Index untuk mempercepat query harian & grafik
CREATE INDEX idx_food_logs_user_date ON public.food_logs(user_id, logged_at DESC);
CREATE INDEX idx_water_logs_user_date ON public.water_logs(user_id, logged_at DESC);
CREATE INDEX idx_weight_logs_user_date ON public.weight_logs(user_id, logged_at DESC);
CREATE INDEX idx_workout_logs_user_date ON public.workout_logs(user_id, completed_at DESC);
CREATE INDEX idx_device_tokens_user ON public.user_device_tokens(user_id);

-- Aktifkan Row Level Security (RLS)
ALTER TABLE public.user_profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.daily_targets ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.food_logs ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.water_logs ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.weight_logs ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.notification_preferences ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.workout_logs ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.user_device_tokens ENABLE ROW LEVEL SECURITY;

-- Contoh Policy RLS (Terapkan pola yang sama untuk tabel user lainnya)
CREATE POLICY "Users manage own food logs" ON public.food_logs
    FOR ALL USING (auth.uid() = user_id) WITH CHECK (auth.uid() = user_id);

```

## 6. Arsitektur AI Nutritionist (Supabase Edge Function)

### 6.1 Alur Keamanan

Aplikasi Flutter **tidak boleh** memanggil Gemini API secara langsung agar *API Key* tidak bocor.
Alur yang benar:
`Flutter App` $\xrightarrow{\text{JWT Auth Token}}$ `Supabase Edge Function (analyze-food)` $\xrightarrow{\text{GEMINI\_API\_KEY}}$ `Gemini API` $\rightarrow$ `JSON Response ke Flutter`

### 6.2 System Prompt

```
Kamu adalah ahli gizi digital (AI Nutritionist) yang ahli dalam kuliner Indonesia dan program defisit kalori untuk penurunan berat badan.
Tugasmu:
1. Memecah input teks makanan pengguna menjadi daftar item terpisah.
2. Jika pengguna tidak menyebutkan porsi, gunakan standar porsi umum Indonesia (mis. 1 centong nasi = 100g, 1 potong tempe = 30g, 1 mangkok sayur = 200g).
3. Perhitungkan metode memasak umum di Indonesia (jika tidak disebut, asumsikan cara masak paling umum dan tuliskan di field cookingMethod).
4. Hitung estimasi kalori (kkal), karbohidrat (g), protein (g), dan lemak (g) secara realistis.
5. Bandingkan total gizi menu ini dengan SISA KUOTA HARIAN pengguna, lalu berikan saran penyesuaian yang singkat, ramah, dan actionable dalam Bahasa Indonesia (maksimal 2-3 kalimat).
6. Output WAJIB mengikuti JSON Schema yang ditentukan tanpa teks tambahan di luar JSON.

```

### 6.3 Kontrak JSON Response (Structured Output)

```
{
  "items": [
    {
      "name": "Nasi Merah",
      "portionDesc": "1 centong (~100g)",
      "cookingMethod": "Kukus",
      "calories": 110,
      "carbsG": 23.0,
      "proteinG": 2.5,
      "fatG": 0.9
    }
  ],
  "summary": {
    "totalCalories": 340,
    "totalCarbsG": 40.0,
    "totalProteinG": 16.5,
    "totalFatG": 12.4
  },
  "adjustmentAdvice": "Porsi ini aman untuk defisit kalori. Sisa karbomu masih cukup, tapi makan malam nanti sebaiknya fokus ke protein dan kurangi nasi setengah porsi.",
  "quotaWarning": false
}

```

## 7. Arsitektur Sistem Notifikasi Hybrid (Local + Firebase FCM)

Aplikasi menggunakan pendekatan **Hybrid**: **Local Notification** menjamin pengingat harian tetap berbunyi saat offline, sementara **Firebase Cloud Messaging (FCM)** melayani push dari server (ringkasan mingguan dan re-engagement lintas perangkat):

1. **Inisialisasi & Izin (`NotificationService` & `FcmService`):**

   * Menggunakan `flutter_local_notifications` + `timezone` (`tz.initializeTimeZones()`) untuk jadwal lokal, dan `firebase_core` + `firebase_messaging` untuk push FCM.

   * Meminta izin eksplisit `POST_NOTIFICATIONS` dan `SCHEDULE_EXACT_ALARM` pada Android 13+, serta `requestPermissions` pada iOS. Token FCM disinkronkan ke tabel `public.user_device_tokens` saat login/token refresh.

2. **Manajemen ID Notifikasi (Terstruktur):**

   * `ID 101, 102, 103`: Jadwal Sarapan, Makan Siang, Makan Malam (berulang harian via `matchDateTimeComponents: DateTimeComponents.time`).

   * `ID 201–208`: Slot pengingat minum air setiap 2 jam yang di-*generate* otomatis di luar rentang *Quiet Hours* (misal 08:00, 10:00, 12:00, 14:00, 16:00, 18:00, 20:00).

   * `ID 301`: Pengingat timbang berat badan mingguan (`DateTimeComponents.dayOfWeekAndTime`).

   * `ID 302`: Pengingat olahraga sesuai hari latihan yang disarankan untuk `activity_level`.

   * `ID 401`: Pengingat *Re-engagement* lokal yang dijadwalkan untuk `+24 jam` ke depan dan **selalu di-reset** setiap kali pengguna membuka aplikasi atau mencatat makanan.

   * `ID 501`: Notifikasi instan saat `quotaWarning == true` setelah menyimpan makanan.

   * **Push Server (FCM):** Pesan saat *foreground* ditampilkan lewat `NotificationService.show()`, sedangkan tap di *background/terminated* ditangani via `FirebaseMessaging.onMessageOpenedApp` dan `getInitialMessage()`. Kredensial pengiriman FCM hanya disimpan sebagai secret di Supabase Edge Functions.

3. **Deep Linking saat Notifikasi Diklik:**

   * Baik notifikasi lokal maupun payload `data` FCM membawa rute target (mis. `{"route": "/log-food", "meal": "LUNCH"}`).

   * Saat pengguna mengetuk notifikasi, `GoRouter` langsung membuka halaman tujuan (`/log-food`, `/water`, `/workouts`, `/progress`, atau `/home`).

## 8. Struktur Folder Proyek Flutter (Feature-First)

```
lib/
├── main.dart
├── app.dart                        # MaterialApp.router & Theme setup
├── core/
│   ├── constants/                  # Warna, ukuran, konstanta nutrisi
│   ├── router/
│   │   └── app_router.dart         # Konfigurasi GoRouter & Deep Linking
│   ├── services/
│   │   ├── api_client.dart           # HTTP Client JWT ke Rust Backend
│   │   ├── auth_storage_service.dart # Sesi lokal, Quiet Hours & Snooze
│   │   ├── notification_service.dart # Wrapper flutter_local_notifications
│   │   └── fcm_service.dart          # Firebase Cloud Messaging & sync token
│   └── utils/
│       └── nutrition_calculator.dart # Rumus BMR, TDEE, Makro, Air
├── features/
│   ├── auth/                       # Google-Only Login & AuthController
│   ├── onboarding/                 # Form Profil Fisik & Ringkasan Target
│   ├── dashboard/                  # CalorieRing, MacroBars, WaterWidget, DailyInsight
│   ├── food_logging/
│   │   ├── data/                   # Repository ke /api/v1/food/* & Gemini AI
│   │   ├── domain/                 # Model FoodItemDraft, AiFoodAnalysisResult
│   │   └── presentation/           # Layar Input AI/Manual, Preview & Koreksi Cepat
│   ├── water_tracker/              # Quick-add & Riwayat Air
│   ├── weight_progress/            # Grafik FL Chart & Auto-Recalibration Dialog
│   ├── workouts/                   # Katalog Rekomendasi Olahraga & Log Sesi Mingguan
│   └── settings/                   # Pengaturan Profil & Preferensi Notifikasi
└── shared/
    └── widgets/                    # Custom Button, BottomNavBar, LoadingShimmer

```

## 9. Keamanan, Performa & Disclaimer Medis

* **Keamanan API Key:** `GEMINI_API_KEY` hanya disimpan sebagai *Environment Secret* di Supabase Edge Functions (`supabase secrets set GEMINI_API_KEY=...`).

* **Row Level Security (RLS):** Wajib aktif di seluruh tabel PostgreSQL agar pengguna tidak dapat membaca/mengubah data pengguna lain walau mengetahui `anon_key` Supabase.

* **Rate Limiting AI:** Edge Function mengecek jumlah log AI pengguna hari ini (misal batas 20 kali/hari di *free-tier*) sebelum memanggil Gemini API.

* **Disclaimer Medis:** Tampilkan keterangan permanen di halaman *Onboarding* dan *Preview AI*: *"Estimasi kalori dan saran penyesuaian dihasilkan oleh AI untuk tujuan edukasi dan pelacakan harian, bukan pengganti nasihat medis atau ahli gizi klinis."*

## 10. Roadmap Implementasi (4 Minggu)

* **Minggu 1 — Fondasi, Auth & Onboarding:** Setup proyek Flutter + Supabase, jalankan SQL Schema & RLS, buat fitur Login/Register, halaman Onboarding, dan kelas `NutritionCalculator`.

* **Minggu 2 — AI Nutritionist Core:** Buat Supabase Edge Function `analyze-food` dengan Gemini Structured Output, bangun UI *Smart Food Logging* beserta koreksi porsi cepat, dan selesaikan Dashboard Harian.

* **Minggu 3 — Tracker & Local Notifications:** Implementasi Water Tracker, Weight Tracker + grafik `fl_chart` + modal *Auto-Recalibration*, fitur Rekomendasi Olahraga (`workouts/`), serta setup `NotificationService` (jadwal makan, minum, *Quiet Hours*, dan *deep linking*).

* **Minggu 4 — Pengujian & Rilis MVP:** Uji coba akurasi notifikasi di perangkat fisik Android & iOS (termasuk mode *offline* dan *background*), optimasi performa, dan build rilis (APK / TestFlight).