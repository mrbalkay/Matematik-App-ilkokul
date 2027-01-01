#!/usr/bin/env bash
# deploy/paketle.sh ve deploy/otomatik-guncelle.sh: sahte GitHub'dan gerçek kurulum denemesi.
#   sudo --preserve-env=MM_VT_SUNUCU,MM_VT_PORT,MM_VT_AD,MM_VT_KULLANICI,MM_VT_SIFRE bash tests/guncelleyici_test.sh
# Root ister (betik siteyi başka kullanıcıyla çalıştırır); sistemdeki hiçbir dosyaya dokunmaz. MM_VT_AD "test" içermeli.
set -euo pipefail
[ "$(id -u)" -eq 0 ] || { echo "Root gerekir."; exit 2; }
[[ "${MM_VT_AD:-}" == *test* ]] || { echo "MM_VT_AD 'test' içermeli."; exit 2; }
KOK="$(cd "$(dirname "$0")/.." && pwd)"
T="$(mktemp -d /tmp/mm-guncelleyici.XXXXXX)"
SAHTE=""
SITE_SUNUCU=""
temizle() { [ -z "$SAHTE$SITE_SUNUCU" ] || kill $SAHTE $SITE_SUNUCU 2> /dev/null || true; rm -rf "$T"; }
trap temizle EXIT
chmod 755 "$T"
SAYI=0
tamam() { SAYI=$((SAYI + 1)); }
icerir() { [[ "$1" == *"$2"* ]] || { printf 'HATA: beklenen "%s", gelen:\n%s\n' "$2" "$1"; exit 1; }; tamam; }
icermez() { [[ "$1" != *"$2"* ]] || { printf 'HATA: beklenmeyen "%s":\n%s\n' "$2" "$1"; exit 1; }; tamam; }
dogru() { "$@" || { echo "HATA: $*"; exit 1; }; tamam; }

KULLANICI=nobody
SITE="$T/web/maths.ornek.test"
export MG_KULLANICI=$KULLANICI MG_HEDEF="$SITE/public_html" MG_DEPO=deneme/depo MG_PHP="$(command -v php)"
export MG_ANAHTAR_DOSYASI="$T/gizli/anahtar" MG_KOMUT="$T/komut" MG_CRON="$T/cron" MG_DURUM="$T/durum" MG_GUNLUK="$T/gunluk" MG_KILIT="$T/kilit"
mkdir -p "$MG_HEDEF" "$SITE/private" "$T/depo"
echo hestia > "$MG_HEDEF/index.html"
echo dogrulama > "$MG_HEDEF/google123.html"
chown -R $KULLANICI "$SITE"

KAPI="$(php -r '$s = stream_socket_server("tcp://127.0.0.1:0"); echo substr(strrchr(stream_socket_get_name($s, false), ":"), 1);')"
export MG_API="http://127.0.0.1:$KAPI" MG_ADRES="http://127.0.0.1:$KAPI/deneme/depo/releases/download/sunucu-son"
SAHTE_KOK="$T/depo" SAHTE_GUNLUK="$T/istekler" PHP_CLI_SERVER_WORKERS=4 php -S "127.0.0.1:$KAPI" "$KOK/tests/sahte-github.php" > /dev/null 2>&1 &
SAHTE=$!
for _ in $(seq 50); do (exec 3<> "/dev/tcp/127.0.0.1/$KAPI") 2> /dev/null && break; sleep 0.1; done
touch "$T/depo/gizli"
GIZLI="deneme_$(head -c 12 /dev/urandom | od -An -tx1 | tr -d ' \n')"
echo "$GIZLI" > "$T/depo/anahtar"

# --- Paket ---
MG_SIRA=41 MG_COMMIT=abcdef1234567 MG_DERLENDI='2027-01-01 10:00 UTC' bash "$KOK/deploy/paketle.sh" "$T/depo" > /dev/null
icerir "$(cat "$T/depo/SURUM.txt")" '41-abcdef1234567'
L="$(unzip -Z1 "$T/depo/public_html.zip")"
for d in index.php setup.php .htaccess robots.txt assets/site.css src/baslat.php src/.htaccess config/surum.php config/ayar.ornek.php database/goc.php cron/gorev.php deploy/hestia-nginx.conf; do
  icerir "$L" "public_html/$d"
done
for d in config/ayar.php config/kurulum- /tests/ .git; do icermez "$L" "$d"; done

# --- Anahtar ---
B="$KOK/deploy/otomatik-guncelle.sh"
C="$(echo yanlis | bash "$B" --anahtar 2>&1)" && { echo 'HATA: yanlış anahtar kabul edildi'; exit 1; }
icerir "$C" 'Anahtar kaydedilmedi'
dogru test ! -e "$MG_ANAHTAR_DOSYASI"
C="$(bash "$B" 2>&1)" && { echo 'HATA: anahtarsız gizli depo'; exit 1; }
icerir "$C" 'erişim anahtarı gerekir'
C="$(echo "$GIZLI" | bash "$B" --anahtar 2>&1)"
icerir "$C" 'GitHub erişimi: tamam'
icermez "$C" "$GIZLI"
dogru test "$(stat -c %a "$MG_ANAHTAR_DOSYASI")" = 600

# --- İlk kurulum ---
C="$(bash "$B" --kur 2>&1)"
icerir "$C" 'Kuruldu: 1.0.41 (abcdef1, 2027-01-01 10:00 UTC)'
icerir "$C" 'sihirbazı henüz tamamlanmamış'
icerir "$(cat "$MG_CRON")" "*/5 * * * * root $MG_KOMUT --sessiz"
dogru test "$(stat -c %U "$MG_HEDEF/src/baslat.php")" = $KULLANICI
dogru test "$(stat -c %a "$MG_HEDEF/src/baslat.php")" = 644
dogru test -f "$MG_HEDEF/google123.html"
icerir "$(bash "$MG_KOMUT")" 'Güncel: 1.0.41'
dogru test -z "$(bash "$MG_KOMUT" --sessiz)"

# --- Kurulum anahtarı: paketteki kod sitenin kullanıcısıyla çalışır, dosya public_html dışındadır ---
icerir "$(bash "$MG_KOMUT" --kurulum)" 'Kurulum anahtarı'
dogru test "$(stat -c %U:%a "$SITE/private/matematik/kurulum-anahtari.php")" = $KULLANICI:640
rm "$SITE/private/matematik/kurulum-anahtari.php"

# --- Güncelleme: ayar dosyası değişmez, eski kod silinir, veritabanı adımları uygulanır ---
AYAR="$SITE/private/matematik/ayar.php"
printf "<?php return ['vt' => ['sunucu' => '%s', 'port' => %d, 'ad' => '%s', 'kullanici' => '%s', 'sifre' => '%s'], 'gizli' => ['anahtar' => '%s']];\n" \
  "${MM_VT_SUNUCU:-127.0.0.1}" "${MM_VT_PORT:-3306}" "$MM_VT_AD" "$MM_VT_KULLANICI" "$MM_VT_SIFRE" "$(head -c 32 /dev/urandom | base64)" > "$AYAR"
echo '<?php return [];' > "$MG_HEDEF/config/kurulum-kilidi.php"
chown $KULLANICI "$AYAR" "$MG_HEDEF/config/kurulum-kilidi.php"
O="$(cat "$AYAR" "$MG_HEDEF/config/kurulum-kilidi.php" | sha256sum)"
echo eski > "$MG_HEDEF/src/Kaldirilmis.php"
MG_SIRA=42 MG_COMMIT=beefbeef bash "$KOK/deploy/paketle.sh" "$T/depo" > /dev/null
C="$(env -u MM_VT_SUNUCU -u MM_VT_PORT -u MM_VT_AD -u MM_VT_KULLANICI -u MM_VT_SIFRE bash "$MG_KOMUT" 2>&1)"
icerir "$C" 'Kuruldu: 1.0.42'
icerir "$C" 'Veritabanı:'
dogru test "$O" = "$(cat "$AYAR" "$MG_HEDEF/config/kurulum-kilidi.php" | sha256sum)"
dogru test ! -e "$MG_HEDEF/src/Kaldirilmis.php"

# --- Yarım indirme siteyi bozmaz ---
MG_SIRA=43 MG_COMMIT=c0ffee bash "$KOK/deploy/paketle.sh" "$T/depo" > /dev/null
touch "$T/depo/yarim"
C="$(bash "$MG_KOMUT" 2>&1)" && { echo 'HATA: yarım paket kuruldu'; exit 1; }
icerir "$C" 'bağlantı hatası'
icerir "$(cat "$MG_HEDEF/config/surum.php")" '1.0.42'
rm "$T/depo/yarim"

# --- Sembolik bağla başka yere yazdırma denemesi ---
mkdir "$T/rootun"; chmod 700 "$T/rootun"
rm -rf "$MG_HEDEF/cron"; ln -s "$T/rootun" "$MG_HEDEF/cron"
bash "$MG_KOMUT" > /dev/null 2>&1 || true
dogru test -z "$(ls -A "$T/rootun")"
dogru test ! -L "$MG_HEDEF/cron" -a -f "$MG_HEDEF/cron/gorev.php" # bağ gerçek klasörle değiştirildi
icerir "$(bash "$MG_KOMUT" --zorla 2>&1)" 'Kuruldu: 1.0.43'

# --- nginx ek dosyası: düzen algılanır, site denenir, bozulursa geri alınır ---
mkdir "$T/nginx" "$T/bin"
export MG_NGINX="$T/nginx" MG_BEKLE=0
EK="$T/nginx/nginx.ssl.conf_matematik"
NKAPI="$(php -r '$s = stream_socket_server("tcp://127.0.0.1:0"); echo substr(strrchr(stream_socket_get_name($s, false), ":"), 1);')"
export MG_SITE="http://127.0.0.1:$NKAPI"
# Ek dosya kuruluyken "boz" varsa, Apache düzenindeki gibi her adres ana sayfayı verir
cat > "$T/site.php" <<PHP
<?php echo is_file('$EK') && is_file('$T/boz') ? '<html>ana sayfa</html>' : '{"ok":false,"hata":{"kod":"hazirlaniyor"}}';
PHP
php -S "127.0.0.1:$NKAPI" "$T/site.php" > /dev/null 2>&1 &
SITE_SUNUCU=$!
for _ in $(seq 50); do (exec 3<> "/dev/tcp/127.0.0.1/$NKAPI") 2> /dev/null && break; sleep 0.1; done
printf '#!/bin/sh\n[ ! -e "%s/nginx-hata" ]\n' "$T" > "$T/bin/nginx"
printf '#!/bin/sh\necho "$*" >> "%s/systemctl"\n' "$T" > "$T/bin/systemctl"
chmod +x "$T/bin/"*
nginx_dene() { PATH="$T/bin:$PATH" bash "$MG_KOMUT" --nginx 2>&1; }
C="$(nginx_dene)" && { echo 'HATA: sertifikasız alan adı'; exit 1; }
icerir "$C" 'sertifikayı alın'
printf 'server {\n  # fastcgi_pass yok\n  location / {\n    proxy_pass https://192.0.2.1:8443;\n  }\n}\n' > "$T/nginx/nginx.ssl.conf"
icerir "$(nginx_dene)" 'Apache var: ek dosya gerekmez'
dogru test ! -e "$EK" -a ! -e "$T/systemctl"
echo elle > "$EK"
icerir "$(nginx_dene)" 'ek dosya kaldırıldı'
dogru test ! -e "$EK" -a -s "$T/systemctl"
printf 'server {\n  location ~ \\.php$ {\n    fastcgi_pass unix:/run/php.sock;\n  }\n}\n' > "$T/nginx/nginx.ssl.conf"
touch "$T/boz"
C="$(nginx_dene)" && { echo 'HATA: siteyi bozan ek dosya kaldı'; exit 1; }
icerir "$C" 'geri alındı'
dogru test ! -e "$EK"
rm "$T/boz"
touch "$T/nginx-hata"
C="$(nginx_dene)" && { echo 'HATA: geçersiz nginx ayarı kaldı'; exit 1; }
icerir "$C" 'nginx ayarı kabul etmedi'
dogru test ! -e "$EK"
rm "$T/nginx-hata"
icerir "$(nginx_dene)" 'site yanıt veriyor'
dogru cmp -s "$EK" "$KOK/deploy/hestia-nginx.conf"
# Sitenin kullanıcısı paketteki dosyayı değiştirirse root onu nginx'e vermez
echo '# ek' >> "$MG_HEDEF/deploy/hestia-nginx.conf"
C="$(nginx_dene)" && { echo 'HATA: değiştirilmiş nginx dosyası kuruldu'; exit 1; }
icerir "$C" 'beklenen dosya değil'
dogru cmp -s "$EK" "$KOK/deploy/hestia-nginx.conf"

icerir "$(bash "$MG_KOMUT" --durum)" 'Kurulu:     1.0.43'
icermez "$(cat "$T/istekler" "$MG_GUNLUK" "$MG_CRON")" "$GIZLI"
icermez "$(cat "$T/istekler")" SIZINTI
bash "$MG_KOMUT" --kaldir > /dev/null
dogru test ! -e "$MG_CRON"
echo "Güncelleyici: $SAYI denetim geçti."
