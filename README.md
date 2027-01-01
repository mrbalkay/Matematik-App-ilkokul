# Matematik Macerası

İlkokul çocukları (6-10 yaş) için oyunlarla matematik. Tek Flutter kodundan Android, iOS ve deneme amaçlı web çıkar. Bu sürüm tamamen cihazda çalışır; hesap, reklam ve internet izni yoktur.

## Klasörler

| Yer | İçerik |
|---|---|
| `app/lib/cekirdek/` | Tema, müfredat, soru üretimi, kayıt, ses |
| `app/lib/karakterler/` | Hareketli karakterler ve efektler |
| `app/lib/oyunlar/` | Oyun çatısı ve altı oyun |
| `app/lib/ekranlar/` | Harita, profiller, ödül, dolap, ebeveyn bölümü |
| `app/arac/` | Ses (`sesler.py`) ve simge (`simge.js`) üreticileri |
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

Her gönderimde GitHub Actions'taki "Uygulama" iş akışı test eder ve iki çıktı üretir: `android-demo-apk` ve `web`. iOS derlemesi yalnızca elle ya da `v*` etiketiyle denetlenir. Telefona kurulum: [docs/KURULUM.md](docs/KURULUM.md).
