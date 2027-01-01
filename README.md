# Matematik Macerası

İlkokul çocukları (6-10 yaş) için oyunlarla matematik. Tek Flutter kodundan Android, iOS ve deneme amaçlı web çıkar. Bu sürüm tamamen cihazda çalışır; hesap, reklam ve internet izni yoktur. Web çıktısı da sunulduğu adres dışında bir yere bağlanmaz; yalnızca konuşmayı tarayıcının kendi ses hizmeti okur.

## Klasörler

| Yer | İçerik |
|---|---|
| `app/lib/cekirdek/` | Tema, müfredat, soru üretimi, kayıt, ses |
| `app/lib/karakterler/` | Hareketli karakterler ve efektler |
| `app/lib/oyunlar/` | Oyun çatısı ve altı oyun |
| `app/lib/ekranlar/` | Harita, profiller, ödül, dolap, ebeveyn bölümü |
| `app/arac/` | Ses (`sesler.py`) ve simge (`simge.js`) üreticileri |
| `app/magaza/` | App Store ve Google Play metinleri, ayarları, görselleri ([docs/MAGAZA.md](docs/MAGAZA.md)) |
| `araclar/` | `guncelle.bat`: kaynak ve son paketleri bilgisayara indirir ([docs/INDIRME.md](docs/INDIRME.md)) |
| `docs/` | Tasarım kararları, onaylanan ekranlar, kurulum |

## Çalıştırma

Flutter 3.50.2 gerekir.

```bash
cd app
flutter pub get
flutter run              # bağlı telefon
flutter run -d chrome    # tarayıcı
```

## Denetim

```bash
cd app
flutter analyze
flutter test
```

Testler ekran görüntülerini `app/build/goruntu/` altına yazar.

## Derlemeler

`app/` klasörünü ya da iş akışını değiştiren her gönderimde GitHub Actions'taki "Uygulama" iş akışı test eder ve iki çıktı üretir: `android-demo-apk` ve `web`. iOS derlemesi yalnızca elle ya da `v*` etiketiyle denetlenir. Telefona kurulum: [docs/KURULUM.md](docs/KURULUM.md).

`web` çıktısı bir web sunucusundan, alan adının kökünde sunulmalıdır; dosyaya çift tıklayarak açılmaz. Alt klasörde sunmak için:

```bash
flutter build web --release --no-web-resources-cdn --base-href /klasor/
```

Çıktıyı bilgisayarda denemek için klasöründe `python3 -m http.server` çalıştırıp `http://localhost:8000` açılır.
