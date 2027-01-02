# Google Play yanıtları

Hazırlayan: Mehmet BALKAY

Play Console'daki formlar elle doldurulur. Metin ve görseller `app/magaza/play/` içindedir.

## Mağaza girişi

| Alan | Dosya |
|---|---|
| Uygulama adı, kısa açıklama, tam açıklama | `tr/ad.txt`, `tr/kisa_aciklama.txt`, `tr/aciklama.txt` |
| Uygulama simgesi (512 x 512) | `simge.png` |
| Öne çıkan görsel (1024 x 500) | `one-cikan.png` |
| Telefon ekran görüntüleri (1080 x 1920) | `telefon/` |
| 7 ve 10 inç tablet ekran görüntüleri (1440 x 2560) | `tablet/` |

Uygulama türü: **Uygulama**, kategori: **Eğitim**. Web sitesi `https://maths.balkay.net`, destek sayfası
`https://maths.balkay.net/destek`, gizlilik politikası `https://maths.balkay.net/gizlilik`. İletişim e-postası zorunludur ve
herkese görünür; Play Console'da siz girersiniz.

## Veri güvenliği

- Gerekli veri türlerini topluyor ya da paylaşıyor mu: **Evet**
- Aktarımda şifreleme: **Evet** (yalnızca HTTPS)
- Kullanıcı verilerinin silinmesini isteyebilir mi: **Evet**. Uygulamada ebeveyn bölümünden hesap silme
- Hesap oluşturma: **e-posta ve şifre**. Hesap silme adresi: `https://maths.balkay.net/hesap-silme`

Hiçbir veri **paylaşılmaz**. Hiçbiri geçici (ephemeral) işlenmez. Toplananların hepsi **isteğe bağlıdır**: hesap açmak
zorunlu değildir, kullanım bilgisi ebeveyn bölümünden kapatılır.

| Veri türü | Ne | Amaç |
|---|---|---|
| Kişisel bilgiler > **E-posta adresi** | Ebeveyn hesabı | Hesap yönetimi, uygulama işlevi |
| Kişisel bilgiler > **Ad** | Yedekteki takma ad | Uygulama işlevi |
| Kişisel bilgiler > **Kullanıcı kimlikleri** | Hesap numarası | Hesap yönetimi, uygulama işlevi |
| Uygulama etkinliği > **Uygulama etkileşimleri** | Açılış, oturum, oynanan oyun, açılan ekran | Analiz |
| Uygulama etkinliği > **Diğer işlemler** | Yedeklenen oyun ilerlemesi | Uygulama işlevi |
| Uygulama bilgileri ve performansı > **Diğer uygulama performansı verileri** | Android ana sürümü, uygulama sürümü, telefon ya da tablet | Analiz |
| Cihaz kimlikleri > **Cihaz veya diğer kimlikler** | Rastgele kurulum numarası | Analiz, uygulama işlevi |

Google, uygulamanın ürettiği kurulum numarasını da bu son türde sayar; reklam kimliği değildir.

## Uygulama içeriği

| Form | Yanıt |
|---|---|
| Hedef yaş grubu | **6-8** ve **9-12** |
| Çocukların ilgisini çeker mi | Evet, çocuklar için tasarlandı |
| Aileler politikası | Uyuyor; rozet için onay verilebilir |
| Reklam | Yok |
| Reklam kimliği | Kullanılmıyor; bildirimde `AD_ID` izni olmamalı |
| Uygulama erişimi | Bütün işlevler girişsiz kullanılır. Hesap isteğe bağlıdır ve ebeveyn bölümündedir |
| İçerik derecelendirmesi (IARC) | Şiddet, korku, cinsellik, küfür, madde, kumar: hayır. Kullanıcılar birbiriyle iletişim kuramaz, konum paylaşılmaz. Uygulama içi satın alma: **var** (abonelik) |
| Haber, sağlık, finans, devlet uygulaması | Hayır |

## Abonelikler

Kimlikler App Store ile aynıdır ve değiştirilemez: `matematik_uyelik_haftalik`, `matematik_uyelik_aylik`, `matematik_uyelik_yillik`.
Her birinin kendiliğinden yenilenen tek bir temel planı vardır. Ödeme ve doğrulama mağazadadır; satın alma bilgisi
sunucumuza gitmez, bu yüzden veri güvenliği formunda "satın alma geçmişi" işaretlenmez.

Mağaza paketi: `magaza-v*` etiketi gönderilince **Android → Google Play** akışı imzalı AAB üretir.
