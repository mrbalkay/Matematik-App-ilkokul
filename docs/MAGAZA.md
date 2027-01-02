# Mağaza sayfaları

Hazırlayan: Mehmet BALKAY

App Store Connect alanlarını GitHub'daki **Mağaza (App Store Connect)** akışı doldurur. Uygulama kaydı bir kez elle
açılmış olmalıdır ([TESTFLIGHT.md](TESTFLIGHT.md)). Akış incelemeye göndermez.

## Ne zaman çalışır

`app/magaza/` içindeki bir metin, ayar ya da görsel değişince ve her TestFlight gönderiminin sonunda kendiliğinden.
Elle: **Actions > Mağaza (App Store Connect) > Run workflow**. GitHub bu düğmeyi yalnızca akış ana dalda (`main`)
duruyorsa gösterir; dal birleştirilene kadar akış kendiliğinden çalışır.
Sonuç, çalışmanın özet sayfasında Türkçe listelenir: yapılan, korunan, eksik, elle yapılacak.

App Store Connect'te elle değiştirdiğiniz alan ezilmez, "KORUNDU" diye yazılır. Depodaki değere döndürmek için
akış **zorla** işaretlenerek çalıştırılır.

## Girilecek secret'lar

Settings > Secrets and variables > Actions. Apple anahtarları TestFlight ile ortaktır.

| Secret | Kullanım |
|---|---|
| `GERI_BILDIRIM_EPOSTA` | TestFlight geri bildirim adresi. Dış test için zorunlu, **test edenler görür** |
| `INCELEME_TELEFON` | Apple incelemesinin arayacağı numara, `+90 5xx xxx xx xx` biçiminde |
| `INCELEME_AD`, `INCELEME_SOYAD`, `INCELEME_EPOSTA` | İsteğe bağlı. Boşsa hesap sahibinin bilgisi yazılır, yalnızca Apple görür |

## Elle yapılacaklar

Apple bunları API'ye açmıyor:

1. **App Privacy:** yanıtlar [APP-PRIVACY.md](APP-PRIVACY.md) içinde.
2. **AB satıcı durumu:** App Store Connect > İşletme. Yapılmazsa uygulama AB ülkelerinde görünmez.
3. **Build seçimi ve incelemeye gönderme.**

## Kararlar

- **Yaş bandı 6-8.** Apple tek bant seçtiriyor. Dört sınıfın üçü (6-8 yaş) bu banda girer, en küçük kullanıcı 6 yaşındadır
  ve arayüz okumayı yeni öğrenene göredir. 9-11 seçilseydi 1. sınıf velisi uygulamayı kendi yaş bölümünde bulamazdı.
  İlk onaydan sonra bu seçim değiştirilemez ve her güncelleme Çocuklar kategorisi kurallarına uyar.
- **Ebeveyn denetimi: evet.** Apple'ın tanımı kullanım süresi sınırını açıkça kapsar; uygulamada günlük süre sınırı vardır.
- **Kategori:** Eğitim; ikinci olarak Oyunlar (Aile, Bulmaca).
- **Fiyat** ücretsiz, bütün ülkeler açık. Oyunlar kategorisi nedeniyle Çin ve Vietnam ek belge isteyebilir; akış bunları bildirir.
- **Görseller** yalnızca herkese açık adaları gösterir. Uygulama değişince yeniden üretilir:

  ```bash
  cd app
  flutter test test/araclar/magaza_goruntu.dart && python3 arac/magaza_png.py
  ```

## Mağaza incelemesinden önce

TestFlight'ı etkilemez; App Store'a göndermeden önce çözülmelidir:

- İncelemeye yalnızca **mağaza sürümü** gönderilir: **iOS → TestFlight > Run workflow > magaza**. Kendiliğinden gönderilen
  sürümler denemedir; "Demo: tüm adaları aç" anahtarı yalnızca onlarda bulunur (Kural 2.1).
  Elle derlerken: `--dart-define=MAGAZA=true`. Hangisi olduğu akışın özet sayfasında yazar.
- Her sınıfın ilk iki adası ücretsizdir; ötekiler haftalık, aylık ya da yıllık üyelikle açılır (`app/lib/cekirdek/uyelik.dart`).
  Apple'ın ilk incelemesine abonelikler sürümle birlikte eklenir.
- Mağaza derlemesi `magaza-v*` etiketiyle de başlar: `git tag magaza-v1.0.0 && git push origin magaza-v1.0.0`.
- Mağaza metni düzenli olarak yeni ada sözü verir; tutulmazsa metin ve üyelik ekranı değiştirilmelidir.
- App Store sürümünde hediye kodu girilemez ve koddan söz edilmez (Kural 3.1.1); TestFlight deneme sürümünde girilir. Kodu Android'de kullanan ebeveyn iOS'ta giriş yapınca
  Pro yine açılır. Kural 3.1.3(b) bunun için aynı üyeliğin iOS'ta da satılmasını ister; Apple itiraz edebilir.
- Sürüm numarası: App Store Connect'teki ile `app/pubspec.yaml` içindeki aynı olmalıdır.
- `/gizlilik` ve `/destek` sayfaları yayında olmalıdır.

Google Play: [GOOGLE-PLAY.md](GOOGLE-PLAY.md).
