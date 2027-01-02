# Kurulum

Hazırlayan: Mehmet BALKAY

## Android: demoyu telefona kurma

1. GitHub'da depoyu açın, **Actions** sekmesinden son başarılı "Uygulama" çalışmasına girin.
2. Sayfanın altındaki **Artifacts** bölümünden `android-demo-apk` dosyasını indirin ve zip'i açın.
3. `app-release.apk` dosyasını telefona aktarıp dokunun.
4. Telefon sorarsa bu kaynaktan yüklemeye izin verin. Play Protect uyarısında "Yine de yükle" seçilir.

Android 7 ve üzeri gerekir. "Uygulama yüklenmedi" hatası çıkarsa önce eski demoyu kaldırın; kaldırınca o telefondaki ilerleme silinir.

Elif Öğretmen’in kayıtları uygulamanın içindedir, internet gerekmez. Konuşma yoksa telefonun medya ses düzeyini ve ebeveyn bölümündeki “Ses ve seslendirme” anahtarını denetleyin.

## Demoda bilinmesi gerekenler

- Ebeveyn bölümü önce kilidi basılı tutmayı, sonra bir çarpma sorusunu ister.
- "Demo: tüm adaları aç" anahtarı bütün oyunları açar. Mağaza sürümünde yoktur ([MAGAZA.md](MAGAZA.md)).
- İlerleme cihazdadır. Uygulama silinirse, ebeveyn hesabıyla yedeklenmemişse o da silinir.
- Sunucu yayında değilse oyunlar yine çalışır; kullanım kayıtları cihazda bekler, hesap işlemleri bağlantı hatası verir.

## Hatırlatmalar

Hatırlatmaları telefonun kendisi kurar; bildirim sunucusu ve Apple push anahtarı gerekmez.

- İlk turdan sonra karakter sorar, ebeveyn kapısından geçilince telefon izin ister. Ebeveyn bölümünden de açılır.
- Başlangıçta günde 3 kezdir. Ebeveyn 1-4 arasında seçer, saatleri değiştirir ya da kapatır.
- Hafta içi 15.30-19.30, hafta sonu 09.00-19.30 dışında hatırlatma kurulmaz.
- Çocuk o gün oynadıysa ya da süresi dolduysa günün kalanı iptal edilir.
- Takvim iki haftalıktır ve uygulama her açılıp kapanınca yenilenir. İki hafta hiç açılmazsa hatırlatma durur.
- Metinler `app/assets/bildirimler.json` içindedir, `app/arac/bildirimler.py` üretir. Aynı metinler yönetim panelinde de durur (`sunucu/database/bildirimler.json`); orada değiştirilen ya da kapatılan metin uygulamanın sonraki açılışında geçerli olur. Panelde 30'dan az metin ya da 8'den az bulmaca açık kalırsa uygulama kendi metinlerini de kullanır.

Android pil tasarrufu yüzünden hatırlatmayı geciktirebilir. Telefon kapalıyken zamanı geçen hatırlatma, telefon açılınca gösterilmez. Bazı Xiaomi, Oppo ve Huawei telefonlarda uygulamaya "otomatik başlatma" izni de gerekir.

## Gizlilik ve mağaza yanıtları

| Veri | Ne zaman gider |
|---|---|
| Rastgele kurulum numarası, işletim sistemi ana sürümü, telefon/tablet ayrımı, uygulama sürümü | "Kullanım bilgisi gönder" açıkken |
| Açılış, süre, açılan sayfa, oynanan oyun ve sonucu, hatırlatma izni | "Kullanım bilgisi gönder" açıkken |
| Ebeveynin e-postası | Hesap açılırsa |
| Çocukların takma adları ve ilerlemesi | Ebeveyn yedeklemeyi başlatırsa |

Mağaza formlarındaki karşılıkları: [APP-PRIVACY.md](APP-PRIVACY.md) (App Store; `app/ios/Runner/PrivacyInfo.xcprivacy` ile aynı olmalı) ve [GOOGLE-PLAY.md](GOOGLE-PLAY.md).

"Kullanım bilgisi gönder" kapatılınca cihazdaki kuyruk silinir ve sunucudan kayıtların silinmesi istenir; o anda internet yoksa istek cihazda bekler (kartta yazar) ve sonraki açılışlarda yinelenir. Uygulama o arada kaldırılırsa kayıtlar saklama süresi sonunda silinir. Hesap uygulamadan silinebilir.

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

[TESTFLIGHT.md](TESTFLIGHT.md). Mağaza sayfası: [MAGAZA.md](MAGAZA.md).

## Google Play

İmza anahtarı oluşturulup `app/android/key.properties` içine yazılır (`storeFile`, `storePassword`, `keyAlias`, `keyPassword`). Dosya yoksa APK deneme anahtarıyla imzalanır ve mağazaya yüklenemez. Anahtar depoya konmaz.

## Sıradaki aşamalar

1. **Pro:** App Store ve Google Play abonelikleri.
2. **Yayın:** App Store ve Google Play incelemesi ([MAGAZA.md](MAGAZA.md)).
