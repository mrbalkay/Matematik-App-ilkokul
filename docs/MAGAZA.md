# Mağaza sayfaları

Hazırlayan: Mehmet BALKAY

App Store Connect alanlarını GitHub'daki **Mağaza (App Store Connect)** akışı doldurur. Uygulama kaydı bir kez elle
açılmış olmalıdır ([TESTFLIGHT.md](TESTFLIGHT.md)). Akış incelemeye göndermez.

## Ne zaman çalışır

`app/magaza/` içindeki bir metin, ayar ya da görsel değişince kendiliğinden; istenince **Actions > Run workflow** ile elle.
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

- "Yakında" yazan kilitli adalar ve "Pro yakında" kartı: Apple tamamlanmamış içeriği reddeder (Kural 2.1).
- "Demo: tüm adaları aç" anahtarı kaldırılmalıdır.
- iOS'ta üyelik koduyla Pro açmak Kural 3.1.1'e aykırıdır (lisans anahtarıyla içerik açma). Kod girişi iOS'ta gizlenmeli
  ya da Apple'ın teklif kodları kullanılmalıdır.
- Sürüm numarası: App Store Connect'teki ile `app/pubspec.yaml` içindeki aynı olmalıdır.
- `/gizlilik` ve `/destek` sayfaları yayında olmalıdır.

Google Play: [GOOGLE-PLAY.md](GOOGLE-PLAY.md).
