# Kurulum

Hazırlayan: Mehmet BALKAY

## Android: demoyu telefona kurma

1. GitHub'da depoyu açın, **Actions** sekmesinden son başarılı "Uygulama" çalışmasına girin.
2. Sayfanın altındaki **Artifacts** bölümünden `android-demo-apk` dosyasını indirin ve zip'i açın.
3. `app-release.apk` dosyasını telefona aktarıp dokunun.
4. Telefon sorarsa bu kaynaktan yüklemeye izin verin. Play Protect uyarısında "Yine de yükle" seçilir.

Android 7 ve üzeri gerekir. "Uygulama yüklenmedi" hatası çıkarsa önce eski demoyu kaldırın; kaldırınca o telefondaki ilerleme silinir.

Uygulama yalnızca telefona indirilmiş Türkçe sesi kullanır. Konuşma yoksa telefonun ayarlarında metin okuma bölümünden Türkçe ses paketini indirip uygulamayı yeniden açın.

## Demoda bilinmesi gerekenler

- Ebeveyn bölümü önce kilidi basılı tutmayı, sonra bir çarpma sorusunu ister.
- "Demo: tüm adaları aç" anahtarı bütün oyunları açar. Yayından önce kaldırılacaktır.
- Kayıtlar yalnızca cihazdadır. Uygulama silinirse ilerleme de silinir.

## Demo imzası

Yeni demo eskisinin üstüne ancak ikisi aynı anahtarla imzalandıysa kurulur. Kalıcı anahtar bir kez tanımlanır:

1. Anahtarı üretin (şifreyi not edin):

   ```bash
   keytool -genkeypair -keystore demo.jks -storetype PKCS12 -alias demo -keyalg RSA -keysize 2048 -validity 10000 -dname "CN=Matematik Demo"
   base64 -w0 demo.jks
   ```

2. GitHub'da **Settings > Secrets and variables > Actions** altına `DEMO_IMZA_ANAHTARI` (base64 çıktısı) ve `DEMO_IMZA_SIFRESI` (şifre) ekleyin.
3. `demo.jks` dosyasını depo dışında saklayın.

Anahtar tanımlanana kadar imza yalnızca aynı dalda ve en çok 7 gün arayla korunur; müşteriye verilen demoları aynı daldan çıkarın. Anahtar ilk tanımlandığında eski demo bir kez kaldırılıp yeniden kurulur.

## iPhone ve iPad: TestFlight

Demo iPhone'a henüz kurulamaz. Bunun için şunlar gerekir:

1. Apple geliştirici hesabında `net.balkay.matematik` kimliğiyle uygulama kaydı.
2. App Store Connect API anahtarının GitHub Secrets'a eklenmesi.
3. İş akışına imzalama ve TestFlight'a gönderme adımının eklenmesi.

## Google Play

İmza anahtarı oluşturulup `app/android/key.properties` içine yazılır (`storeFile`, `storePassword`, `keyAlias`, `keyPassword`). Dosya yoksa APK deneme anahtarıyla imzalanır ve mağazaya yüklenemez. Anahtar depoya konmaz.

## Sıradaki aşamalar

1. **Sunucu:** maths.balkay.net, ebeveyn hesabı, ilerlemenin eşitlenmesi. Android'e internet izni o zaman eklenir, Gizlilik metni de yenilenir.
2. **Pro:** App Store ve Google Play abonelikleri.
3. **Yayın:** mağaza metinleri, TestFlight ve Google Play kapalı testi.
