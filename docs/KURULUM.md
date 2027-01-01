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
- İlerleme cihazdadır. Uygulama silinirse, ebeveyn hesabıyla yedeklenmemişse o da silinir.
- Sunucu yayında değilse oyunlar yine çalışır; kullanım kayıtları cihazda bekler, hesap işlemleri bağlantı hatası verir.

## Hatırlatmalar

Hatırlatmaları telefonun kendisi kurar; bildirim sunucusu ve Apple push anahtarı gerekmez.

- İlk turdan sonra karakter sorar, ebeveyn kapısından geçilince telefon izin ister. Ebeveyn bölümünden de açılır.
- Başlangıçta günde 3 kezdir. Ebeveyn 1-4 arasında seçer, saatleri değiştirir ya da kapatır.
- Hafta içi 15.30-19.30, hafta sonu 09.00-19.30 dışında hatırlatma kurulmaz.
- Çocuk o gün oynadıysa ya da süresi dolduysa günün kalanı iptal edilir.
- Takvim iki haftalıktır ve uygulama her açılıp kapanınca yenilenir. İki hafta hiç açılmazsa hatırlatma durur.
- Metinler `app/assets/bildirimler.json` içindedir, `app/arac/bildirimler.py` üretir. Sunucunun `/ayar` yanıtındaki metinler aynı kodlu olanın yerini alır.

Android pil tasarrufu yüzünden hatırlatmayı geciktirebilir. Bazı Xiaomi, Oppo ve Huawei telefonlarda uygulamaya "otomatik başlatma" izni de gerekir.

## Gizlilik ve mağaza yanıtları

| Veri | Ne zaman gider | Apple'daki karşılığı |
|---|---|---|
| Rastgele kurulum numarası, işletim sistemi ana sürümü, telefon/tablet ayrımı, uygulama sürümü | "Kullanım bilgisi gönder" açıkken | User ID |
| Açılış, süre, açılan sayfa, oynanan oyun ve sonucu, hatırlatma izni | "Kullanım bilgisi gönder" açıkken | Product Interaction, Gameplay Content |
| Ebeveynin e-postası | Hesap açılırsa | Email Address |
| Çocukların takma adları ve ilerlemesi | Ebeveyn yedeklemeyi başlatırsa | Name, Gameplay Content |

App Store Connect'te hepsi için "Linked to the user: Yes", "Tracking: No" seçilir; amaçlar `app/ios/Runner/PrivacyInfo.xcprivacy` dosyasındakiyle aynıdır. Google Play'de "veriler aktarımda şifrelenir" ve "silme istenebilir" işaretlenir.

"Kullanım bilgisi gönder" kapatılınca cihazdaki kuyruk silinir ve sunucudan kayıtların silinmesi istenir; o anda internet yoksa bu istek yinelenmez, kayıtlar saklama süresi sonunda silinir. Hesap uygulamadan silinebilir.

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

1. **Pro:** App Store ve Google Play abonelikleri.
2. **Yayın:** mağaza metinleri, TestFlight ve Google Play kapalı testi.
