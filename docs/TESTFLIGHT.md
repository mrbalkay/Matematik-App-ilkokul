# iPhone'da deneme: TestFlight

Hazırlayan: Mehmet BALKAY

Mac gerekmez; derleme ve yükleme GitHub'da yapılır. Aşağıdaki iki adım bir kez yapılır.

## 1. Apple anahtarlarını GitHub'a girin

Depo > **Settings > Secrets and variables > Actions > New repository secret**. Diğer uygulamalarınızda
kullandığınız anahtar burada da geçerlidir (erişimi **Admin** olmalı).

| Secret | Nereden |
|---|---|
| `APPLE_TEAM_ID` | developer.apple.com/account > Membership details > Team ID |
| `ASC_ISSUER_ID` | App Store Connect > Kullanıcılar ve Erişim > Entegrasyonlar > App Store Connect API |
| `ASC_KEY_ID` | Aynı sayfada anahtarın satırı |
| `ASC_KEY_P8` | İndirdiğiniz `.p8` dosyasının tüm içeriği |

`.p8` yalnızca bir kez indirilebilir. Elinizde yoksa aynı sayfada yeni bir Admin anahtarı oluşturun.
Dördünü `AD=değer` satırlarıyla tek bir `APPLE_DEVELOPER` secret'ına da yazabilirsiniz.
İsteğe bağlı `TESTER_EMAIL`: davet edilecek App Store Connect kullanıcısı. Boşsa hesap sahibi davet edilir.

## 2. Uygulama kaydını açın

Apple bu adımı yalnızca elle yaptırıyor.

1. developer.apple.com/account/resources/identifiers/add/bundleId > App > Explicit `net.balkay.matematik` > Register.
   (Anahtarlar girildikten sonra akış bir kez çalıştıysa bu kayıt zaten açılmıştır.)
2. appstoreconnect.apple.com > Uygulamalar > **+** > Yeni Uygulama: iOS, ad `Maths: Matematik Maceram`. Kayıt 01.01.2027'de açıldı (Apple ID 6855209990); yeniden
   açmak gerekmez. Dil Türkçe, paket kimliği `net.balkay.matematik`, SKU `matematik`.

## Gönderim

`app/pubspec.yaml` içindeki sürüm değişip gönderilince akış kendiliğinden çalışır: testler, imzalı derleme,
yükleme, test grubu. Apple'ın işlemesi genelde 10-30 dakika sürer. Sonra iPhone'da **TestFlight** uygulamasında görünür.

Yükleme bitince "Mağaza" akışı kendiliğinden çalışır, App Store Connect'in öteki alanlarını ve "Neler denenecek" yazısını
doldurur: [MAGAZA.md](MAGAZA.md). App Store'a gönderilecek sürüm ayrı derlenir; aynı belgede "Mağaza incelemesinden önce".
