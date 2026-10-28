@echo off
:: Script run langsung ke device Android
:: Pastikan HP TECNO CM7 tersambung USB sebelum menjalankan

setlocal

set FLUTTER=D:\flutter\bin\flutter.bat
set ADB=D:\AndroidSDK\platform-tools\adb.exe
set GRADLE_USER_HOME=D:\Gradle
set PUB_CACHE=D:\PubCache
set ANDROID_HOME=D:\AndroidSDK

echo ============================================
echo  Warehouse App - Run di Perangkat Android
echo ============================================
echo.

echo Mencari perangkat...
"%ADB%" devices
echo.

echo Menjalankan aplikasi...
"%FLUTTER%" run --pub

pause
