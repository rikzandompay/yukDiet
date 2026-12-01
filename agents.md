# AGENTS.md — Panduan untuk AI Coding Agent

Dokumen ini adalah instruksi kerja untuk AI agent (Claude Code, Cursor, Copilot, Codex, dll.) yang mengerjakan proyek **Aplikasi Diet AI Nutritionist & Smart Reminder**. Baca seluruh dokumen ini sebelum menulis kode.

## 0. Sumber Kebenaran (Urutan Prioritas)

1. **Instruksi eksplisit dari pengguna** pada sesi saat ini.
2. **`prd_technical_blueprint_*.md`** — kebutuhan fungsional, skema database, kontrak AI, rancangan notifikasi.
3. **`design.md`** — token desain, spesifikasi layar, komponen, microcopy.
4. **`AGENTS.md`** (dokumen ini) — aturan kerja dan konvensi kode.

Jika dua dokumen bertentangan, ikuti urutan di atas, lalu **sebutkan konflik itu secara eksplisit** di ringkasan pekerjaanmu. Jangan memilih diam-diam.

---

## 1. Ringkasan Proyek

Aplikasi mobile (Android & iOS) untuk menurunkan berat badan. Dua pembeda utama:

1. **AI Nutritionist:** pengguna mengetik menu makan secara bebas (mis. *"nasi merah 1 centong, tempe goreng 2 potong"*); AI memecah item, mengestimasi kalori & makro standar porsi Indonesia, lalu memberi saran penyesuaian berdasarkan sisa kuota harian.
2. **Offline-first Smart Notification:** pengingat lokal (makan, air, timbang, re-engagement) yang tetap berbunyi tanpa internet, dengan Quiet Hours.

**Bahasa UI: Bahasa Indonesia.** Locale angka `id_ID` (titik ribuan, koma desimal). Zona waktu default `Asia/Jakarta`.

### Ruang Lingkup MVP

| Dikerjakan | **Jangan** dikerjakan (Fase 2) |
|------------|-------------------------------|
| Auth, Onboarding & kalkulator metabolisme | Barcode scanner |
| Smart Food Logging (AI + cache + manual) | Image-to-calorie (foto makanan) |
| Water Tracker | Intermittent Fasting timer |
| Weight Tracker + Auto-Recalibration | Health Connect / HealthKit |
| Dashboard harian | Fitur komunitas |
| Rekomendasi olahraga & log sesi mingguan (FR-08) | Mode gelap (token disiapkan, UI belum) |
| Notifikasi lokal & event-based | |

Jika diminta sesuatu di kolom kanan, **tanyakan dulu** apakah itu memang disengaja memperluas scope.

---

## 2. Tech Stack

| Layer | Teknologi |
|-------|-----------|
| Framework | Flutter (Dart 3.x) |
| State management | Riverpod (`flutter_riverpod`) |
| Routing | GoRouter (`go_router`) — wajib mendukung deep link |
| Grafik | `fl_chart` |
| Backend & DB | Rust (Axum 0.8 + SQLx 0.8 + PostgreSQL 16) + Google Sign-In Only (JWKS + HS256 JWT) |
| AI middleware | Rust Backend (`/api/v1/food/analyze`) -> Gemini API |
| AI engine | Google Gemini API (Structured Output / JSON Schema) |
| Notifikasi lokal | `flutter_local_notifications` + `timezone` |
| Push notification | `firebase_core` + `firebase_messaging` (Hybrid FCM) |
| Penyimpanan lokal | `shared_preferences` |
| Font | `google_fonts` (Plus Jakarta Sans) |
| Format angka/tanggal | `intl` |

**Jangan menambah dependency baru** tanpa alasan jelas. Jika perlu, jelaskan kebutuhannya dan alternatif yang sudah dipertimbangkan sebelum menambahkannya ke `pubspec.yaml`.

---

## 3. Perintah Umum

Sesuaikan jika repo memakai FVM/Melos.

```bash
# Setup
flutter pub get

# Jalankan
flutter run                         # perangkat/emulator terpilih
flutter run --dart-define-from-file=env/dev.json

# Kualitas kode (WAJIB hijau sebelum menyatakan pekerjaan selesai)
dart format --set-exit-if-changed .
flutter analyze
flutter test

# Code generation (jika memakai riverpod_generator / freezed / json_serializable)
dart run build_runner build --delete-conflicting-outputs

# Rust Backend (`backend/`)
cd backend && docker compose up -d db # PostgreSQL lokal
cd backend && cargo run               # jalankan API + migrasi SQLx otomatis
cd backend && cargo test              # uji unit & router Rust
```

Konfigurasi runtime Flutter (`API_BASE_URL`, `GOOGLE_SERVER_CLIENT_ID`) dikirim lewat `--dart-define-from-file=env/dev.json`, **bukan** di-hardcode. Rahasia backend (`DATABASE_URL`, `JWT_SECRET`, `GOOGLE_CLIENT_ID`, `GEMINI_API_KEY`, `FCM_*`) disimpan di `backend/.env` (tidak di-commit).

---

## 4. Arsitektur & Struktur Folder

**Feature-first** dengan tiga lapisan di tiap fitur: `data` → `domain` → `presentation`.

```
lib/
├── main.dart
├── app.dart                         # MaterialApp.router + Theme
├── core/
│   ├── constants/                   # app_colors, app_spacing, app_text_styles, nutrition_constants
│   ├── router/app_router.dart       # GoRouter + deep link
│   ├── services/
│   │   ├── api_client.dart
│   │   ├── auth_storage_service.dart
│   │   ├── notification_service.dart
│   │   └── fcm_service.dart
│   └── utils/nutrition_calculator.dart
├── features/
│   ├── auth/
│   ├── onboarding/
│   ├── dashboard/
│   ├── food_logging/{data,domain,presentation}/
│   ├── water_tracker/
│   ├── weight_progress/
│   ├── workouts/
│   └── settings/
└── shared/widgets/                  # AppCard, CircleIconButton, IconBadge, BottomNavBar, LoadingShimmer, EmptyState

backend/                              # Axum API, domain nutrition, SQLx migrations, Gemini & FCM services
├── migrations/                      # SQL schema + RLS (berurutan, bertanggal)
└── functions/analyze-food/index.ts
test/                                # cermin struktur lib/
```

### Aturan Lapisan

- **`presentation`** (widget, controller/notifier Riverpod): tidak boleh memanggil HTTP API atau Gemini langsung. Hanya berbicara dengan repository melalui provider.
- **`domain`** (model, entity, use-case murni): **tidak boleh** meng-import `flutter/*`, `http`, atau `google_sign_in`. Harus bisa diuji tanpa Flutter binding.
- **`data`** (repository, data source): satu-satunya tempat yang memanggil REST API Rust (`ApiClient`) atau `GoogleSignIn`. Mengubah JSON ↔ model.
- Fitur **tidak boleh** meng-import `presentation` fitur lain. Komponen yang dipakai ≥ 2 fitur dipindah ke `shared/widgets`.
- Logika bisnis (kalkulasi, ambang kuota) hidup di `domain` / `core/utils`, **bukan** di widget.

---

## 5. Konvensi Kode Dart/Flutter

### Gaya
- Ikuti `flutter_lints` / `very_good_analysis`. `flutter analyze` harus **tanpa warning**.
- Nama file `snake_case.dart`, kelas `PascalCase`, variabel `camelCase`, konstanta `lowerCamelCase` di dalam kelas konstanta.
- Gunakan `const` sebisa mungkin. Pecah widget besar menjadi widget kelas (bukan fungsi `_buildX`) bila dipakai ulang atau > ±80 baris.
- Hindari `dynamic`. Semua model memiliki tipe eksplisit; gunakan `freezed`/`copyWith` atau kelas immutable.
- Jangan memakai `print`; gunakan `debugPrint` atau logger terpusat, dan **jangan pernah** me-log data kesehatan pengguna atau token.

### Riverpod
- Gunakan `AsyncNotifier`/`Notifier` untuk state fitur; `Provider` untuk dependensi (repository, service).
- State asinkron **wajib** menangani tiga kondisi: `loading`, `error`, `data` (pakai `AsyncValue.when`). Tidak boleh ada layar yang crash saat error.
- Jangan membaca `ref` di dalam `build` secara berlebihan; gunakan `select` untuk membatasi rebuild.
- Hindari state global mutable di luar provider.

### Routing
- Semua rute terdaftar di `app_router.dart`. Navigasi memakai `context.go/push` dengan rute bernama; tidak ada `Navigator.push` ad-hoc.
- Daftar rute resmi lihat `design.md` §4.2. Notifikasi membawa payload JSON: `{"route": "/log-food", "meal": "LUNCH"}`.

### Penanganan Error
- Repository melempar/mengembalikan error domain bertipe (mis. `AiRateLimitException`, `NetworkException`, `ValidationException`), bukan string mentah.
- UI menerjemahkan error menjadi pesan ramah berbahasa Indonesia sesuai `design.md` §6.3 dan §5.6.

---

## 6. UI & Desain — Aturan Wajib

Seluruh UI mengikuti **`design.md`**. Ringkasan aturan keras:

1. **Jangan hardcode** warna, ukuran font, spasi, atau radius. Gunakan `AppColors`, `AppSpacing`, `AppRadius`, dan `Theme.of(context).textTheme`.
2. Kartu: radius 24, **tanpa shadow**, latar `surface` di atas `bg`. Hero card `primarySoft` radius 28.
3. Teks/ikon di atas warna hijau (`primary`, `primarySoft`) **harus** `onPrimary` (`#111111`). **Jangan** teks putih di atas hijau (gagal kontras).
4. Angka kalori/makro memakai **tabular figures**; satuan (`kkal`, `g`, `ml`) kecil dan abu.
5. Target sentuh minimal **48×48 dp**. Semua ikon-saja memiliki `Semantics`/`tooltip`.
6. Kelebihan kuota (> 100%) dan sisa < 20% memakai `warning`/`danger` **disertai ikon + teks**, bukan hanya warna.
7. Hormati reduce-motion (`MediaQuery.disableAnimations`).
8. Setiap layar memiliki state **loading (shimmer)**, **empty**, dan **error** — bukan hanya happy path.
9. Teks UI baru ditulis dalam Bahasa Indonesia, ramah dan tidak menghakimi (lihat `design.md` §9). Satuan: `kkal`, bukan `kcal`.
10. Uji layout pada lebar 360 dp dan font scale 1.3×; tidak boleh ada overflow.

---

## 7. Aturan Kalkulasi Nutrisi (`nutrition_calculator.dart`)

Kelas ini adalah **fungsi murni** (tanpa I/O) dan wajib punya unit test lengkap.

### Rumus (Mifflin-St Jeor)

```
BMR pria   = 10·berat_kg + 6.25·tinggi_cm − 5·usia + 5
BMR wanita = 10·berat_kg + 6.25·tinggi_cm − 5·usia − 161
TDEE       = BMR × faktor_aktivitas
Target     = max(TDEE − 500, batas_minimum)         // 1200 wanita, 1500 pria
Karbo (g)  = 0.40 × Target / 4
Protein (g)= 0.30 × Target / 4
Lemak (g)  = 0.30 × Target / 9
Air (ml)   = berat_kg × 35
```

| Aktivitas (`activity_level`) | Faktor |
|------------------------------|--------|
| `SEDENTARY` | 1.2 |
| `LIGHT` | 1.375 |
| `MODERATE` | 1.55 |
| `ACTIVE` | 1.725 |

### Aturan Implementasi
- **Usia** dihitung dari `birth_date` terhadap tanggal hari ini (bukan input angka manual).
- Hitung dengan `double`; **pembulatan hanya di akhir** (half-up ke `int`). Makro dihitung dari **target kalori yang sudah dibulatkan**.
- Batas minimum aman adalah **guardrail kesehatan**: jangan dibuat bisa dimatikan atau diubah dari UI.
- Satu-satunya tempat angka 1200/1500/500/35 dan persentase makro didefinisikan adalah `core/constants/nutrition_constants.dart`.

### Test Vector (wajib lulus)

| Kasus | Input | BMR | TDEE | Target | Karbo / Protein / Lemak (g) | Air (ml) |
|-------|-------|-----|------|--------|-----------------------------|----------|
| Pria, aktivitas sedang | 30 th, 175 cm, 80 kg, `MODERATE` | 1749 | 2711 | 2211 | 221 / 166 / 74 | 2800 |
| Wanita, aktivitas ringan | 25 th, 160 cm, 60 kg, `LIGHT` | 1314 | 1807 | 1307 | 131 / 98 / 44 | 2100 |
| Wanita, kena batas minimum | 40 th, 150 cm, 50 kg, `SEDENTARY` | 1077 | 1292 | **1200** | 120 / 90 / 40 | 1750 |

Tambahkan juga test untuk: pria dengan TDEE − 500 < 1500 (harus naik ke 1500), usia pada batas ulang tahun, dan pembulatan `.5`.

### Auto-Recalibration
- Pemicu: `|current_weight_kg − last_calibrated_kg| ≥ 2.0`.
- Saat pengguna **mengonfirmasi**: hitung ulang dengan berat terbaru → set target lama `is_active = false`, insert baris `daily_targets` baru `is_active = true`, update `user_profiles.current_weight_kg` dan `last_calibrated_kg`. Lakukan dalam satu transaksi/RPC bila memungkinkan.
- Jika pengguna memilih **Nanti**: jangan ubah `last_calibrated_kg`. Jangan menampilkan ulang dialog sampai delta bertambah atau 7 hari berlalu.

### Estimasi Olahraga & Anti-Double-Counting TDEE (FR-08)
- Katalog latihan awal memakai daftar lokal terkurasi sesuai `activity_level` (tanpa memanggil Gemini API); estimasi pembakaran kalori memakai rumus MET (`MET × current_weight_kg × (duration_minutes / 60)`, dibulatkan half-up ke `int`).
- **Guardrail:** kalori olahraga dari `workout_logs` **tidak** ditambahkan ke `daily_targets.target_calories` karena faktor aktivitas sudah termasuk dalam perhitungan TDEE.

---

## 8. Rust Backend & PostgreSQL (`backend/`)

- Skema database dikelola lewat **SQLx migrations** di `backend/migrations/`, **jangan** mengedit migrasi lama yang sudah diterapkan.
- Tabel: `users`, `user_profiles`, `daily_targets`, `food_logs`, `food_cache`, `water_logs`, `weight_logs`, `workout_logs`, `notification_preferences`, `user_device_tokens`, `ai_usage_logs`.
- Seluruh endpoint terautentikasi wajib mengambil `AuthUser.user_id` dari token JWT HS256 yang diverifikasi middleware, bukan dari body request.
- `food_cache` bersifat **dibagi lintas pengguna**: akses hanya melalui backend Rust di `/api/v1/food/analyze`.
- Hanya satu baris `daily_targets` dengan `is_active = true` per pengguna (`idx_daily_targets_one_active_per_user`).
- `food_logs.items_json` (JSONB) menyimpan array item hasil AI **sesudah koreksi pengguna** (multiplier & metode masak yang sudah diterapkan).
- Query harian memakai indeks `(user_id, logged_at DESC)`. Rentang "hari ini" dihitung memakai `user_profiles.timezone`, bukan UTC.
- **Jangan** menaruh secret (`JWT_SECRET`, `GEMINI_API_KEY`, `FCM_SERVICE_ACCOUNT_JSON`) di aplikasi Flutter.

---

## 9. AI Nutritionist & Google-Only Auth (`backend/`)

### Aturan Keamanan (tidak bisa ditawar)
- Autentikasi aplikasi menggunakan **Google Sign-In Only** (`google_sign_in` -> `POST /api/v1/auth/google` -> Google JWKS verification -> HS256 JWT `yukDiet`).
- Flutter **tidak boleh** memanggil Gemini secara langsung. Alur: `Flutter -> (Bearer JWT) -> Rust POST /api/v1/food/analyze -> (GEMINI_API_KEY) -> Gemini -> JSON -> Flutter`.
- `GEMINI_API_KEY` hanya ada di `backend/.env` (environment server). **Jangan** ditulis di kode, log, atau pesan error.
- Backend **memverifikasi JWT** (`AuthUser`) dan mengambil `user_id` dari klaim `sub`, bukan dari body request.

### Perilaku Edge Function
1. Validasi input (teks tidak kosong, panjang maksimum, `meal_type` valid).
2. **Rate limit:** hitung jumlah analisis AI pengguna hari ini; jika ≥ 20 → kembalikan error terstruktur (`RATE_LIMIT`) **tanpa** memanggil Gemini.
3. Cek `food_cache` untuk item tunggal (kunci ternormalisasi mis. `nasi_merah_100g`); naikkan `hit_count` bila kena.
4. Panggil Gemini dengan **Structured Output** memakai JSON Schema; sanitasi input pengguna agar tidak dapat menimpa system prompt (prompt injection).
5. Validasi respons terhadap schema; bila tidak valid, coba ulang maksimal 1× lalu kembalikan error `AI_INVALID_RESPONSE`.
6. Sertakan konteks sisa kuota harian (kalori & makro) dalam prompt agar `adjustmentAdvice` relevan.

### Kontrak Respons (jangan diubah tanpa persetujuan)

```json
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
  "adjustmentAdvice": "…maks. 2–3 kalimat, Bahasa Indonesia…",
  "quotaWarning": false
}
```

- Model Dart `FoodAnalysisResult` memetakan kontrak ini 1:1. Perubahan kontrak harus diubah **serentak** di Edge Function, model Dart, dan test.
- `quotaWarning` bernilai `true` bila setelah makanan ini sisa kalori **atau** karbohidrat < 20% dari target harian.
- System prompt acuan ada di PRD §6.2. Jangan melonggarkan aturan "output wajib JSON tanpa teks tambahan".

### Perilaku Klien Setelah Respons
- Preview menampilkan hasil dan **mengizinkan koreksi** (pengali porsi 0,5×/1×/1,5×/2× dan ganti metode masak). Seluruh perhitungan ulang dilakukan **di klien**, tanpa memanggil AI lagi.
- Simpan hanya setelah pengguna menekan **Simpan**. Setelah simpan: insert `food_logs`, evaluasi `quotaWarning`, jadwalkan ulang notifikasi re-engagement (ID 401), dan perbarui state Dashboard.
- Disclaimer medis **selalu terlihat** pada Onboarding dan layar Preview AI (teks pada PRD §9).

---

## 10. Notifikasi Hybrid (Lokal + Firebase FCM)

Semua penjadwalan lokal melalui `NotificationService` dan push server melalui `FcmService` — tidak ada pemanggilan `flutter_local_notifications` atau `FirebaseMessaging` langsung dari widget.

### Inisialisasi
- Panggil `tz.initializeTimeZones()` dan set lokasi lokal dari `user_profiles.timezone`.
- Android 13+: minta `POST_NOTIFICATIONS` dan `SCHEDULE_EXACT_ALARM`. iOS: `requestPermissions`. Minta izin **setelah** penjelasan nilai (lihat `design.md` §5.4), bukan saat aplikasi pertama dibuka.
- Sinkronkan token FCM ke `public.user_device_tokens` saat login dan `onTokenRefresh` (hapus/nonaktifkan saat logout). Tangani kasus izin ditolak tanpa crash; tampilkan banner di Pengaturan.

### Peta ID (jangan menimpa, jangan memakai ulang untuk tujuan lain)

| ID | Kategori | Jadwal |
|----|----------|--------|
| 101, 102, 103 | Sarapan, Makan Siang, Makan Malam | Harian (`matchDateTimeComponents: DateTimeComponents.time`) |
| 201–208 | Pengingat air | Slot interval (default 2 jam), **hanya di luar Quiet Hours** |
| 301 | Timbang mingguan | `DateTimeComponents.dayOfWeekAndTime` |
| 302 | Pengingat olahraga | Hari latihan sesuai `activity_level` |
| 401 | Re-engagement | +24 jam, **di-reset** setiap app dibuka dan setiap makanan tersimpan |
| 501 | Peringatan kuota | Instan, saat `quotaWarning == true` setelah simpan |
| FCM | Push server / Digest mingguan | Dikirim dari Supabase Edge Function (foreground ditampilkan via `NotificationService`) |

### Aturan
- **Quiet Hours** (default 22:00–06:00): tidak ada notifikasi terjadwal (lokal maupun push server FCM) yang jatuh di rentang ini. Perhitungan harus menangani rentang yang **melewati tengah malam**.
- Setiap perubahan `notification_preferences` → batalkan lalu jadwalkan ulang kategori terkait (idempoten; tidak boleh menggandakan notifikasi).
- Pesan air dinamis ("kurang 750 ml lagi") dihitung saat penjadwalan/refresh; jangan menampilkan angka usang tanpa mekanisme penyegaran.
- Payload lokal dan `data` FCM memakai format seragam (`{"route": "...", "meal": "..."}`); handler tap meneruskan ke `GoRouter` agar deep link berfungsi baik saat app **foreground, background, maupun terminated**.
- Kredensial service account Firebase untuk pengiriman FCM **hanya** disimpan sebagai secret di Supabase Edge Functions — jangan taruh server key/service account di aplikasi Flutter.
- Gunakan channel Android terpisah per kategori (lihat `design.md` §7.1).
- Pengujian akurasi dilakukan di **perangkat fisik** Android & iOS, termasuk mode offline dan background; emulator saja tidak cukup.

---

## 11. Keamanan & Privasi

Data berat badan, makanan, dan kesehatan adalah **data pribadi sensitif**.

- Jangan commit secret: `.env`, `service_role` key, `GEMINI_API_KEY`, keystore, `google-services.json` produksi. Pastikan `.gitignore` mencakupnya.
- Jangan me-log isi catatan makan, berat badan, atau token auth.
- Semua query klien diasumsikan berjalan di bawah RLS; jangan menulis kode yang mengandalkan filter sisi klien sebagai satu-satunya pengaman.
- Validasi input di klien **dan** di server (Edge Function / constraint database).
- Saran AI selalu berstatus **estimasi edukatif**. Jangan menulis teks yang terdengar seperti diagnosis atau nasihat medis. Jangan menambahkan fitur yang mendorong defisit ekstrem (batas minimum kalori adalah guardrail).

---

## 12. Pengujian

| Jenis | Cakupan minimum |
|-------|-----------------|
| **Unit** | `NutritionCalculator` (termasuk test vector §7), logika kuota & `quotaWarning`, perhitungan ulang porsi/metode masak, penjadwal notifikasi (termasuk Quiet Hours lintas tengah malam), logika rekalibrasi |
| **Widget** | `CalorieRing`, `MacroBar`, `FoodItemTile`/`PortionStepper`, preview AI (loading/error/data), `RecalibrationSheet`, `ToggleTile` |
| **Integrasi** | Core loop: ketik menu → analisis (AI di-mock) → koreksi → simpan → Dashboard ter-update; alur onboarding; deep link notifikasi → `/log-food?meal=LUNCH` |
| **Edge Function** | Validasi input, rate limit 20/hari, cache hit, respons Gemini tidak valid, JWT tidak valid |
| **Manual (perangkat fisik)** | Notifikasi saat offline/background/terminated, izin Android 13+/iOS, TalkBack/VoiceOver, font scale 1.3× |

- Mock Gemini dan Supabase di test; **jangan** memanggil layanan nyata dari test otomatis.
- Bug fix harus disertai test yang gagal sebelum perbaikan dan lulus sesudahnya.

---

## 13. Alur Kerja Agent

1. **Pahami tugas.** Baca bagian PRD/`design.md` yang relevan. Identifikasi FR yang disentuh.
2. **Rencanakan singkat** untuk perubahan yang melibatkan > 2 file atau lapisan (domain/data/presentation): tulis rencana beberapa baris sebelum mengedit.
3. **Kerjakan perubahan kecil dan terfokus.** Satu tugas = satu perubahan logis. Jangan menyelipkan refactor yang tidak diminta.
4. **Tulis/ubah test** bersamaan dengan kode.
5. **Verifikasi:** `dart format`, `flutter analyze`, `flutter test` — semuanya harus lulus. Sebutkan jika ada yang tidak bisa dijalankan dan alasannya.
6. **Laporkan:** apa yang diubah, file yang disentuh, keputusan/asumsi, konflik dokumen, dan hal yang perlu dicek manual (mis. uji di perangkat fisik).

### Definition of Done
- [ ] Sesuai FR terkait dan `design.md` (token, state loading/empty/error).
- [ ] `flutter analyze` bersih, `dart format` rapi, test relevan ada dan lulus.
- [ ] Tidak ada secret/log data sensitif; RLS tercakup untuk perubahan skema.
- [ ] Teks UI Bahasa Indonesia dengan format angka `id_ID`.
- [ ] Aksesibilitas dasar (Semantics, target sentuh, font scale) terpenuhi.
- [ ] Tidak keluar dari scope MVP.

### Git & Commit
- Cabang: `feat/<fitur>`, `fix/<bug>`, `chore/<tugas>`.
- Commit mengikuti Conventional Commits, mis. `feat(food_logging): tambah koreksi porsi pada preview AI`.
- Satu PR = satu tujuan. Sertakan ringkasan, FR terkait, tangkapan layar untuk perubahan UI, dan cara menguji.

---

## 14. Batasan: Kerjakan vs Tanya Dulu vs Jangan

### ✅ Boleh langsung
- Menambah/mengubah widget, provider, repository, dan test dalam scope MVP.
- Memperbaiki bug, lint, dan format.
- Menambah migrasi baru yang sesuai skema PRD (dengan RLS).
- Memperbarui `design.md`/dokumen bila perubahan memang diminta.

### ⚠️ Tanyakan dulu
- Menambah dependency baru atau mengganti paket inti.
- Mengubah kontrak JSON AI, skema tabel yang sudah ada, peta ID notifikasi, atau rute.
- Mengubah rumus, faktor aktivitas, batas minimum kalori, atau ambang kuota (20%) / rekalibrasi (2 kg) / rate limit (20/hari).
- Mengerjakan fitur Fase 2.
- Mengubah token desain atau pola navigasi yang sudah ditetapkan.

### ⛔ Jangan pernah
- Memanggil Gemini langsung dari Flutter atau menaruh API key di klien.
- Menonaktifkan RLS atau memakai `service_role` di aplikasi.
- Meng-hardcode warna/ukuran di luar token, atau teks putih di atas hijau.
- Menghapus disclaimer medis atau melonggarkan batas minimum kalori.
- Mem-bypass pengecekan (`// ignore`, melewati test) agar build lulus tanpa menjelaskan alasannya.
- Menulis data kesehatan pengguna ke log.

---

## 15. Referensi Cepat

| Kebutuhan | Lokasi |
|-----------|--------|
| Kebutuhan fungsional FR-01…FR-07 | PRD §2 |
| Alur pengguna | PRD §3 |
| Skema SQL & RLS | PRD §5 |
| System prompt & kontrak JSON AI | PRD §6 |
| Arsitektur notifikasi & ID | PRD §7 (diringkas di §10 dokumen ini) |
| Token warna, tipografi, spasi | `design.md` §2–3 |
| Spesifikasi layar | `design.md` §5 |
| Daftar komponen | `design.md` §6 |
| Copy notifikasi & payload | `design.md` §7 |
| Roadmap 4 minggu | PRD §10, `design.md` §11 |
