# Sunucu API'si

Hazırlayan: Mehmet BALKAY

Kök: `https://maths.balkay.net/api/v1`. İstek ve yanıtlar UTF-8 JSON'dur (`Content-Type: application/json`), zamanlar ISO 8601 UTC'dir. Yalnızca HTTPS.

Başarı: `{"ok":true, ...}`. Hata, uygun HTTP koduyla:

```json
{"ok": false, "hata": {"kod": "sifre_zayif", "mesaj": "Şifre en az 8 karakter olmalı (en çok 72)."}}
```

`mesaj` ebeveyne gösterilebilir Türkçe metindir; program `kod` alanına bakar.

## Jetonlar

| Jeton | Nereden | Nasıl gönderilir |
|---|---|---|
| Kurulum | `POST /kurulum` | `Authorization: Bearer …` (`/kurulum`, `/olay`; isteğe bağlı olarak `/uye/kayit`, `/uye/giris`) |
| Üye oturumu | `POST /uye/kayit`, `POST /uye/giris` | `Authorization: Bearer …` (`/uye…`, `/yedek`); `/olay` isteğinde `X-Uye: …` |

Sunucu jetonların yalnızca özetini saklar.

## Gizlilik sınırı

- Kurulum numarası uygulamanın ürettiği rastgele UUID'dir. Cihaz ya da reklam kimliği gönderilmez.
- Takma ad olaylarda yer almaz. Serbest metin alanı yoktur; tanınmayan değer reddedilir, fazladan alan saklanmaz.
- IP adresi olaylarla birlikte saklanmaz. Hız sınırı için sunucunun gizli anahtarıyla özetlenir ve kısa sürede silinir.
- Takma adlar yalnızca `/yedek` içinde, şifreli durur ve panelde açılamaz.

## Uç noktalar

### `GET /saglik`

`{"ok":true,"surum":"1.0.12"}`

### `POST /kurulum`

```json
{"kurulum": "uuid", "platform": "android", "surum": "0.1.0+1", "dil": "tr", "isletim": "14", "model_turu": "telefon"}
```

`platform`: `android`, `ios`, `web`. `model_turu`: `telefon`, `tablet`, `web`. `isletim` yalnızca ana sürümdür (`14`, `iOS 18`); bilinmiyorsa `0`.

Yanıt: `{"ok":true,"jeton":"…"}`. Kayıtlı numara ancak kendi jetonuyla yinelenir (bilgileri tazeler). Jetonsuz ya da başka jetonla gelirse 409 `kurulum_var`: uygulama yeni numara üretir.

### `DELETE /kurulum`

Kurulumu ve ayrıntılı kayıtlarını siler.

### `POST /olay`

```json
{"olaylar": [{"no": "uuid", "tur": "oyun_bitti", "zaman": "2027-01-01T10:00:00Z", "veri": {}}]}
```

Bir istekte 1-100 olay. `no` tekildir; yinelenen olay ikinci kez sayılmaz. İleri saat şimdiye çekilir, 30 günden eski olay reddedilir.

| `tur` | `veri` |
|---|---|
| `acilis` | `kaynak`: `simge`, `bildirim` |
| `oturum` | `saniye` |
| `oyun_basladi` | `ada`, `sinif`, `tur` |
| `oyun_bitti` | `ada`, `sinif`, `tur`, `yildiz` (0-3), `dogru`, `yanlis`, `saniye` |
| `oyun_birakildi` | `ada`, `sinif`, `tur`, `soru` (1'den başlar), `saniye` |
| `profil_eklendi` | `sinif`, `karakter` |
| `bildirim_izni` | `durum`: `verildi`, `reddedildi`, `kapatildi` |
| `bildirim_acildi` | `kalip` |
| `sayfa` | `ad`: `harita`, `cikartmalar`, `dolap`, `ebeveyn` |

`ada` sınıf ve konudur (`2-carpma`). Yeni konu, oyun ya da karakter `sunucu/src/Hizmet/Mufredat.php` dosyasına da eklenir; eklenmezse olayları reddedilir. `app/test/sozlesme_test.dart` iki tarafı karşılaştırır.

Yanıt: `{"ok":true,"kabul":3}`. Reddedilen varsa `"reddedilen":[{"sira":1,"mesaj":"…"}]` eklenir; bunlar yeniden gönderilmez. 401 `kurulum_gecersiz`: kurulum silinmiştir, yeni numarayla yeniden kaydedilir.

Üye sayılma olayın **zamanına** göredir: giriş yapılmadan önce oynanan oyun sonradan gönderilse de üyesiz sayılır. Süresi dolmuş `X-Uye` hata vermez, olaylar üyesiz kaydedilir. `X-Uye` gönderilmezse yalnızca bitmiş üyelik aralıklarına bakılır: internetsiz çıkış sunucuya ulaşmadan gelen kayıtlar hesaba yazılmaz.

### `GET /ayar`

Jeton istemez. `ETag` ile 304, 5 dakika önbellek.

```json
{
  "ok": true,
  "bildirimler": {"etkin": true, "kaliplar": [{"kod": "sabah_gunaydin", "baslik": "Günaydın!", "metin": "…", "dilim": "sabah"}]},
  "duyuru": null,
  "en_dusuk_surum": null
}
```

`dilim`: `sabah`, `ogleden_sonra`, `aksam`, `herhangi`. Metinde `{ada}`, `{kalan}` ve hazır bulmacalarda `{a}`, `{b}` bulunabilir; uygulama doldurur. `duyuru`: `null` ya da `{"baslik","metin"}`.

### Üyelik (ebeveyn)

`uye` nesnesi: `{"eposta","dogrulandi","plan":"ucretsiz|pro","pro_bitis"}`

| İstek | Gövde | Yanıt |
|---|---|---|
| `POST /uye/kayit` | `eposta`, `sifre`, `onay: true`, `metin_surumu` | `jeton`, `uye` |
| `POST /uye/giris` | `eposta`, `sifre` | `jeton`, `uye` |
| `POST /uye/cikis` | `gecen` (isteğe bağlı): çıkıştan bu yana geçen saniye | üyelik çıkış anında biter. Uygulama, internetsiz çıkışı bağlantı gelince bildirir |
| `GET /uye` | | `uye` |
| `POST /uye/sifre` | `eski`, `yeni` | diğer oturumlar kapanır |
| `POST /uye/sifre-unuttum` | `eposta` | hesap olsa da olmasa da aynı `mesaj` |
| `POST /uye/dogrulama` | | doğrulama e-postasını yineler |
| `POST /uye/kod` | `kod` | `gun`, `uye` |
| `DELETE /uye` | `sifre` | hesap, yedek ve bağlı kayıtlar silinir |

Şifre sıfırlama ve e-posta doğrulama web sayfasında biter.

### `GET /yedek`, `PUT /yedek`

Tek JSON ilerleme yedeği, en çok 256 KB.

`GET` yanıtı: `{"ok":true,"surum":3,"veri":{…}}`. Yedek yoksa `surum` 0, `veri` null.

`PUT` gövdesi: `{"surum":3,"veri":{…}}`. `surum` istemcinin en son gördüğü sürümdür (ilk kayıtta 0). Yanıt yeni sürümdür: `{"ok":true,"surum":4}`. Arada başka cihaz yazdıysa 409 `yedek_cakismasi`; yanıtın kökünde sunucudaki `surum` ve `veri` bulunur.

## Hata kodları

| HTTP | `kod` |
|---|---|
| 400 | `gecersiz_istek`, `eposta_gecersiz`, `sifre_zayif`, `onay_gerekli` |
| 401 | `giris_hatali`, `kurulum_gecersiz`, `yetkisiz` |
| 403 | `sifre_hatali`, `hesap_askida`, `https_gerekli` |
| 404 | `bulunamadi`, `kod_gecersiz` |
| 405 | `yontem_gecersiz` |
| 409 | `kurulum_var`, `eposta_kullanimda`, `kod_kullanildi`, `yedek_cakismasi` |
| 413, 415 | `cok_buyuk`, `json_gerekli` |
| 429 | `cok_fazla_istek` (`Retry-After` başlığı ve `bekle` saniye) |
| 500, 503 | `sunucu_hatasi`, `hazirlaniyor` |
