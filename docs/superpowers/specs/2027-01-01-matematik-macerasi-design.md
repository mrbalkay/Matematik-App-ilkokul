# Matematik macerası: tasarım

Tarih: 2027-01-01 · Hazırlayan: Mehmet BALKAY

## Amaç

İlkokul çocuklarına matematiği oyunla öğreten, renkli ve hareketli bir uygulama. Tek koddan iOS ve Android çıkar; sunucusu maths.balkay.net olur. Uygulamanın adı henüz kesinleşmedi, "Matematik Macerası" geçici addır.

## Onaylananlar

- **Yapı:** macera haritası. Her sınıf bir dünya, konular sırayla açılan adalar.
- **Görünüm:** onaylanan 12 ekran. Maskot Mırnav, bir Van kedisi.
- **Ek istek:** kediler, köpekler, diğer karakterler ve nesneler daha hareketli ve etkileşimli olsun.
- **Oyunlar:** balon patlatma, meyve sayma, sayı treni, çarpım roketi, pizza kesirleri, simit dükkânı.
- **Öğrenme:** sorular başarıya göre kolaylaşır ya da zorlaşır. Yanlışta ceza yok, ipucu var. Yönergeler Türkçe seslendirilir.
- **Ödül:** yıldız, çıkartma, giydirilebilen maskot.
- **Ebeveyn:** ilerleme, zorlanılan konular, günlük süre sınırı.
- **Hesap:** ebeveyn açar. Çocuk için yalnızca takma ad, karakter ve sınıf tutulur. Hesapsız ve internetsiz oynanır.
- **Ücretsiz:** her sınıfın ilk adası, reklamsız.
- **Pro:** tüm adalar, 4 çocuk profili, ayrıntılı rapor. Aylık ve yıllık; bir abonelik aileyi kapsar.

## Hareket ve etkileşim

- Karakterler durağan resim değil, parçalı çizimdir: nefes alır, göz kırpar, kulak ve kuyruk oynatır, parmağı gözleriyle izler.
- Dokununca tepki verirler. Doğru cevapta sevinir, yanlışta düşünür, uzun süre dokunulmazsa uykuya dalarlar.
- Karakter kadrosu: kedi Mırnav, köpek Karabaş ve yardımcı hayvanlar.
- Nesneler dokunmaya fiziksel yanıt verir: balon patlar, elma sepete düşer, vagon sürüklenir, roket yakıt alıp kalkar, dilim tabağa taşınır, para tezgâha konur.
- Cihazın "hareketi azalt" ayarı açıksa sürekli hareketler durur, oyun oynanabilir kalır.

## Hedef dışı ve kaçınılacaklar

- Reklam, sohbet, çocuktan kişisel veri, üçüncü taraf analiz.
- Can kaybı, geri sayım baskısı, yanlışta yüksek ses ya da utandırma.
- Çocuğun ebeveyn kapısını geçmeden satın alma ya da dış bağlantı görmesi.

## Yaklaşımlar

| Yaklaşım | Artısı | Eksisi |
|---|---|---|
| **Flutter, çizimler kodla (seçilen)** | Tek kod; Ailem Nerede'nin üyelik ve yayın altyapısı aynen kullanılır; çizimler her ekranda net, dosya küçük | Karakter hareketleri kodla yazılır |
| Unity | Oyun için güçlü | Büyük dosya, farklı dil, üyelik altyapısı baştan |
| Flutter ve hazır animasyon dosyaları (Rive) | Animatör çalışabilir | Dış araç ve çizer gerekir |

## Aşamalar

1. **İlk demo:** uygulamanın tamamı cihazda, sunucusuz. Altı oyun, harita, profiller, ödül, çıkartma, dolap, ebeveyn bölümü.
2. **Sunucu:** maths.balkay.net. Ebeveyn hesabı, ilerlemenin eşitlenmesi, tanıtım ve yasal sayfalar, yönetim paneli, kurulum sihirbazı. Ailem Nerede sunucusundan uyarlanır.
3. **Pro:** App Store ve Google Play abonelikleri, sunucuda doğrulama. Mağaza ürünleri ve anahtarları gelene kadar "yakında" görünür.
4. **Yayın:** mağaza metinleri, TestFlight ve Google Play kapalı test.

Demoda Pro satışı yoktur; kilitli adalar "yakında" der. İnceleyebilmek için ebeveyn bölümünde "Demo: tüm adaları aç" anahtarı bulunur ve yayından önce kaldırılır.

## Mimari (uygulama)

- `app/lib/cekirdek/`: tema, soru üretimi, uyarlanan zorluk, kayıt, ses.
- `app/lib/karakterler/`: hareketli karakterler.
- `app/lib/oyunlar/`: ortak oyun çatısı ve dokuz oyun (balon, meyve, tren, roket, pizza, dükkân, tahterevalli, şekil bahçesi, saat kulesi).
- `app/lib/ekranlar/`: harita, profil, ödül, çıkartma, dolap, ebeveyn.
- Soru üretimi ve zorluk arayüzden bağımsızdır, birim testi vardır.
- İlerleme cihazda saklanır (`shared_preferences`).
