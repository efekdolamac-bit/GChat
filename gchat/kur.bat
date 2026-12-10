@echo off
if "%~1"=="acik" goto basla
cmd /k ""%~f0" acik"
exit /b
:basla
title GChat
cd /d "%~dp0"
if not exist pubspec.yaml goto zipten
where flutter >nul 2>nul
if errorlevel 1 goto noflutter
if not exist android (
  echo Ilk calistirma: Android dosyalari hazirlaniyor...
  call flutter create --org com.gchat --project-name gchat --platforms=android .
)
if not exist lib\firebase_options.dart call :firebase
if not exist lib\firebase_options.dart goto hata
call flutter pub get >nul
if not exist cikti mkdir cikti

:menu
cls
echo ==========================================
echo                  GChat
echo ==========================================
echo   1 - APK  (telefona veya BlueStacks'e kur, test icin)
echo   2 - AAB  (Play Store'a yuklenecek dosya)
echo   0 - Cikis
echo.
set "sec="
set /p sec=Numarayi yaz ve Enter'a bas: 
if "%sec%"=="1" goto sec1
if "%sec%"=="2" goto sec2
if "%sec%"=="0" exit
goto menu

:sec1
call :ayar
echo APK derleniyor, ilk seferde 5-10 dakika surebilir...
call flutter build apk --release
if errorlevel 1 goto hata
copy /y "build\app\outputs\flutter-apk\app-release.apk" "cikti\GChat.apk" >nul
echo Hazir: cikti\GChat.apk
set "usb="
set /p usb=Telefon USB ile bagli mi? Simdi yukleyeyim mi? (E/H) 
if /i "%usb%"=="E" call flutter install --release
start "" explorer "cikti"
pause
goto menu

:sec2
if not exist android\key.properties goto imzayok
call :ayar
echo AAB derleniyor...
call flutter build appbundle --release
if errorlevel 1 goto hata
copy /y "build\app\outputs\bundle\release\app-release.aab" "cikti\GChat.aab" >nul
echo Hazir: cikti\GChat.aab  (Play Console'a bunu yukle)
start "" explorer "cikti"
pause
goto menu

:imzayok
echo.
echo [!] Play Store icin once imza anahtari gerekli. KURULUM.md "Imza" bolumune bak.
echo     Kisaca: imza.bat dosyasini calistir, sonra build.gradle'a KURULUM.md'deki satirlari ekle.
pause
goto menu

:ayar
powershell -NoProfile -Command "Get-ChildItem android\app\build.gradle* | ForEach-Object { (Get-Content $_) -replace 'minSdk(Version)?\s*=?\s*flutter\.minSdkVersion','minSdk = 23' | Set-Content $_ }"
exit /b 0

:firebase
echo Firebase baglantisi kuruluyor (sadece ilk sefer)...
where firebase >nul 2>nul
if errorlevel 1 (
  echo [!] Once Node.js kur: https://nodejs.org  sonra sunu calistir:  npm install -g firebase-tools
  pause
  exit /b 1
)
call firebase login
call dart pub global activate flutterfire_cli
call dart pub global run flutterfire_cli:flutterfire configure --platforms=android
exit /b 0

:zipten
echo [!] Once zip dosyasina sag tikla, "Tumunu ayikla" de, sonra cikan klasorden kur.bat'i ac.
pause
exit /b

:noflutter
echo [!] Flutter bulunamadi: https://docs.flutter.dev/get-started/install/windows
echo     Android Studio de gerekli (Android SDK icin).
pause
exit /b

:hata
echo.
echo [!] Bir hata olustu. Yukaridaki kirmizi yazilari kopyalayip Claude'a gonder.
pause
goto menu
