@echo off
cd /d "%~dp0"
title GChat imza anahtari
if exist android\key.properties (
  echo Imza anahtari zaten var: android\upload-keystore.jks
  echo Bu dosyayi ve sifreni KAYBETME, yedekle. Kaybedersen uygulamayi guncelleyemezsin.
  pause
  exit /b
)
where keytool >nul 2>nul
if errorlevel 1 (
  echo [!] keytool bulunamadi. Android Studio'nun JDK'si PATH'te degil.
  echo     Android Studio'yu ac, Tools ^> SDK Manager'dan kontrol et ya da su yolu dene:
  echo     "%ProgramFiles%\Android\Android Studio\jbr\bin\keytool.exe"
  pause
  exit /b 1
)
set "sifre="
set /p sifre=Bir sifre belirle (en az 6 karakter, bosluk ve ozel karakter kullanma): 
keytool -genkeypair -v -keystore android\upload-keystore.jks -storetype JKS -keyalg RSA -keysize 2048 -validity 10000 -alias upload -storepass %sifre% -keypass %sifre%
if errorlevel 1 (
  echo [!] Anahtar olusmadi.
  pause
  exit /b 1
)
(
  echo storePassword=%sifre%
  echo keyPassword=%sifre%
  echo keyAlias=upload
  echo storeFile=../upload-keystore.jks
) > android\key.properties
echo.
echo Hazir. Simdi KURULUM.md'deki "build.gradle'a ekle" adimini yap.
echo ONEMLI: android\upload-keystore.jks ve sifreni yedekle, kimseyle paylasma.
pause
