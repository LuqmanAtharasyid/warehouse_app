@echo off
:: Script install APK ke device Android yang terhubung
:: Jalankan dengan: scripts\install_to_device.bat

setlocal

set FLUTTER=D:\flutter\bin\flutter.bat
set ADB=D:\AndroidSDK\platform-tools\adb.exe
set APK=%~dp0..\build\app\outputs\flutter-apk\app-debug.apk

echo ============================================
echo  Warehouse App - Install ke Perangkat
echo ============================================
echo.

:: Cek device
echo [1/3] Mencari perangkat Android...
"%ADB%" devices
echo.

:: Build APK jika belum ada
if not exist "%APK%" (
    echo [2/3] APK belum ada. Membangun APK debug...
    "%FLUTTER%" build apk --debug
    if errorlevel 1 (
        echo ERROR: Build gagal!
        pause
        exit /b 1
    )
) else (
    echo [2/3] APK ditemukan: %APK%
)

:: Install
echo [3/3] Menginstall APK ke perangkat...
"%ADB%" install -r "%APK%"

if errorlevel 1 (
    echo ERROR: Install gagal! Pastikan:
    echo   - HP tersambung via USB
    echo   - USB Debugging aktif di HP
    echo   - HP dipercaya (authorize) di komputer ini
) else (
    echo.
    echo SUCCESS: Aplikasi berhasil diinstall!
    echo Buka 'Aplikasi Gudang' di HP Anda.
    echo.
    echo Akun demo:
    echo   ADMIN : admin@warehouse.com / password123
    echo   PETUGAS : petugas@warehouse.com / password123
)

pause
