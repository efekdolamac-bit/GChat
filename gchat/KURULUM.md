# GChat kurulumu (Android / Play Store)

PC desteği yok: bilgisayarda kullanmak isteyenler BlueStacks gibi bir Android emülatörüne
Play Store'dan GChat'i indirir.

## Bilgisayarına bir şey kurmadan: GitHub Codespaces

Bilgisayarına Flutter kurmak istemiyorsan, bu klasörde Flutter'ı hazır getiren
`.devcontainer/devcontainer.json` dosyası var. GitHub'da bu projeyi açıp
"Code > Codespaces > Create codespace" dediğinde, tarayıcıda Flutter kurulu
bir bulut bilgisayar açılır; her şey orada, terminalden çalışır. Ayrıntılı adımlar
sohbette anlatıldı. Aşağıdaki 1-6. adımlar, o bulut terminalinde (kur.bat yerine)
komut satırıyla yapılır; `kur.bat`/`imza.bat` sadece kendi bilgisayarına Flutter
kurarsan işe yarar.

## 1. Bir kere kurulacaklar (kendi bilgisayarına Flutter kuracaksan)
- Flutter: https://docs.flutter.dev/get-started/install/windows
- Android Studio (Android SDK için)
- Node.js (https://nodejs.org), sonra: `npm install -g firebase-tools`

## 2. Firebase
https://console.firebase.google.com adresinde proje aç:
- Authentication > Sign-in method > **Google**'ı etkinleştir
- Firestore Database oluştur, Rules sekmesine `firestore.rules` içeriğini yapıştır

## 3. Derleme
`kur.bat` dosyasını çalıştır. İlk açılışta Firebase'e giriş ister ve `lib/firebase_options.dart` dosyasını üretir.
- **1 - APK:** telefonda veya BlueStacks'te denemek için (`cikti\GChat.apk`)
- **2 - AAB:** Play Store'a yüklenecek dosya (`cikti\GChat.aab`), önce 4. adımı yap

## 4. İmza (Play Store için zorunlu, bir kere)
1. `imza.bat` çalıştır. `android\upload-keystore.jks` ve `android\key.properties` oluşur.
   **Bu dosyayı ve şifreyi yedekle.** Kaybedersen uygulamayı güncelleyemezsin.
2. `android\app\build.gradle.kts` dosyasını aç (eski şablonda `build.gradle`) ve şunları ekle.

   Dosyanın en üstüne (kts için):
   ```kotlin
   import java.util.Properties
   import java.io.FileInputStream

   val keyProps = Properties().apply {
       val f = rootProject.file("key.properties")
       if (f.exists()) load(FileInputStream(f))
   }
   ```
   `android { ... }` bloğunun içine, `buildTypes`'ın hemen üstüne:
   ```kotlin
   signingConfigs {
       create("release") {
           keyAlias = keyProps["keyAlias"] as String
           keyPassword = keyProps["keyPassword"] as String
           storeFile = file(keyProps["storeFile"] as String)
           storePassword = keyProps["storePassword"] as String
       }
   }
   ```
   `buildTypes { release { ... } }` içindeki `signingConfig = signingConfigs.getByName("debug")`
   satırını şununla değiştir:
   ```kotlin
   signingConfig = signingConfigs.getByName("release")
   ```
3. Bu dosyalar `.gitignore`'a eklenmeli (GitHub'a koyarsan): `key.properties`, `*.jks`

## 5. Google girişi için SHA-1
- Kendi anahtarının SHA-1'i: `cd android` sonra `gradlew signingReport`, "release" değişkenindeki SHA1'i
  Firebase > Proje ayarları > Android uygulaması'na ekle. Sonra `flutterfire configure`'ı tekrar çalıştır.
- Play Store'a yükledikten sonra Play Console > Uygulama bütünlüğü (App integrity) sayfasındaki
  **"App signing key" SHA-1**'ini de aynı yere ekle. Bunu yapmazsan Play'den inen sürümde Google girişi çalışmaz.

## 6. Play Console
- Geliştirici hesabı aç (tek seferlik ücret var), yeni uygulama oluştur, `GChat.aab`'yi yükle.
- Gizlilik politikası linki ve "Veri güvenliği" formu gerekir (uygulama e-posta ve mesaj saklıyor, bunu yaz).
- Paket adı (varsayılan `com.gchat.gchat`) mağazada benzersiz olmalı. Başkası almışsa `kur.bat`
  ilk çalışmadan önce `--org` kısmını değiştir. Yayınladıktan sonra paket adı değişmez.
- Yeni kişisel hesaplarda yayından önce zorunlu test süreci olabilir, güncel şartlara Play Console'dan bak.
