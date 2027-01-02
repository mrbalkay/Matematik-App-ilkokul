# Matematik Maceram

İlkokul çocukları (6-10 yaş) için oyunlarla matematik. Tek Flutter kodundan Android, iOS ve deneme amaçlı web çıkar. Oyunlar hesapsız ve internetsiz oynanır; reklam ve üçüncü taraf izleme yoktur.

Uygulama yalnızca https://maths.balkay.net ile konuşur: kullanım kayıtları (ebeveyn kapatabilir), isteğe bağlı ebeveyn hesabı ve ilerleme yedeği. Nelerin gittiği [docs/KURULUM.md](docs/KURULUM.md#gizlilik-ve-mağaza-yanıtları) içindedir. Web çıktısında konuşmayı tarayıcının kendi ses hizmeti okur, hatırlatma yoktur.

## Klasörler

| Yer | İçerik |
|---|---|
| `app/lib/cekirdek/` | Tema, müfredat, soru üretimi, kayıt, ses, hatırlatma planı, sunucu istemcisi |
| `app/lib/karakterler/` | Hareketli karakterler ve efektler |
| `app/lib/oyunlar/` | Oyun çatısı ve dokuz oyun |
| `app/lib/ekranlar/` | Harita, profiller, ödül, dolap, bulmaca, ebeveyn bölümü ve hesap |
| `app/arac/` | Ses (`sesler.py`), arka plan müziği (`muzik.py`), simge (`simge.js`) ve hatırlatma metni (`bildirimler.py`) üreticileri |
| `app/magaza/` | App Store ve Google Play metinleri, ayarları, görselleri ([docs/MAGAZA.md](docs/MAGAZA.md)) |
| `sunucu/` | Site, API ve yönetim paneli (PHP, MySQL): [docs/SUNUCU.md](docs/SUNUCU.md), [docs/API.md](docs/API.md) |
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

Geliştirirken canlı sunucuya kayıt gitmemesi için başka bir adres verin. `https` zorunludur; yalnızca `localhost`, `127.0.0.1` ve `10.0.2.2` düz `http` olabilir:

```bash
flutter run --dart-define=SUNUCU=http://10.0.2.2:8000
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
