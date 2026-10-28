# WAREHOUSE APP - PROJECT CONTEXT

## Tujuan

Membangun prototipe aplikasi gudang berbasis mobile untuk:

- pencatatan stok masuk
- pencatatan stok keluar
- pengelolaan lokasi barang
- data barang
- riwayat transaksi
- dashboard
- autentikasi
- AI Assistant

## Platform

Android Mobile

## Teknologi

- Flutter + Dart
- Supabase PostgreSQL
- Supabase Auth
- Google OAuth
- Supabase Edge Functions
- Gemini API
- GitHub
- Vercel untuk website authentication bila diperlukan

## Arsitektur

Flutter
↓
Supabase Auth
↓
Supabase PostgreSQL

Flutter
↓
Supabase Edge Function
↓
Gemini API

Google OAuth
↓
Supabase Auth
↓
Flutter

## Fitur

1. Login
2. Register
3. Logout
4. Dashboard
5. Barang
6. Lokasi
7. Stok Masuk
8. Stok Keluar
9. Riwayat Transaksi
10. AI Assistant
11. Profile

## Database

Rencana tabel:

- profiles
- barang
- lokasi
- stok_transaksi

Relasi:
barang → stok_transaksi
lokasi → stok_transaksi
profiles → stok_transaksi

## Aturan Stok

Stok tidak diedit secara manual.

Stok dihitung berdasarkan transaksi:

stok = total masuk - total keluar

Stok keluar tidak boleh melebihi stok tersedia.

## AI

Gemini hanya digunakan sebagai AI Assistant.

Gemini bukan sumber utama data.

Database Supabase adalah sumber kebenaran.

AI terutama digunakan untuk:

- mencari informasi stok
- mencari lokasi barang
- mengetahui barang yang stoknya menipis
- melihat ringkasan kondisi gudang

AI tidak boleh mengubah database secara langsung pada tahap prototype.

Arsitektur:

Flutter
→ Edge Function
→ Gemini
→ Supabase bila diperlukan
→ response ke Flutter

Gemini API key tidak boleh ditanam langsung di aplikasi Flutter.

## Environment

WAJIB menggunakan drive D:

Flutter SDK:
D:\flutter

Android SDK:
D:\AndroidSDK

Gradle:
D:\Gradle

Pub Cache:
D:\PubCache

Project:
D:\warehouse_app

Jangan memindahkan development cache ke C: karena ruang C terbatas.

## Kondisi Saat Ini

✅ Flutter sudah terinstall
✅ Android SDK sudah terinstall (D:\AndroidSDK)
✅ Gradle cache (D:\Gradle), Pub cache (D:\PubCache)
✅ flutter analyze → No issues found
✅ flutter test → 6/6 passed
✅ APK debug selesai di-build
✅ Aplikasi berhasil di-install dan diuji coba langsung di HP TECNO CM7 (Android 16)

## Implementasi Yang Sudah Selesai

### Core & Config
✅ main.dart, app_colors.dart, app_theme.dart (Material 3), app_config.dart, formatters.dart

### Database & Backend
✅ supabase/migrations/001_initial_schema.sql (PostgreSQL + RLS)
✅ supabase/seed.sql (8 barang, 5 lokasi, 19 transaksi demo)
✅ supabase/functions/warehouse-ai/index.ts (Edge Function Gemini)
✅ .env.example, SETUP_REQUIRED.md

### Models, Services, Repository, Providers
✅ 5 model files, supabase_service, ai_service, warehouse_repository
✅ auth_provider, warehouse_provider, ai_provider

### Screens (17 layar lengkap)
✅ Splash, Login, Register, Dashboard
✅ Barang (list, form, detail)
✅ Lokasi (list, form, detail)
✅ Stok Masuk, Stok Keluar, Transaksi Form
✅ Riwayat (list, detail)
✅ AI Assistant, Profile

### Tests
✅ 5 unit tests business logic + 1 smoke test widget

## Aturan Kerja Agent

- Gunakan D:\warehouse_app
- Jangan membuat project baru
- Jangan merusak konfigurasi Flutter yang sudah berjalan
- Jangan mengarang API key
- Jangan memasukkan secret ke source code
- Kerjakan fitur sampai benar-benar berjalan
- Setelah perubahan, jalankan analyze/test/build bila relevan
- Jika ada error, perbaiki dan test kembali

## Langkah Selanjutnya

1. ✅ Build APK debug
2. ✅ Install APK ke HP (adb install) dan smoke test (Selesai pada HP TECNO CM7)
3. 🔄 Setup kredensial Supabase nyata (isi .env):
   - Integrasi kode Supabase selesai (Barang, Lokasi, Stok Transaksi, Profile, Auth).
   - Mock data auth/bypass dihapus secara penuh.
   - Menunggu pembaruan SUPABASE_ANON_KEY dengan JWT anon key (`eyJhbGciOi...`) dari Project Settings > API.
4. Deploy Edge Function ke Supabase
5. Test end-to-end dengan backend nyata

## Catatan Teknis

- App berjalan dalam mode LOCAL jika .env kosong (seed data in-memory)
- Stok = total MASUK - total KELUAR (tidak bisa edit manual)
- Gemini API key hanya di Edge Function Supabase, tidak di Flutter client
- flutter run -d windows gagal (Developer Mode belum aktif)
- Target: Android device (HP TECNO CM7 atau emulator)
