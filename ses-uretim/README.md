# Oyunun sesi: Elif Öğretmen

Hazırlayan: Mehmet BALKAY

Oyundaki bütün konuşma Elif Öğretmen'in hazır kayıtlarıdır; telefonun robot sesi hiç kullanılmaz. Uygulama paketi: `app/assets/konusma/`.

| Dosya | İş |
| --- | --- |
| `ana/` | Seslerin ana kayıtları. Bütün cümleler bu kayda bağlanarak üretilir, böylece ses cümleden cümleye değişmez. |
| `cumleler.txt` | Kaydedilen parçalar. Oyunun söyleyebileceği her şey taranarak çıkarılır. `~`: arkasından söz gelecek sayı. |
| `uret.py` | Parçaları seslendirir. |
| `denetle.py` | Her kaydı dinleyip yanlış, kesik ya da uzun olanları listeler. |
| `paketle.py` | Yükseklikleri eşitler ve uygulama paketini yazar. |
| `ornek/`, `ses-secimi.html` | Ses seçerken dinlenen örnekler. |

## Oyuna yeni söz eklenince

`app/test/konusma_test.dart` kaydı olmayan cümleyi yakalar. Cümle `app/test/araclar/konusma_metinleri.dart` içindeki listede yoksa eklenir, sonra:

```bash
cd app && flutter test test/araclar/konusma_metinleri.dart && cd ../ses-uretim
python uret.py cumleler.txt kayit          # yalnızca eksikleri üretir (önce kayit klasörü doldurulur)
python denetle.py kayit                    # kuşkulular kayit/bozuk.txt dosyasına yazılır
python paketle.py kayit
```

Kuşkulu parçanın dosyası silinip `uret.py` başka bir tohumla (üçüncü değer, örneğin 21) yeniden çalıştırılır. Ham kayıtlar depoda tutulmaz; `kayit` klasörü yoksa hepsi yeniden üretilir (4 çekirdekte yaklaşık bir saat).

Gerekenler: Python 3, `voxcpm` (torch 2.9.1 ile), denetim için `faster-whisper` ve `librosa`, paket için `ffmpeg`.

Ses, yapay zekâ modeli VoxCPM2 (Apache 2.0, ticari kullanım serbest) ile yazılı tariften tasarlandı; gerçek bir kişinin kaydı kullanılmadı.
