# App Privacy yanıtları

Hazırlayan: Mehmet BALKAY

App Store Connect > Uygulama > **Uygulama Gizliliği**. Apple bu bölümü API'ye kapalı tutar; aşağıdakiler elle girilir.
Yanıtlar sunucuya bağlı sürüm içindir (kullanım bilgisi, isteğe bağlı ebeveyn hesabı, yedek).

- Aynı türler `app/ios/Runner/PrivacyInfo.xcprivacy` içinde de yazılıdır; biri değişirse öteki de değişir.
- Gizlilik politikası adresi: `https://maths.balkay.net/gizlilik`
- **Bu uygulamadan veri topluyor musunuz?** Evet

## İşaretlenecek veri türleri

Hepsinde **izleme (tracking) için kullanılıyor mu: Hayır**.

| Veri türü | Ne | Amaç | Kimliğe bağlı mı |
|---|---|---|---|
| Contact Info > **Email Address** | Ebeveynin hesap e-postası (isteğe bağlı) | App Functionality | Evet |
| Contact Info > **Name** | Yedekteki takma ad; gerçek ad yazılmış olabilir | App Functionality | Evet |
| User Content > **Gameplay Content** | Yedeklenen ilerleme, yıldız, çıkartma | App Functionality | Evet |
| Identifiers > **User ID** | Ebeveyn hesabının numarası | App Functionality | Evet |
| Identifiers > **Device ID** | Uygulamanın ürettiği rastgele kurulum numarası | App Functionality, Analytics | Evet |
| Usage Data > **Product Interaction** | Açılış, oturum süresi, oynanan oyun, açılan ekran | Analytics | Evet |
| Diagnostics > **Other Diagnostic Data** | İşletim sisteminin ana sürümü, uygulama sürümü, telefon ya da tablet | Analytics | Evet |

Öteki bütün türler **işaretlenmez**: konum, kişiler, fotoğraf, ses, arama geçmişi, satın alma geçmişi, sağlık, ödeme, reklam verisi, çökme kaydı.

## Neden "kimliğe bağlı"

Hesap açmadan oynayan ailede kullanım bilgisi yalnızca rastgele numaraya bağlıdır. Ebeveyn hesap açınca kurulum hesaba
bağlanır ve sonraki kayıtlar e-postayla ilişkilendirilebilir. Apple tek yanıt istediği için geniş olanı doğrudur.

## Neden "izleme yok"

Veri yalnızca kendi sunucumuza gider. Reklam kimliği okunmaz, üçüncü taraf kitaplık yoktur, başka şirketin verisiyle
eşleştirme ve veri satışı yoktur. Uygulama izleme izni (ATT) istemez.

## Yanıtların dayandığı davranış

Biri değişirse bu belge ve App Store Connect birlikte güncellenir.

- Kullanım kaydında takma ad yoktur. Takma ad yalnızca ebeveynin açtığı yedekte, şifreli saklanır. Şifrenin anahtarı
  sunucuda olduğu için Apple'a göre yine "toplanan" veridir.
- Kurulum numarası reklam ya da cihaz numarası değildir; uygulama silinince biter.
- Uygulama kayıtlarında IP adresi saklanmaz. Yalnızca yönetim panelinin işlem günlüğünde bulunur (yöneticiler ve panele
  girmeyi deneyenler; başarısız denemeler 30 gün).
- Abonelik satın alması App Store'da kalır ve cihazda denetlenir; sunucumuza gönderilmez.
- Ham kayıtlar 13 ay sonra silinir ya da toplu sayılara çevrilir.
- Ebeveyn, kullanım bilgisini ebeveyn bölümünden kapatır; hesabı ve bütün verisini uygulamadan siler.
- Hesap ebeveyne aittir ve ebeveyn kapısının ardında açılır.
