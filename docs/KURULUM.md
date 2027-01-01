# Kurulum

Hazırlayan: Mehmet BALKAY

## Android: demoyu telefona kurma

1. GitHub'da depoyu açın, **Actions** sekmesinden son başarılı "Uygulama" çalışmasına girin.
2. Sayfanın altındaki **Artifacts** bölümünden `android-demo-apk` dosyasını indirin ve zip'i açın.
3. `app-release.apk` dosyasını telefona aktarıp dokunun.
4. Telefon sorarsa bu kaynaktan yüklemeye izin verin. Play Protect uyarısında "Yine de yükle" seçilir.

Android 7 ve üzeri gerekir. "Uygulama yüklenmedi" hatası çıkarsa önce eski demoyu kaldırın; kaldırınca o telefondaki ilerleme silinir.

Türkçe ses gelmiyorsa telefonun ayarlarında metin okuma bölümünden Türkçe ses paketini indirin.

## Demoda bilinmesi gerekenler

- Ebeveyn bölümü önce kilidi basılı tutmayı, sonra bir çarpma sorusunu ister.
- "Demo: tüm adaları aç" anahtarı bütün oyunları açar. Yayından önce kaldırılacaktır.
- Kayıtlar yalnızca cihazdadır. Uygulama silinirse ilerleme de silinir.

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
