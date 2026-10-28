# Panduan Konfigurasi & Setup Warehouse App

Aplikasi ini menggunakan **Supabase** sebagai Backend & Autentikasi, **Google Sign-In Native** di Android, serta **Google Gemini AI** via Edge Function.

---

## 1. Konfigurasi Database Supabase

1. Buka dashboard Supabase di [https://supabase.com](https://supabase.com) dan pilih project Anda.
2. Buka menu **SQL Editor**.
3. Jalankan script migrasi terbaru:
   * `supabase/migrations/005_google_auth_and_profile_trigger.sql`
   *(Migrasi ini memperbarui trigger `handle_new_user()` agar otomatis membuat profil unik untuk pengguna Google OAuth dan mengunci role default ke 'PETUGAS').*

---

## 2. Menonaktifkan Konfirmasi Email (Pendaftaran Langsung Aktif)

Agar pengguna baru dapat langsung mendaftar dengan email & password tanpa harus membuka email verifikasi:
1. Di Dashboard Supabase, buka menu **Authentication** di panel samping kiri.
2. Pilih submenu **Providers**, lalu klik pada **Email**.
3. Matikan (uncheck) opsi **Confirm email**.
4. Klik tombol **Save** di pojok kanan bawah.

---

## 3. Konfigurasi Google Cloud Console (Google Sign-In Native Android)

Untuk mengaktifkan login Google native di HP Android:

### A. Konfigurasi OAuth Consent Screen
1. Buka [Google Cloud Console](https://console.cloud.google.com/).
2. Buat project baru (atau pilih project yang sudah ada).
3. Buka **APIs & Services** > **OAuth consent screen** (atau **Google Auth Platform**).
4. Pilih **External**, lalu klik **Create**.
5. Isi App Name (`Warehouse App`), User support email, dan Developer contact email. Klik **Save and Continue**.
6. Pada bagian Scopes, tambahkan `.../auth/userinfo.email` dan `.../auth/userinfo.profile`. Klik **Save and Continue**.
7. Pada Test Users (jika masih status Testing), tambahkan alamat email Google yang akan digunakan untuk pengujian di HP.

### B. Membuat Client ID Android
1. Buka **APIs & Services** > **Credentials**.
2. Klik **+ CREATE CREDENTIALS** > **OAuth client ID**.
3. Pilih Application type: **Android**.
4. Masukkan konfigurasi berikut:
   * **Name**: `Warehouse App Android`
   * **Package name**: `id.warehouse.app`
   * **SHA-1 certificate fingerprint**:
     ```
     60:0A:22:01:23:23:E2:11:8D:9C:EB:F7:75:0C:84:31:81:75:F2:DC
     ```
   * **SHA-256 certificate fingerprint** (opsional):
     ```
     39:A1:36:37:F2:F6:50:02:BA:D2:99:57:16:8D:4A:AC:38:63:7D:A3:D3:1C:83:32:50:C5:80:14:95:80:7C:43
     ```
5. Klik **Create**.

### C. Membuat Client ID Web Application (Untuk Supabase Backend)
1. Pada menu **Credentials**, klik kembali **+ CREATE CREDENTIALS** > **OAuth client ID**.
2. Pilih Application type: **Web application**.
3. Masukkan konfigurasi:
   * **Name**: `Warehouse App Web & Supabase Backend`
   * **Authorized redirect URIs**: Masukkan Callback URL dari Supabase Anda:
     ```
     https://<your-project-ref>.supabase.co/auth/v1/callback
     ```
4. Klik **Create**.
5. Catat **Client ID** (akhiran `.apps.googleusercontent.com`) dan **Client secret**.

---

## 4. Mengaktifkan Google Provider di Dashboard Supabase

1. Buka Dashboard Supabase > **Authentication** > **Providers** > **Google**.
2. Aktifkan toggle **Google enabled**.
3. Masukkan **Client ID** (dari Web application di atas).
4. Masukkan **Client Secret** (dari Web application di atas).
5. Klik **Save**.

---

## 5. Mengatur Kredensial di File `.env` Aplikasi

Di folder `D:\warehouse_app\.env`, pastikan ketiga variabel berikut terisi:

```env
SUPABASE_URL=https://<your-project-ref>.supabase.co
SUPABASE_ANON_KEY=<your-anon-publishable-key>
GOOGLE_WEB_CLIENT_ID=<web-application-client-id>.apps.googleusercontent.com
```

> **PENTING**: Masukkan Web Client ID (bukan Android Client ID) ke `GOOGLE_WEB_CLIENT_ID`. Web Client ID ini digunakan oleh Google Play Services di HP untuk menerbitkan OpenID Connect ID Token yang valid untuk Supabase.

---

## 6. Menjalankan Aplikasi di HP Android

Jalankan perintah berikut pada terminal PowerShell:

```powershell
$env:PATH = "D:\flutter\bin;D:\AndroidSDK\platform-tools;" + $env:PATH
$env:PUB_CACHE = "D:\PubCache"
$env:ANDROID_HOME = "D:\AndroidSDK"
$env:GRADLE_USER_HOME = "D:\Gradle"

# 1. Pastikan perangkat Android terdeteksi
flutter devices

# 2. Jalankan aplikasi ke perangkat
flutter run
```
