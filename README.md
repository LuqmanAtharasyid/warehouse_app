# StokOi — Aplikasi Manajemen Gudang (`warehouse_app`)

Aplikasi manajemen gudang lintas platform (**Android** & **Flutter Web**) berbasis **Flutter** dan **Supabase** untuk pencatatan stok masuk/keluar, pengelolaan master barang dan lokasi penyimpanan, Stock Opname (audit khusus Admin), laporan ekspor PDF/CSV, peringatan stok kritis, **Analitik Machine Learning (K-Means Clustering)**, serta **AI Warehouse Assistant** berbasis **Google Gemini** melalui **Supabase Edge Function**.

> **Link Pengumpulan:**
> - **Demo Web (Vercel):** [https://warehouseapp-topaz.vercel.app](https://warehouseapp-topaz.vercel.app)
> - **Download APK Release (GitHub Releases):** [StokOi v1.1.0 (`app-release.apk`)](https://github.com/LuqmanAtharasyid/warehouse_app/releases/tag/v1.1.0)
> - **Link Download Langsung APK:** [app-release.apk (v1.1.0)](https://github.com/LuqmanAtharasyid/warehouse_app/releases/download/v1.1.0/app-release.apk)
> - **Repository GitHub:** [https://github.com/LuqmanAtharasyid/warehouse_app](https://github.com/LuqmanAtharasyid/warehouse_app)

---

## Daftar Fitur Utama

1. **Autentikasi & Manajemen Akun**
   - Login menggunakan **Email** atau **Username** + Password (via RPC `get_email_by_identifier`).
   - Registrasi akun baru dengan trigger otomatis pembuatan profil pada `public.profiles` (role default `PETUGAS`).
   - **Google OAuth / Google Sign-In** (native Android melalui Google Play Services dengan fallback Web OAuth).
   - Halaman **Profil** pengguna, informasi role (`ADMIN` / `PETUGAS`), dan konfigurasi koneksi/logout.
2. **Dashboard Operasional Gudang**
   - Ringkasan total jenis barang, total stok fisik, barang stok menipis/habis, dan aktivitas transaksi terbaru.
   - Navigasi cepat ke seluruh modul operasional, laporan, dan AI Assistant.
3. **Manajemen Data Barang**
   - Daftar barang dengan pencarian, filter kategori, dan indikator status stok (`AMAN`, `MENIPIS`, `HABIS`).
   - Halaman detail barang (termasuk sebaran stok per lokasi) serta form tambah/edit barang.
4. **Manajemen Lokasi / Rak Gudang**
   - Daftar lokasi/rak penyimpanan, form tambah/edit lokasi, dan detail daftar barang pada tiap lokasi.
5. **Transaksi Stok Masuk & Stok Keluar**
   - Pencatatan barang masuk dan keluar per lokasi dengan keterangan transaksi.
   - **Aturan Integritas Stok:** Stok tidak dapat diedit secara manual; nilai stok dihitung otomatis dari riwayat transaksi (`stok = total masuk - total keluar`), dan transaksi `KELUAR` divalidasi agar tidak melebihi stok tersedia.
6. **Riwayat Transaksi**
   - Daftar seluruh mutasi stok masuk/keluar lengkap dengan detail transaksi, petugas, lokasi, dan waktu.
7. **Laporan & Ekspor Dokumen (PDF & CSV)**
   - Laporan **Saldo Stok** (filter per kategori) dan **Mutasi Transaksi** (filter jenis & rentang tanggal).
   - Cetak / Preview PDF, bagikan PDF, serta ekspor CSV (pemisah `;` standar RFC 4180 dengan UTF-8 BOM).
8. **Notifikasi Peringatan Stok Kritis**
   - Peringatan lokal otomatis (Android via `flutter_local_notifications`) untuk barang yang mencapai batas `stok_minimum` atau habis (`0`).
9. **AI Warehouse Assistant (Read-Only)**
   - Asisten tanya jawab kondisi gudang (stok menipis, lokasi barang, ringkasan mutasi harian, barang paling sering keluar, dan ringkasan klaster pergerakan).
   - Dijalankan melalui Supabase Edge Function (`warehouse-ai`) sehingga `GEMINI_API_KEY` tetap aman di sisi server, dilengkapi fallback analitik lokal read-only saat offline/demo.
10. **Analitik Machine Learning: K-Means Clustering**
    - Mengelompokkan seluruh barang menjadi 3 klaster pergerakan (**Fast Moving**, **Moderate Moving**, **Slow Moving**) berdasarkan **Frekuensi Keluar**, **Volume Keluar**, dan **Turnover Ratio** (normalisasi Min-Max, Euclidean distance, metrik SSE/Inertia & Silhouette Score, serta fallback aturan sederhana bila data historis belum mencukupi).
    - Dilengkapi visualisasi *scatter plot*, filter klaster, dan rekomendasi restock otomatis per barang.
11. **Stock Opname (Khusus Admin) & Penguatan Hak Akses (RBAC/RLS)**
    - Fitur audit penyesuaian stok fisik oleh `ADMIN` dengan pencatatan selisih dan alasan wajib dalam log audit `stok_transaksi`.
    - Migrasi RLS (`008_harden_admin_rbac.sql`) memastikan hanya `ADMIN` yang dapat mengelola master barang/lokasi serta mencatat Stock Opname, sementara `PETUGAS` fokus pada pencatatan mutasi masuk/keluar.

---

## Teknologi & Arsitektur

| Lapisan | Teknologi |
|---|---|
| **Frontend (Mobile & Web)** | Flutter, Dart (`^3.13.4`), Material 3, `provider` |
| **Backend & Database** | Supabase PostgreSQL, Row Level Security (RLS), Views & RPC |
| **Autentikasi** | Supabase Auth, `google_sign_in` |
| **AI & Serverless Proxy** | Supabase Edge Functions (Deno TypeScript), Google Gemini API (`gemini-3.5-flash-lite`) |
| **Laporan & Notifikasi** | `pdf`, `printing`, `share_plus`, `flutter_local_notifications` |
| **Deployment & CI** | Vercel (`vercel.json`, `build.sh`), GitHub Actions (`.github/workflows/flutter_web.yml`) |

### Alur Arsitektur Sistem

```text
Flutter App (Android / Web)
 ├──► Supabase Auth (Email/Username, Register, Google OAuth)
 ├──► Supabase PostgreSQL + RLS (barang, lokasi, stok_transaksi, profiles, views)
 └──► Supabase Edge Function (warehouse-ai)
        ├──► Read-only Snapshot (v_barang_stok, v_barang_lokasi_stok, stok_transaksi)
        └──► Google Gemini API (GEMINI_API_KEY tersimpan di Supabase Secrets)
```

> **Mode Offline / Demo Lokal:** Apabila file `.env` belum dikonfigurasi, aplikasi tetap dapat dijalankan dan diuji dalam mode lokal in-memory (`AppConfig.isConfigured == false`).

---

## Struktur Database & Edge Function

### 1. Tabel & View PostgreSQL (`supabase/migrations/`)

- **Tabel Utama (`001_initial_schema.sql`):**
  - `public.profiles` — profil pengguna (`id`, `nama`, `username`, `email`, `role` [`ADMIN` | `PETUGAS`]).
  - `public.barang` — master data barang (`kode_barang`, `nama_barang`, `kategori`, `satuan`, `stok_minimum`).
  - `public.lokasi` — master lokasi/rak penyimpanan (`kode_lokasi`, `nama_lokasi`, `keterangan`).
  - `public.stok_transaksi` — log mutasi stok (`barang_id`, `lokasi_id`, `jenis` [`MASUK` | `KELUAR`], `jumlah`, `tanggal`, `user_id`, `keterangan`).
- **Database Views:**
  - `public.v_barang_stok` — agregasi otomatis `stok_sekarang`, `total_masuk`, dan `total_keluar` per barang.
  - `public.v_barang_lokasi_stok` — agregasi sisa stok per barang di tiap lokasi (`stok_lokasi > 0`).
- **Trigger, RPC & Keamanan (`002` s.d. `007`):**
  - `handle_new_user()` (`005_google_auth_and_profile_trigger.sql`) — trigger otomatis pada `auth.users` untuk membuat profil unik dan mengunci role default ke `PETUGAS`.
  - `006_harden_rls_policies.sql` — memastikan hanya pengguna `authenticated` yang dapat mengakses data master dan transaksi.
  - `check_user_exists()` & `get_email_by_identifier()` (`007_check_user_exists_rpc.sql`) — validasi keberadaan akun dan resolusi username ke email saat login.
  - `supabase/seed.sql` — data demo awal (5 lokasi, 8 barang, 19 transaksi).

### 2. Supabase Edge Function (`supabase/functions/warehouse-ai/`)

- File: `supabase/functions/warehouse-ai/index.ts` (panduan lengkap di [`supabase/functions/README.md`](supabase/functions/README.md)).
- Mengambil snapshot read-only dari `v_barang_stok`, `v_barang_lokasi_stok`, dan 20 transaksi terbaru `stok_transaksi`, lalu meneruskan prompt pengguna ke Gemini API.
- `GEMINI_API_KEY` dan `SUPABASE_SERVICE_ROLE_KEY` hanya disimpan di sisi server (Supabase Secrets), **tidak pernah** ditanam di aplikasi client.

---

## Panduan Setup & Menjalankan Projek

### 1. Prasyarat

- **Flutter SDK** (stable, Dart `^3.13.4`)
- **Android SDK** (untuk build/run Android)
- Akun & Project **Supabase** (opsional untuk mode online penuh)
- **Google Cloud Console** OAuth Client ID (jika mengaktifkan Google Sign-In)
- **Supabase CLI** (untuk deploy Edge Function `warehouse-ai`)

### 2. Konfigurasi `.env`

Salin `.env.example` menjadi `.env` di root projek (file `.env` diabaikan oleh `.gitignore` agar tidak ter-commit):

```env
SUPABASE_URL=https://your-project-ref.supabase.co
SUPABASE_ANON_KEY=your-supabase-publishable-anon-key-here
GOOGLE_WEB_CLIENT_ID=your-google-web-client-id.apps.googleusercontent.com
```

> **Catatan:** Jangan menaruh `GEMINI_API_KEY` atau `SUPABASE_SERVICE_ROLE_KEY` di `.env` client.

### 3. Setup Supabase, Google OAuth, & Edge Function

Ikuti langkah terperinci pada:
- [`SETUP_REQUIRED.md`](SETUP_REQUIRED.md) — migrasi database, nonaktifkan konfirmasi email, konfigurasi Google Cloud Console (Android & Web Client ID), serta aktivasi provider Google di Supabase.
- [`supabase/functions/README.md`](supabase/functions/README.md) — cara set `GEMINI_API_KEY` via `supabase secrets set` dan deploy `warehouse-ai`.

### 4. Menjalankan Analisis, Pengujian, & Build

Jika menggunakan environment drive `D:\` (PowerShell):

```powershell
$env:PATH = "D:\flutter\bin;D:\AndroidSDK\platform-tools;" + $env:PATH
$env:PUB_CACHE = "D:\PubCache"
$env:ANDROID_HOME = "D:\AndroidSDK"
$env:GRADLE_USER_HOME = "D:\Gradle"

flutter pub get
flutter analyze
flutter test
```

#### Build Web (Vercel / Lokal)

```powershell
flutter build web --release
```

Untuk deployment otomatis ke Vercel, projek sudah dilengkapi `vercel.json` dan `build.sh`. Atur Environment Variables (`SUPABASE_URL`, `SUPABASE_ANON_KEY`, `GOOGLE_WEB_CLIENT_ID`) di dashboard Vercel sebelum deploy.

#### Build APK Android

```powershell
# APK Release (memerlukan konfigurasi keystore release untuk distribusi produksi)
flutter build apk --release

# atau APK Debug untuk pengujian cepat
flutter build apk --debug
```

Output APK berada di `build/app/outputs/flutter-apk/`.

---

## Struktur Direktori Ringkas

```text
├── .github/workflows/flutter_web.yml   # CI GitHub Actions (test & build web artifact)
├── android/                            # Konfigurasi Android (package id.warehouse.app)
├── lib/
│   ├── core/                           # AppConfig (.env), tema, warna, formatter
│   ├── models/                         # Model Barang, Lokasi, Transaksi, Profile, AI Message
│   ├── providers/                      # State management (Auth, Warehouse, AI)
│   ├── repositories/                   # Abstraksi akses data Supabase & fallback lokal
│   ├── screens/                        # Layar UI (Auth, Dashboard, Barang, Lokasi, Stok, Riwayat, Laporan, AI, Profile)
│   ├── services/                       # SupabaseService, AIService, ReportExportService, NotificationService
│   └── widgets/                        # Komponen UI reusable
├── supabase/
│   ├── migrations/                     # 001 - 007 SQL migrations (schema, trigger, RLS, RPC)
│   ├── functions/warehouse-ai/         # Edge Function proxy ke Gemini API
│   └── seed.sql                        # Data demo awal
├── test/                               # Unit & widget tests
├── web/                                # Entry point & PWA manifest Flutter Web
├── build.sh                            # Script build Vercel untuk Flutter Web
├── vercel.json                         # Konfigurasi output & SPA rewrite Vercel
├── .env.example                        # Template environment variables
└── SETUP_REQUIRED.md                   # Panduan setup Supabase & Google OAuth
```
