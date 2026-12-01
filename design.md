# Design Document — Aplikasi Diet AI Nutritionist & Smart Reminder

**Versi:** 1.0 (MVP — Mobile)
**Basis:** PRD & Technical Blueprint v1.0
**Platform:** Android & iOS (Flutter, Material 3 sebagai fondasi, tampilan kustom)
**Referensi visual:** Mockup "bento-card" bernuansa lime green (Home + Statistic)
**Bahasa UI:** Indonesia

---

## 1. Prinsip Desain

| # | Prinsip | Penerapan |
|---|---------|-----------|
| 1 | **Catat dalam hitungan detik** | Masalah utama PRD adalah friksi pencatatan. Aksi inti (*Catat Makan*, *+250 ml*) selalu maksimal 2 tap dari Dashboard. |
| 2 | **Angka dulu, dekorasi kemudian** | Kalori, sisa kuota, dan target adalah elemen terbesar di layar. Ikon dan warna hanya mendukung. |
| 3 | **Ramah, bukan menghakimi** | Melewati kuota ditampilkan sebagai informasi dan saran, bukan kegagalan. Hindari merah pekat dan bahasa menyalahkan. |
| 4 | **AI transparan dan bisa dikoreksi** | Hasil AI adalah estimasi. Selalu tampilkan asumsi porsi/cara masak dan beri kontrol koreksi sebelum disimpan (FR-02). |
| 5 | **Tetap berguna saat offline** | Notifikasi lokal, input manual, dan data terakhir tetap bisa dipakai tanpa internet. |
| 6 | **Airy & konsisten** | Banyak ruang kosong, kartu membulat, satu sistem spasi 8pt di seluruh layar. |

---

## 2. Design Tokens

### 2.1 Warna

#### Brand & Netral

| Token | Hex | Penggunaan |
|-------|-----|-----------|
| `primary` | `#8CCF3F` | Aksen kuat: bar terpilih, tombol FAB, ring progres aktif |
| `primarySoft` | `#CDEB9B` | Hero card, bar normal, pill terpilih, chip aktif |
| `primaryTint` | `#EAF6D3` | Latar ikon, hover/pressed ringan, track ring |
| `primaryDeep` | `#4F8A1E` | Teks/ikon hijau di atas putih (kontras AA) |
| `onPrimary` | `#111111` | Teks/ikon di atas `primary` dan `primarySoft` |
| `bg` | `#F5F5F5` | Latar layar |
| `surface` | `#FFFFFF` | Kartu, bottom nav, dialog |
| `surfaceMuted` | `#F1F1F1` | Tombol bulat netral, input, pola garis bar target |
| `outline` | `#E6E6E6` | Pemisah tipis, border input |
| `textPrimary` | `#111111` | Judul, angka besar |
| `textSecondary` | `#8A8A8A` | Label, satuan, caption |
| `textDisabled` | `#BDBDBD` | Elemen nonaktif |

> **Catatan kontras:** Putih di atas `#8CCF3F` hanya ±2:1 dan **tidak lolos** WCAG. Selalu pakai `onPrimary` (`#111111`) di atas warna hijau. Untuk teks hijau di latar putih gunakan `primaryDeep`.

#### Warna Semantik (data)

| Token | Hex | Latar ikon | Digunakan untuk |
|-------|-----|-----------|-----------------|
| `carbs` | `#F28C28` | `#FFF1E0` | Karbohidrat, ikon kalori/api |
| `protein` | `#8B7CF6` | `#EFECFE` | Protein |
| `fat` | `#F2C94C` | `#FDF6DC` | Lemak |
| `water` | `#3B9EF5` | `#E3F2FE` | Air minum |
| `heart` | `#E5484D` | `#FDE8E9` | BPM (fase 2 / opsional) |
| `weight` | `#F28C28` | `#FFF1E0` | Berat badan |

#### Warna Status

| Token | Hex | Kondisi |
|-------|-----|---------|
| `success` | `#4F8A1E` | Target tercapai, tersimpan |
| `warning` | `#F5A524` | Sisa kuota < 20% (FR-06 *Peringatan Kuota*) |
| `warningBg` | `#FFF6E0` | Latar banner peringatan |
| `danger` | `#E5484D` | Melebihi kuota > 100%, error validasi |
| `dangerBg` | `#FDE8E9` | Latar banner error |
| `info` | `#3B9EF5` | Info netral, offline banner |

> **Adaptasi dari referensi:** Pada mockup, bar 110% disorot hijau tua karena sedang terpilih. Di aplikasi diet, **kelebihan kuota memakai `warning`/`danger`**, sedangkan bar terpilih tetap memakai `primary` dengan outline.

### 2.2 Tipografi

Font: **Plus Jakarta Sans** (fallback: Inter → SF Pro / Roboto). Paket: `google_fonts`.

| Style | Ukuran / Line-height | Berat | Penggunaan |
|-------|---------------------|-------|-----------|
| `displayLg` | 48 / 52 | 800 | Angka kalori besar ("1250") |
| `displayMd` | 32 / 38 | 700 | Angka stat kartu ("5,500") |
| `titleLg` | 22 / 28 | 700 | Judul hero ("Progres Mingguanmu") |
| `titleMd` | 18 / 24 | 600 | Judul layar, judul kartu |
| `titleSm` | 16 / 22 | 600 | Nama item, label kuat |
| `bodyMd` | 14 / 20 | 400 | Teks isi, saran AI |
| `bodySm` | 12 / 16 | 400 | Satuan ("kcal"), caption |
| `label` | 12 / 16 | 600 | Chip, label tab, persentase bar |

- Angka memakai **tabular figures** (`FontFeature.tabularFigures()`) agar tidak "melompat" saat berubah.
- Satuan (kcal, g, ml) selalu `bodySm` + `textSecondary`, diletakkan sejajar baseline dengan angkanya.
- Dukung *Dynamic Type*: teks mengikuti skala sistem hingga 1.3×; angka besar di-clamp agar tidak merusak layout.

### 2.3 Spasi, Radius, Elevasi

**Spasi (grid 8pt):** `4 · 8 · 12 · 16 · 20 · 24 · 32 · 40`

| Konteks | Nilai |
|---------|-------|
| Padding layar (horizontal) | 20 |
| Padding dalam kartu | 16–20 |
| Jarak antar kartu | 12 |
| Jarak antar seksi | 24 |

**Radius**

| Token | Nilai | Penggunaan |
|-------|-------|-----------|
| `radiusXs` | 8 | Bar chart, badge kecil |
| `radiusSm` | 12 | Chip, input |
| `radiusMd` | 16 | Tile item, tombol sekunder |
| `radiusLg` | 24 | Kartu utama |
| `radiusXl` | 28 | Hero card, bottom sheet |
| `radiusFull` | 999 | Pill, tombol bulat, avatar |

**Elevasi:** Kartu **tanpa bayangan** (flat) di atas `bg`. Hanya bottom nav dan FAB yang memakai bayangan sangat halus: `0 4 16 rgba(0,0,0,0.06)`.

### 2.4 Ikon

- Set: Phosphor / Lucide (rounded). Ukuran 20 (inline), 24 (standar), 28 (nav).
- Selalu ditempatkan dalam **lingkaran pastel** 40×40 dengan warna latar dari tabel semantik.

### 2.5 Motion

| Jenis | Durasi | Kurva |
|-------|--------|-------|
| Tap feedback (scale 0.97) | 100 ms | `easeOut` |
| Transisi layar | 250 ms | `easeInOutCubic` |
| Bottom sheet | 300 ms | `easeOutCubic` |
| Ring & bar mengisi | 600 ms | `easeOutCubic` |
| Angka menghitung (count-up) | 500 ms | `easeOut` |

- Hormati `MediaQuery.disableAnimations` (reduce motion): tampilkan hasil akhir tanpa animasi.
- Haptic ringan (`selectionClick`) pada: quick-add air, ganti porsi, simpan makanan.

---

## 3. Implementasi Token di Flutter

Letakkan di `lib/core/constants/` (sesuai struktur folder PRD §8).

```dart
// lib/core/constants/app_colors.dart
import 'package:flutter/material.dart';

class AppColors {
  static const primary       = Color(0xFF8CCF3F);
  static const primarySoft   = Color(0xFFCDEB9B);
  static const primaryTint   = Color(0xFFEAF6D3);
  static const primaryDeep   = Color(0xFF4F8A1E);
  static const onPrimary     = Color(0xFF111111);

  static const bg            = Color(0xFFF5F5F5);
  static const surface       = Color(0xFFFFFFFF);
  static const surfaceMuted  = Color(0xFFF1F1F1);
  static const outline       = Color(0xFFE6E6E6);

  static const textPrimary   = Color(0xFF111111);
  static const textSecondary = Color(0xFF8A8A8A);

  static const carbs   = Color(0xFFF28C28);
  static const protein = Color(0xFF8B7CF6);
  static const fat     = Color(0xFFF2C94C);
  static const water   = Color(0xFF3B9EF5);

  static const success = Color(0xFF4F8A1E);
  static const warning = Color(0xFFF5A524);
  static const danger  = Color(0xFFE5484D);
}
```

```dart
// lib/core/constants/app_spacing.dart
class AppSpacing {
  static const double xs = 4, sm = 8, md = 12, lg = 16, xl = 20, xxl = 24, xxxl = 32;
}

class AppRadius {
  static const double xs = 8, sm = 12, md = 16, lg = 24, xl = 28, full = 999;
}
```

```dart
// lib/app.dart (potongan tema)
ThemeData buildTheme() {
  final base = ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(
      seedColor: AppColors.primary,
      primary: AppColors.primary,
      onPrimary: AppColors.onPrimary,
      surface: AppColors.surface,
      error: AppColors.danger,
    ),
    scaffoldBackgroundColor: AppColors.bg,
  );

  return base.copyWith(
    textTheme: GoogleFonts.plusJakartaSansTextTheme(base.textTheme),
    cardTheme: CardThemeData(
      color: AppColors.surface,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.onPrimary,
        minimumSize: const Size.fromHeight(52),
        shape: const StadiumBorder(),
        textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.surfaceMuted,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
        borderSide: BorderSide.none,
      ),
    ),
  );
}
```

---

## 4. Navigasi & Struktur Layar

### 4.1 Bottom Navigation

Lima slot, dengan tombol tengah sebagai aksi utama (pola dari referensi, tombol *scan* diganti *Catat Makan* karena barcode/foto termasuk Fase 2).

| Slot | Label | Ikon | Rute | Fitur |
|------|-------|------|------|-------|
| 1 | Beranda | home | `/home` | Dashboard (FR-07) |
| 2 | Air | droplet | `/water` | Water Tracker (FR-04) |
| **3 (FAB)** | **Catat** | plus / utensils | `/log-food` | Smart Food Logging (FR-02, FR-03) |
| 4 | Progres | chart | `/progress` | Weight & Progress (FR-05) |
| 5 | Pengaturan | gear | `/settings` | Profil & Notifikasi (FR-06) |

- Bar putih, radius atas 24, tinggi 72 + safe area. Item aktif: ikon & label `textPrimary`, ikon dalam pill `primaryTint`. Item tidak aktif: `textSecondary`.
- FAB tengah: lingkaran 64×64, `primary`, ikon `onPrimary`, menonjol 12px di atas bar, dengan ring putih 6px.

### 4.2 Peta Rute (GoRouter)

```
/splash
/auth/login
/onboarding/profile → /onboarding/target → /onboarding/notifications
/home
/log-food?meal=BREAKFAST|LUNCH|DINNER|SNACK     ← deep link dari notifikasi
/log-food/preview
/water
/progress
/progress/add-weight
/workouts
/settings
/settings/notifications
```

### 4.3 Traceability: Kebutuhan → Layar

| Requirement PRD | Layar / Komponen |
|-----------------|------------------|
| FR-01 Onboarding & kalkulasi | §5.2–5.4 |
| FR-02 Logging AI + koreksi cepat | §5.6, §5.7 |
| FR-03 Cache & input manual | §5.6 (tab Manual) |
| FR-04 Water tracker | §5.8, widget di §5.5 |
| FR-05 Weight + rekalibrasi | §5.9, §5.10 |
| FR-06 Notifikasi cerdas | §5.11, §7 |
| FR-07 Dashboard | §5.5 |
| FR-08 Rekomendasi olahraga | §5.12, widget di §5.5 |

---

## 5. Spesifikasi Layar

### 5.1 Splash & Autentikasi

**Splash:** Latar `primarySoft`, logo di tengah, animasi fade-in 400 ms. Cek sesi JWT backend (`/api/v1/auth/me`) lalu arahkan ke `/home`, `/onboarding/profile`, atau `/auth/login`.

**Login (Google-Only Sign-In):**
- Judul `displayMd` ("Masuk ke yukDiet"), sub-teks `bodyMd` abu menjelaskan satu akun Google untuk menyinkronkan kalori, hidrasi, berat badan, dan pengingat.
- Tanpa input email/password maupun layar registrasi terpisah.
- CTA `FilledButton` penuh lebar "Masuk dengan Google" dengan ikon huruf G dan state *loading*.
- Error ditampilkan inline di dalam kartu merah lembut (`dangerBg`, `danger`), bukan sekadar toast tersembunyi.

### 5.2 Onboarding — Form Profil Fisik (FR-01)

Dibagi **3 langkah** dengan indikator progres di atas (segmen pill, aktif `primary`). Satu topik per langkah supaya ringan.

| Langkah | Isi | Kontrol |
|---------|-----|---------|
| 1. Tentang kamu | Jenis kelamin, tanggal lahir | 2 kartu pilih (Pria/Wanita), date picker |
| 2. Tubuhmu | Tinggi (cm), berat saat ini (kg), berat target (kg) | Angka besar dengan stepper / ruler slider |
| 3. Aktivitas | Tingkat aktivitas | 4 kartu radio dengan deskripsi singkat |

Kartu aktivitas:

| Pilihan | Deskripsi |
|---------|-----------|
| Sedikit gerak (1.2) | Kerja duduk, jarang olahraga |
| Ringan (1.375) | Olahraga 1–3×/minggu |
| Sedang (1.55) | Olahraga 3–5×/minggu |
| Aktif (1.725) | Olahraga 6–7×/minggu |

- Tombol **Lanjut** nonaktif sampai langkah valid. Validasi: tinggi 100–250, berat 30–300, target ≠ berat sekarang.
- **Disclaimer medis** (wajib, PRD §9) tampil permanen di langkah terakhir dalam kotak `surfaceMuted` dengan ikon info:
  > *"Estimasi kalori dan saran penyesuaian dihasilkan oleh AI untuk tujuan edukasi dan pelacakan harian, bukan pengganti nasihat medis atau ahli gizi klinis."*

### 5.3 Onboarding — Konfirmasi Target

Layar "hasil perhitungan" yang membuat pengguna merasa dipahami.

```
┌──────────────────────────────┐
│  ←                           │
│  Target hariku               │
│                              │
│ ┌──────────────────────────┐ │
│ │ [hijau lembut]           │ │
│ │ Target Kalori            │ │
│ │ 1.650 kkal               │ │  ← displayLg
│ │ BMR 1.420 · TDEE 2.150   │ │
│ └──────────────────────────┘ │
│ ┌────────┐┌────────┐┌───────┐│
│ │Karbo   ││Protein ││Lemak  ││
│ │165 g   ││124 g   ││55 g   ││
│ └────────┘└────────┘└───────┘│
│ ┌──────────────────────────┐ │
│ │ 💧 Target Air  2.450 ml  │ │
│ └──────────────────────────┘ │
│ ⓘ Defisit 500 kkal/hari…     │
│                              │
│ [ Ubah data ]  [ Terlihat bagus ]│
└──────────────────────────────┘
```

- Jika target terkena batas minimum aman (1.200 wanita / 1.500 pria), tampilkan catatan: *"Targetmu disesuaikan ke batas aman minimum."*
- Angka kalori memakai animasi count-up.

### 5.4 Onboarding — Izin Notifikasi & Jam Makan

- Ilustrasi/ikon lonceng dalam lingkaran `primaryTint`.
- Penjelasan nilai sebelum izin sistem: *"Pengingat membantumu konsisten — tetap berbunyi walau tanpa internet."*
- Tiga baris jam makan (Sarapan 07:30, Makan Siang 12:00, Makan Malam 18:30) dengan time picker.
- Tombol utama **Aktifkan Pengingat** memicu dialog izin sistem (Android 13+ `POST_NOTIFICATIONS` + `SCHEDULE_EXACT_ALARM`, iOS permission). Tombol teks **Nanti saja** tetap tersedia.
- Jika izin ditolak: lanjutkan ke Dashboard, tampilkan banner kecil di Pengaturan untuk membuka pengaturan sistem.

### 5.5 Dashboard Harian (FR-07)

Layar pembuka utama. Susunan vertikal (scroll), semua dalam kartu bento.

```
┌────────────────────────────────┐
│ (👤) Selamat pagi,    [📅] [🔔]│  Header
│      Sajibur                   │
│ ┌────────────────────────────┐ │
│ │ ⚡ Asupan hari ini     ( 6 )│ │  Hero – kalori & streak
│ │ Sisa 640 kkal          hari│ │
│ │ ◐ ring kalori              │ │
│ └────────────────────────────┘ │
│ ┌──────┐ ┌──────┐ ┌──────┐    │  Makro (3 mini bar)
│ │Karbo │ │Protein││Lemak │    │
│ └──────┘ └──────┘ └──────┘    │
│ ┌────────────┐ ┌────────────┐ │
│ │ 💧 Air      │ │ 🔥 Streak  │ │  Quick-Add Air & Streak
│ │ 1.250/2.450│ │ 6 hari     │ │
│ └────────────┘ └────────────┘ │
│ ┌────────────────────────────┐ │
│ │ 🏋️ Olahraga Hari Ini       │ │  WorkoutQuickCard → /workouts
│ └────────────────────────────┘ │
│ ┌────────────────────────────┐ │
│ │ ✨ Insight AI hari ini      │ │  Daily AI Insight
│ └────────────────────────────┘ │
│  [Senin … Minggu strip]        │  Week strip
│  Sarapan   456 kkal   (🍚)(+)  │  Daftar makan
│  Makan siang   —          (+)  │
│  Makan malam   —          (+)  │
│  Camilan       —          (+)  │
└────────────────────────────────┘
```

**a. Header**
- Avatar bulat 44, sapaan kecil abu ("Selamat pagi/siang/sore/malam"), nama tebal. Kanan: dua tombol bulat putih 44 (kalender, notifikasi).

**b. Hero Calorie Card** (`primarySoft`, radius 28)
- Kiri: chip "Asupan hari ini" + ikon petir, judul besar **"Sisa N kkal"**, baris kecil "Masuk X dari target Y".
- Kanan: **Calorie Ring** 96×96 (`fl_chart` PieChart): track `primaryTint`, progres `primary`; di tengah angka dan "hari" streak **atau** persentase (lihat §6.1).
- Warna ring berubah: ≤ 80% `primary` → 80–100% `warning` → > 100% `danger`.

**c. Makro** — tiga kartu setengah-kecil: ikon bulat berwarna, nama, `terpakai / target g`, bar tipis (tinggi 6, radius penuh) dengan warna makro. Saat sisa < 20% bar berubah `warning` dan muncul titik kecil di sudut kartu.

**d. Air & Streak** — dua kartu sejajar:
- *Air*: ikon tetes biru, `1.250 / 2.450 ml`, tombol `+250` kecil (quick-add). Tap kartu → `/water`.
- *Streak*: ikon api oranye, jumlah hari berturut-turut mencatat.

**d2. Olahraga Hari Ini (`WorkoutQuickCard`)** — kartu putih datar dengan ikon barbel dalam lingkaran `primaryTint`, judul `Olahraga Hari Ini`, pill progres mingguan (`2/4 minggu ini`), dan rekomendasi hari ini sesuai `activity_level` (mis. `Jalan cepat 30 mnt · ~160 kkal`). Tap kartu → `/workouts`.

**e. Daily AI Insight** — kartu putih dengan ikon bintang di lingkaran `primaryTint`, 2–3 kalimat ringkasan status gizi. Footer kecil: "Estimasi AI · bukan nasihat medis". Loading: shimmer 3 baris.

**f. Week Strip** — baris 7 hari (S M S R K J S), tanggal terpilih berupa pill vertikal `primarySoft` setinggi 64 (mengikuti referensi). Tap hari lain untuk melihat riwayat; hari yang sudah mencatat memiliki titik kecil hijau di bawahnya.

**g. Daftar Waktu Makan** — empat kartu (Sarapan, Makan Siang, Makan Malam, Camilan):
- Kiri: judul + chip api oranye berisi `kkal` total. Jika kosong tampil *"Belum dicatat"*.
- Kanan: maksimal 2 foto/ikon makanan bertumpuk (atau inisial item bila tanpa foto) + tombol `+` bulat. Tap `+` → `/log-food?meal=…`. Tap kartu → detail & edit/hapus log.

### 5.6 Catat Makan — Input (FR-02, FR-03)

Dibuka sebagai halaman penuh dengan transisi *slide-up*.

**Struktur**
1. **AppBar:** tombol tutup (X), judul "Catat Makan".
2. **Pilih waktu makan:** segmented pill 4 opsi (Sarapan · Makan Siang · Makan Malam · Camilan). Default berdasarkan jam sekarang atau parameter deep link.
3. **Tab:** `Tanya AI` | `Input Manual`.

**Tab Tanya AI**
- Textarea besar (min 5 baris) dengan placeholder bergantian: *"nasi merah 1 centong, tempe goreng 2 potong, sayur sop"*.
- Chip saran cepat di bawahnya: **Makanan sering** (dari `food_cache`/riwayat) — tap untuk menambahkan ke teks.
- Baris info kecil: *"Sisa analisis AI hari ini: 17/20"* (rate limit PRD §9).
- CTA **Analisis** (nonaktif bila teks < 3 karakter). Saat proses: tombol berubah menjadi loading, teks input terkunci.

**Tab Input Manual** (untuk label kemasan)
- Field: Nama makanan, Kalori (kkal), Karbohidrat (g), Protein (g), Lemak (g), Jumlah porsi.
- Hanya kalori wajib; makro opsional. CTA **Simpan** langsung tanpa AI.

**Status AI**

| Status | Tampilan |
|--------|----------|
| Memproses | Skeleton 3 tile + teks *"Ahli gizi AI sedang menghitung…"* |
| Gagal / timeout | Banner `dangerBg`: *"Gagal menganalisis. Coba lagi atau gunakan Input Manual."* dengan dua tombol |
| Batas harian tercapai | Banner `warningBg`: *"Batas analisis AI hari ini sudah habis. Kamu masih bisa mencatat lewat Input Manual."* → otomatis pindah ke tab Manual |
| Offline | Banner `info`: *"Kamu sedang offline. Hanya Input Manual yang tersedia."* |
| Dari cache | Tanpa indikator khusus ke pengguna; respons lebih cepat |

### 5.7 Preview Hasil AI & Koreksi Cepat (FR-02)

Layar kunci dari core loop. Pengguna meninjau dan menyesuaikan sebelum menyimpan.

```
┌────────────────────────────────┐
│ ←  Hasil Analisis              │
│ ┌────────────────────────────┐ │
│ │ Total    340 kkal          │ │ ← hero ringkasan (primarySoft)
│ │ K 40g   P 16,5g   L 12,4g  │ │
│ └────────────────────────────┘ │
│ ┌────────────────────────────┐ │
│ │ Nasi Merah                 │ │
│ │ 1 centong (~100g) · Kukus  │ │
│ │ 110 kkal       [−] 1× [+]  │ │
│ │ [Kukus][Goreng][Rebus]     │ │
│ └────────────────────────────┘ │
│ … tile item lainnya            │
│ ┌────────────────────────────┐ │
│ │ ✨ Saran Penyesuaian        │ │
│ │ Porsi ini aman untuk…      │ │
│ └────────────────────────────┘ │
│ ⓘ Estimasi AI, bukan nasihat   │
│    medis                       │
│ [ Edit teks ]   [ Simpan ]     │
└────────────────────────────────┘
```

**Hero ringkasan:** total kalori besar + tiga makro. Angka dihitung ulang **di sisi klien** secara real-time setiap kali ada perubahan (animasi count-up singkat 300 ms).

**Tile item makanan** (satu per item hasil AI)
- Baris 1: nama (`titleSm`) + kalori item di kanan.
- Baris 2: `portionDesc` · `cookingMethod` sebagai asumsi AI (`bodySm`, abu).
- **Stepper porsi:** pilihan pill `0,5×` `1×` `1,5×` `2×` + tombol ± halus untuk kelipatan 0,25.
- **Chip metode masak:** `Kukus · Goreng · Rebus · Bakar · Tumis` (yang aktif `primarySoft`). Mengubah metode menyesuaikan kalori/lemak lewat faktor koefisien lokal.
- Geser kiri untuk **hapus item** (dengan opsi *Urungkan* via snackbar).

**Kartu Saran Penyesuaian**
- Ikon bintang, judul "Saran Penyesuaian", isi `adjustmentAdvice` (maks. 2–3 kalimat).
- Bila `quotaWarning == true`: kartu berlatar `warningBg`, ikon peringatan, dan badge "Kuota hampir habis".

**Dampak ke kuota** (di bawah kartu saran): mini bar "Setelah ini, sisa harianmu" untuk kalori & karbo, supaya konsekuensi terlihat sebelum menyimpan.

**Disclaimer** permanen di bawah (PRD §9), `bodySm`, abu.

**Aksi:** `Simpan` (primary, penuh lebar, sticky di bawah) dan `Edit teks` (teks tombol). Setelah simpan: haptic + snackbar *"Tersimpan di Makan Siang"* → kembali ke Dashboard dengan angka ter-update. Jika `quotaWarning`, tampil **In-App Banner** di Dashboard (lihat §7.3).

### 5.8 Water Tracker (FR-04)

- **Visual utama:** gelas/botol besar (180×240) yang terisi gelombang air biru setinggi persentase progres, dengan angka di tengah (`1.250 ml` + "dari 2.450 ml"). Alternatif ringkas: ring biru.
- **Quick-Add:** dua tombol besar bulat/pill — `+250 ml` (1 gelas) dan `+500 ml`; tombol ketiga `Lainnya` membuka input angka.
- **Undo:** setiap penambahan memunculkan snackbar *"+250 ml ditambahkan"* dengan aksi **Urungkan** (5 detik). Juga tersedia tombol *Urungkan terakhir* di bawah visual.
- **Riwayat hari ini:** daftar jam + jumlah (mis. `08:10  +250 ml`), geser untuk hapus.
- **Tercapai:** saat 100%, gelombang penuh + konfeti ringan, teks *"Target air tercapai! 🎉"*.

### 5.9 Progres Berat Badan (FR-05)

**Kartu ringkasan** (atas): Berat sekarang (besar), selisih dari awal (`−2,4 kg` dengan panah, warna `success`), dan sisa menuju target.

**Grafik garis (`fl_chart` LineChart)**
- Garis **aktual**: `primary`, tebal 3, titik bulat putih berborder hijau.
- Garis **target**: putus-putus abu `textSecondary`.
- Area di bawah garis aktual gradien `primaryTint` → transparan.
- Filter rentang: pill `1M · 3M · 6M · Semua`.
- Tap titik → tooltip tanggal & berat.

**Tombol utama:** `+ Catat Berat` (primary) membuka bottom sheet (§5.9.1).

**Riwayat:** daftar entri (tanggal, berat, selisih dari sebelumnya, catatan).

#### 5.9.1 Sheet Catat Berat
- Angka besar dengan tombol −/+ 0,1 kg (tahan untuk percepat) dan keyboard numerik.
- Field catatan opsional.
- CTA **Simpan**. Setelah simpan, jika |selisih| ≥ 2 kg dari `last_calibrated_kg`, lanjut ke §5.10.

### 5.10 Dialog Auto-Recalibration (FR-05)

Bottom sheet modal, radius atas 28.

- Ikon target di lingkaran `primaryTint`.
- Judul: **"Saatnya perbarui targetmu"**
- Isi: *"Berat badanmu turun 2,1 kg sejak kalibrasi terakhir. Perbarui target kalori & makro agar progresmu tidak stagnan."*
- Perbandingan **Sebelum → Sesudah** (kalori, karbo, protein, lemak, air) dalam dua kolom.
- Aksi: `Perbarui Target` (primary) dan `Nanti` (teks). Tombol Nanti menunda dan tidak memunculkan dialog lagi sampai delta bertambah atau 7 hari berlalu.
- Setelah konfirmasi: update `daily_targets` dan `user_profiles`, snackbar sukses, Dashboard menampilkan target baru.

### 5.11 Pengaturan & Preferensi Notifikasi (FR-06)

**Pengaturan utama:** kartu profil (avatar, nama, email), lalu daftar bagian: Profil & Target, Notifikasi, Tampilan *(opsional)*, Tentang & Disclaimer, Keluar.

**Layar Notifikasi** — daftar kartu per kategori, tiap kartu punya *toggle* dan pengaturan turunan:

| Kategori | Toggle | Pengaturan turunan |
|----------|--------|--------------------|
| Jadwal Makan | ✓ | 3 time picker (Sarapan/Siang/Malam) |
| Pengingat Air | ✓ | Interval (1 / 2 / 3 jam) |
| Timbang Mingguan | ✓ | Hari (chip S–M) + jam |
| Peringatan Kuota | ✓ | — |
| Re-engagement | ✓ | — |

**Quiet Hours:** kartu tersendiri dengan dua time picker (Mulai 22:00 – Selesai 06:00) dan visualisasi bar 24 jam yang menandai area "senyap". Teks bantu: *"Tidak ada pengingat yang berbunyi pada jam ini."*

- Setiap perubahan langsung menjadwalkan ulang notifikasi lokal dan menyimpan ke `notification_preferences` + `shared_preferences`.
- Jika izin sistem belum aktif: banner `warningBg` di atas halaman — *"Notifikasi dimatikan di pengaturan perangkat."* + tombol **Buka Pengaturan**.

### 5.12 Rekomendasi Olahraga (FR-08)

Layar penuh yang dibuka dari kartu `Olahraga Hari Ini` di Dashboard (`/workouts`), menjaga `BottomNavBar` tetap 5 slot.

- **AppBar:** tombol kembali, judul `Rekomendasi Olahraga`, dan badge level aktivitas pengguna (mis. `Sedang`).
- **Weekly Activity Hero Card** (`primarySoft`, radius 28): chip `Target mingguan · Aktivitas Sedang`, angka besar `2 dari 4 sesi selesai`, ringkasan estimasi kalori terbakar minggu ini (`340 kkal`), dan strip 7 hari (`Sen–Min`) yang menandai hari selesai.
- **Filter kategori:** chip pill `Semua · Kardio · Kekuatan · Mobilitas`.
- **Daftar `WorkoutCard`:** judul latihan, durasi · kategori · estimasi kalori terbakar (MET), serta kontrol status `Selesai` (`primaryTint` + centang) atau `Tandai selesai`.
- **Catatan anti-double-counting & keselamatan:** kotak `surfaceMuted` menjelaskan bahwa kalori olahraga tidak otomatis menambah kuota makan karena aktivitas harian sudah masuk dalam perhitungan TDEE, disertai catatan untuk menyesuaikan intensitas dengan kondisi tubuh.

---

## 6. Komponen (Library `shared/widgets`)

### 6.1 Daftar Komponen

| Komponen | Props utama | Catatan desain |
|----------|-------------|----------------|
| `AppCard` | `child`, `color`, `padding`, `onTap` | Radius 24, tanpa shadow, ripple lembut |
| `HeroCard` | `title`, `chip`, `trailing` | `primarySoft`, radius 28 |
| `CircleIconButton` | `icon`, `onTap` | 44×44, `surface`, ikon 20 |
| `IconBadge` | `icon`, `tone` | Lingkaran 40 dengan latar pastel semantik |
| `CalorieRing` | `consumed`, `target`, `centerBuilder` | fl_chart PieChart, warna dinamis per ambang |
| `MacroBar` | `label`, `value`, `target`, `color` | Tinggi 6, label & `terpakai/target g` |
| `StatCard` | `icon`, `label`, `value`, `unit` | Pola kartu "5,500 steps" referensi |
| `WeekStrip` | `selectedDate`, `loggedDates`, `onSelect` | Pill terpilih setinggi penuh |
| `MealCard` | `mealType`, `kcal`, `items`, `onAdd` | Foto/ikon bertumpuk + tombol `+` |
| `MealSegmentedControl` | `value`, `onChanged` | Pill 4 opsi, scrollable di layar sempit |
| `FoodItemTile` | `item`, `multiplier`, `method` | Stepper + chip metode masak |
| `PortionStepper` | `value`, `onChanged` | 0,5× / 1× / 1,5× / 2× + ± 0,25 |
| `AdviceCard` | `text`, `warning` | Ikon bintang; varian peringatan |
| `QuotaBanner` | `message`, `onDismiss` | Banner dalam aplikasi (§7.3) |
| `WaterGlass` | `progress` | Gelombang animasi |
| `QuickAddButton` | `amountMl`, `onTap` | Pill biru muda dengan ikon tetes |
| `WeightChart` | `logs`, `targetKg`, `range` | fl_chart LineChart dua seri |
| `WorkoutCard` | `workout`, `isDone`, `onToggle` | Kartu latihan dengan estimasi MET & status |
| `RecalibrationSheet` | `before`, `after` | Bottom sheet perbandingan |
| `ToggleTile` | `title`, `subtitle`, `value`, `children` | Untuk pengaturan notifikasi |
| `LoadingShimmer` | `shape` | Tiruan bentuk kartu/tile |
| `EmptyState` | `icon`, `title`, `message`, `cta` | Lihat §6.3 |
| `AppSnackbar` | `message`, `action` | Floating, radius 16, latar `#111111` |

### 6.2 Spesifikasi Tombol

| Varian | Tinggi | Gaya | Penggunaan |
|--------|--------|------|-----------|
| Primary | 52 | Isi `primary`, teks `onPrimary`, bentuk pill | CTA utama (Simpan, Analisis) |
| Secondary | 52 | Isi `surfaceMuted`, teks `textPrimary` | Edit teks, Ubah data |
| Text | 44 | Tanpa isi, teks `primaryDeep` | Nanti saja, Lewati |
| Icon bulat | 44 | `surface`, ikon 20 | Header |
| Destructive | 52 | Isi `dangerBg`, teks `danger` | Hapus akun/log |

Target sentuh minimum **48×48 dp** untuk semua elemen interaktif.

### 6.3 State Kosong & Error

| Konteks | Pesan | Aksi |
|---------|-------|------|
| Dashboard belum ada log | *"Belum ada catatan hari ini. Mulai dari sarapanmu!"* | `Catat Makan` |
| Riwayat berat kosong | *"Catat berat pertamamu untuk melihat grafik."* | `Catat Berat` |
| Riwayat air kosong | *"Belum ada air yang tercatat. Yuk minum segelas!"* | `+250 ml` |
| Gagal memuat data | *"Data belum bisa dimuat."* | `Coba lagi` |
| Offline (umum) | Banner tipis `info` di bawah AppBar: *"Mode offline — data akan disinkronkan saat terhubung."* | — |

---

## 7. Desain Notifikasi (FR-06)

### 7.1 Channel Android

| Channel ID | Nama (tampil ke pengguna) | Prioritas |
|------------|---------------------------|-----------|
| `meal_reminder` | Jadwal Makan | Default |
| `water_reminder` | Pengingat Air | Low |
| `weigh_in` | Timbang Mingguan | Default |
| `workout_reminder` | Pengingat Olahraga | Default |
| `quota_alert` | Peringatan Kuota | High |
| `re_engagement` | Pengingat Harian | Low |
| `fcm_updates` | Ringkasan & Push Server | Default |

- Ikon kecil monokrom (siluet daun/tetes/timbangan), warna aksen `primary`.
- Pengguna dapat mengatur suara/getar per channel lewat pengaturan sistem.

### 7.2 Konten & Payload

| Kategori | ID | Judul | Isi | Payload rute |
|----------|----|-------|-----|--------------|
| Sarapan/Siang/Malam | 101–103 | "Waktunya makan siang!" | *"Catat menumu agar AI bisa hitung sisa kuotamu."* | `/log-food?meal=LUNCH` |
| Air | 201–208 | "Sudah minum air?" | *"Targetmu hari ini kurang 750 ml lagi."* | `/water` |
| Timbang | 301 | "Saatnya timbang badan" | *"Cek progres berat badan minggu ini!"* | `/progress/add-weight` |
| Olahraga | 302 | "Waktunya bergerak 30 menit" | *"Target mingguanmu masih 2 sesi lagi. Coba jalan cepat hari ini."* | `/workouts` |
| Re-engagement | 401 | "Belum ada catatan hari ini" | *"Yuk tetap jaga streak dietmu!"* | `/log-food` |
| Kuota | 501 | "Kuota hampir habis" | *"Sisa karbohidratmu tinggal 22g hari ini. Makan malam nanti fokus ke protein & sayur ya!"* | `/home` |
| Digest Mingguan | FCM | "Ringkasan progres minggu ini" | *"Streak 6 harimu terjaga. Cek tren berat dan target harianmu."* | `/progress` |

- Judul maksimal ±40 karakter, isi maksimal ±100 karakter agar tidak terpotong.
- Nada: hangat, singkat, tanpa nada menyalahkan. Hindari tanda seru berlebihan dan emoji lebih dari satu.
- Notifikasi air menyertakan **aksi cepat** "+250 ml" (Android action button) bila memungkinkan.

### 7.3 In-App Banner Peringatan Kuota

Muncul di atas Dashboard setelah menyimpan makanan dengan `quotaWarning == true`.

- Latar `warningBg`, border kiri 4px `warning`, ikon peringatan.
- Teks mengikuti pesan notifikasi kuota; tombol tutup (×) dan auto-hide setelah 8 detik.
- Tidak menumpuk: maksimal satu banner; yang baru menggantikan yang lama.

### 7.4 Quiet Hours

Tidak ada notifikasi terjadwal yang berbunyi pada rentang senyap. Slot air dibuat otomatis hanya di luar rentang tersebut (contoh 08:00–20:00 bila Quiet Hours 22:00–06:00). Notifikasi instan kuota yang dipicu aksi pengguna tetap tampil sebagai banner dalam aplikasi, bukan push. Aturan Quiet Hours juga dihormati oleh pengiriman push server Firebase FCM.

### 7.5 Desain Notifikasi OS (Lock Screen & Heads-Up Banner)

- **Lock Screen (`20 · Notifikasi Lock Screen`):** Kanvas gelap tenang (`#182016`), kartu putih bertumpuk (`rgba(255,255,255,0.95)`, radius 20) dengan ikon aplikasi `yukDiet`, label sumber (`Lokal` vs `Firebase`), dan tombol aksi cepat inline pada pengingat air (`+250 ml`, `Buka Air`).
- **Heads-Up Push Banner & Quick Action (`21 · Heads-Up Push Banner`):** Banner push melayang di bagian atas (`elevation/nav-fab`) dengan strip peringatan kiri 4px (`warning`) untuk alert kuota FCM, notifikasi Android *expanded* dengan aksi `+250 ml sekarang` & `Tunda 30 mnt`, serta referensi peta deep link `Local vs Firebase FCM`.

---

## 8. Aksesibilitas

- **Kontras:** teks normal ≥ 4.5:1, teks besar & ikon ≥ 3:1. Gunakan pasangan `onPrimary` di atas hijau, `primaryDeep` di atas putih.
- **Jangan hanya warna:** status kuota selalu disertai ikon + teks (bukan hanya warna bar).
- **Semantics:** semua ikon bulat memiliki `Semantics(label: …)`. Ring kalori dibacakan: *"Kalori 1.250 dari 1.920, sisa 670."*
- **Target sentuh** ≥ 48 dp; jarak antar tombol ≥ 8 dp.
- **Dynamic Type** hingga 130% tanpa overflow; gunakan `Flexible`/`FittedBox` pada angka besar.
- **Reduce motion:** nonaktifkan gelombang air, konfeti, dan count-up.
- **Fokus & keyboard:** urutan fokus mengikuti urutan visual; field angka memakai keyboard numerik.
- **Mode gelap:** *di luar MVP*, tetapi token warna sudah dipisah supaya mudah ditambahkan (`surface` → `#1C1C1E`, `bg` → `#121212`).

---

## 9. Konten & Microcopy

| Prinsip | Contoh baik | Hindari |
|---------|-------------|---------|
| Ramah dan suportif | *"Sisa karbomu tinggal 22g. Makan malam nanti fokus ke protein ya!"* | *"Kamu melewati batas karbohidrat!"* |
| Jelas tentang AI | *"Estimasi AI — kamu bisa mengubah porsi."* | *"Hasil pasti dari AI."* |
| Aksi konkret | *"Catat Makan"*, *"Simpan"* | *"Submit"*, *"OK"* |
| Angka Indonesia | `1.250 kkal`, `2,5 kg` (titik ribuan, koma desimal) | `1,250 kcal` |
| Satuan | `kkal`, `g`, `ml`, `kg` | `Kcal` campur-campur |

Format angka menggunakan `intl` dengan locale `id_ID`.

---

## 10. Pemetaan ke Struktur Folder Flutter

```
lib/
├── core/constants/
│   ├── app_colors.dart          # §3
│   ├── app_spacing.dart         # §3 (spacing + radius)
│   └── app_text_styles.dart     # §2.2
├── shared/widgets/              # §6.1 (komponen lintas fitur)
│   ├── app_card.dart
│   ├── circle_icon_button.dart
│   ├── icon_badge.dart
│   ├── bottom_nav_bar.dart      # §4.1 (FAB tengah)
│   ├── loading_shimmer.dart
│   └── empty_state.dart
└── features/
    ├── dashboard/presentation/  # CalorieRing, MacroBar, WaterWidget, DailyInsight, WeekStrip, MealCard
    ├── food_logging/presentation/ # MealSegmentedControl, AIInputTab, ManualInputTab, FoodItemTile, PortionStepper, AdviceCard
    ├── water_tracker/           # WaterGlass, QuickAddButton, WaterHistoryList
    ├── weight_progress/         # WeightChart, AddWeightSheet, RecalibrationSheet
    ├── workouts/                # WorkoutQuickCard, WorkoutScreen, WorkoutCard
    ├── onboarding/              # ProfileStepper, TargetSummary, NotificationPermission
    └── settings/                # NotificationPrefsScreen, QuietHoursCard
```

---

## 11. Checklist Implementasi UI (selaras Roadmap PRD)

- [ ] **Minggu 1** — Token warna/tipografi/spasi, tema global, komponen dasar (`AppCard`, tombol, `IconBadge`), layar Auth & Onboarding 3 langkah + Konfirmasi Target.
- [ ] **Minggu 2** — Dashboard (CalorieRing, MacroBar, MealCard, WeekStrip, AdviceCard), layar Catat Makan (tab AI & Manual), Preview + Koreksi Cepat, semua state loading/error/rate-limit.
- [ ] **Minggu 3** — Water Tracker (gelas + undo), Progres Berat (grafik + sheet), Dialog Rekalibrasi, Rekomendasi Olahraga (`workouts/`), Pengaturan Notifikasi & Quiet Hours, In-App Banner Kuota.
- [ ] **Minggu 4** — Uji aksesibilitas (kontras, Dynamic Type, TalkBack/VoiceOver), uji layar kecil (360×640) & besar, polesan animasi, verifikasi deep link dari notifikasi, audit microcopy.

---

## 12. Di Luar Lingkup Desain MVP

Sesuai PRD §1.3, belum didesain pada versi ini: pemindai barcode, foto-ke-kalori, timer Intermittent Fasting, integrasi Health Connect/HealthKit, fitur komunitas, serta mode gelap. Tombol tengah bottom nav disiapkan agar kelak dapat berkembang menjadi menu aksi (Ketik · Scan · Foto).
