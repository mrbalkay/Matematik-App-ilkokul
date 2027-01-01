# Sunucu kurulumu (Hestia)

Hazırlayan: Mehmet BALKAY

Site `https://maths.balkay.net` adresinde çalışır. Hestia kullanıcısı `balkay` varsayılmıştır; başkaysa komutlarda değiştirin. SSH komutlarının hepsi root ile çalıştırılır. Gereken: PHP 8.1 veya üstü (nginx + PHP-FPM ya da nginx + Apache), MySQL 8 ya da MariaDB 10.6+.

## Hızlı kurulum (GitHub gerekmez)

`public_html.zip` dosyasını Hestia > File Manager ile `web/maths.balkay.net/` klasörüne (`public_html`'in yanına) yükleyin, sonra:

```bash
cd /home/balkay/web/maths.balkay.net && rm -rf /root/mm && unzip -q public_html.zip -d /root/mm && bash /root/mm/public_html/deploy/ilk-kurulum.sh
```

Betik veritabanını açar, dosyaları yerleştirir, zamanlanmış görevi ekler ve sihirbazın anahtarını gösterir. Ardından 5. adımdaki sihirbaz kalır. Posta için 1. adımdaki kayıtlar, otomatik güncelleme için 2. ve 3. adım sonra yapılabilir.

## 1. Alan adı ve veritabanı

`maths.balkay.net` için DNS'te sunucunun IP adresini gösteren bir A kaydı olmalı. Alan adı Hestia'da yoksa:

```bash
v-add-web-domain balkay maths.balkay.net
```

Ücretsiz sertifika:

```bash
v-add-letsencrypt-domain balkay maths.balkay.net
```

HTTP isteklerini HTTPS'e yönlendirme:

```bash
v-add-web-domain-ssl-force balkay maths.balkay.net
```

Hestia panelinde **Databases > Add Database** ile veritabanı açın (ör. `maths`). Ad ve kullanıcı `balkay_maths` olur; şifreyi not edin, sihirbaz soracak.

Şifre sıfırlama e-postaları için **Mail** bölümünde `maths.balkay.net` alan adını ve bir posta hesabı açın (ör. `bilgi@maths.balkay.net`).

Postanın gidebilmesi için DNS'e şu kayıtlar eklenir. DNS Cloudflare'deyse `mail` kaydı **DNS only** (gri bulut) olmalıdır: Cloudflare posta kapılarını geçirmez. `SUNUCU_IP` yerine sunucunun gerçek adresini yazın.

| Tür | Ad | Değer |
|---|---|---|
| A | `mail.maths` | `SUNUCU_IP` (gri bulut) |
| MX | `maths` | `mail.maths.balkay.net`, öncelik 10 |
| TXT | `maths` | `v=spf1 a mx ip4:SUNUCU_IP -all` |
| TXT | `mail._domainkey.maths` | DKIM: aşağıdaki komutun gösterdiği `p=` değeri |
| TXT | `_dmarc.maths` | `v=DMARC1; p=quarantine` |

```bash
v-list-mail-domain-dkim-dns balkay maths.balkay.net
```

Posta sunucusunun sertifikası (`mail` kaydı yayıldıktan sonra; sonundaki `yes` posta sertifikası içindir):

```bash
v-add-letsencrypt-domain balkay maths.balkay.net '' yes
```

Sertifika alınamıyorsa sihirbazda SMTP sunucusu olarak bu komutun yazdığı sunucu adını kullanın; Hestia'nın sertifikası o ad içindir:

```bash
hostname -f
```

## 2. GitHub erişim anahtarı

Depo gizli olduğu için sunucunun paketi indirebilmesi gerekir. GitHub'da **Settings > Developer settings > Personal access tokens > Fine-grained tokens > Generate new token**:

- Repository access: Only select repositories, `Matematik-App-ilkokul`
- Permissions > Repository permissions > Contents: **Read-only**

Anahtarı kopyalayın. Bir yere yazmayın; süresi dolunca yenisi üretilir.

## 3. Otomatik güncelleme

Güncelleyiciyi indirin. Komut anahtarı sorar, yapıştırınca ekranda görünmez:

```bash
cd /root && read -rsp 'GitHub anahtarı: ' A && echo && for D in main claude/epic-gauss-sqsw9f; do printf 'header = "Authorization: Bearer %s"\n' "$A" | curl -fsSL -K - -H 'Accept: application/vnd.github.raw' -o matematik-guncelle.sh "https://api.github.com/repos/mrbalkay/Matematik-App-ilkokul/contents/sunucu/deploy/otomatik-guncelle.sh?ref=$D" && break; done; unset A; head -2 matematik-guncelle.sh
```

Anahtarı güncelleyiciye kaydedin (aynı anahtarı yeniden yapıştırın):

```bash
bash /root/matematik-guncelle.sh --anahtar
```

Kurun. Siteyi hemen indirir, sonra beş dakikada bir yeni sürüme bakar:

```bash
bash /root/matematik-guncelle.sh --kur
```

## 4. nginx ek dosyası

```bash
matematik-guncelle --nginx
```

Komut sunucunun düzenine bakar. nginx + PHP-FPM ise kod ve ayar klasörlerini web'e kapatan, adresleri `index.php`'ye yönlendiren dosyayı kurar, siteyi dener, site yanıt vermezse geri alır. nginx'in arkasında Apache varsa (Hestia'nın varsayılanı) dosya gerekmez: aynı işi `.htaccess` yapar, komut bunu söyler ve daha önce elle kurulmuş dosyayı kaldırır. Dosyayı elle kopyalamayın; Apache'li sunucuda bütün adresleri ana sayfaya çevirir.

## 5. Kurulum sihirbazı

Tek kullanımlık anahtar üretin (2 saat geçerli):

```bash
matematik-guncelle --kurulum
```

Tarayıcıda `https://maths.balkay.net/setup.php` adresini açın, anahtarı girin ve adımları izleyin: sunucu denetimi, veritabanı, tablolar, site bilgileri, ilk yönetici, güvenlik denetimi. Bitince sihirbaz kilitlenir ve adresi 404 verir.

- **Veri sorumlusu** alanlarına yazdıklarınız gizlilik ve destek sayfalarında herkese görünür.
- **SMTP**: 1. adımdaki posta hesabı; sunucu `mail.maths.balkay.net` ya da 1. adımdaki `hostname -f` çıktısı, kapı 587, STARTTLS. "Deneme e-postası gönder" kutusunu işaretleyin.
- **İki aşamalı doğrulama** önerilir.

## 6. Zamanlanmış görev

Bekleyen e-postaları gönderir, süresi dolan kayıtları her gece siler:

```bash
v-add-cron-job balkay '*/5' '*' '*' '*' '*' 'php /home/balkay/web/maths.balkay.net/public_html/cron/gorev.php'
```

## 7. Denetim

```bash
curl -s https://maths.balkay.net/api/v1/saglik
```

`"ok":true` görünmeli. Yönetim paneli: `https://maths.balkay.net/mathx`. Bu adres sitede hiçbir yerde yazmaz; paylaşmayın.

## Sonraki işler

Sunucu ve sürüm durumu:

```bash
matematik-guncelle --durum
```

Beklemeden güncelle:

```bash
matematik-guncelle
```

GitHub anahtarının süresi dolunca yenisini gir:

```bash
matematik-guncelle --anahtar
```

Panele girilemiyorsa yeni şifre (iki aşamalı doğrulamayı, IP kısıtını ve deneme sınırını da kaldırır):

```bash
matematik-guncelle --yonetici KULLANICI
```

Güncelleyicinin kendisi otomatik yenilenmez, çünkü root olarak çalışır. `--durum` "farklı" diyorsa 3. adımı yineleyin.

## Yedekleme

Hestia'nın günlük yedeği veritabanını ve `private/` klasörünü kapsar. Ayar dosyası `/home/balkay/web/maths.balkay.net/private/matematik/ayar.php` içindeki gizli anahtar kaybolursa üyelerin ilerleme yedekleri açılamaz; bu dosyayı ayrıca güvenli bir yerde saklayın. Güncellemeler bu dosyaya dokunmaz.

## Geliştirme

Testler adı "test" içeren **boş** bir veritabanı ister; tablolarını siler.

```bash
cd sunucu
MM_VT_SUNUCU=127.0.0.1 MM_VT_AD=mm_test MM_VT_KULLANICI=mm MM_VT_SIFRE=mm php tests/calistir.php
```

`sunucu/` klasörü değişince GitHub Actions'taki "Sunucu" iş akışı testleri çalıştırır ve paketi `sunucu-son` sürümüne koyar. Uç noktalar: [API.md](API.md).
