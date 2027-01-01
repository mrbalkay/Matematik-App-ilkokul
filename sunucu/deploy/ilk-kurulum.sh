#!/usr/bin/env bash
# Matematik Maceram: sunucuya ilk kurulum, elle yüklenen paketle (GitHub gerekmez). Root ile çalıştırın.
# Hazırlayan: Mehmet BALKAY
# public_html.zip dosyasını Hestia'da alan adının klasörüne (public_html'in yanına) yükleyin, sonra:
#   bash ilk-kurulum.sh
# Veritabanını açar, dosyaları yerleştirir, zamanlanmış görevi ekler, sihirbaz anahtarını gösterir.
# Yinelenebilir: var olan veritabanına ve ayar dosyasına dokunmaz. Değişen eski dosyalar yedeklenir.
set -euo pipefail
K="${MG_KULLANICI:-balkay}"
ALAN="${MG_ALAN:-maths.balkay.net}"
KOK="${MG_KOK:-/home/$K/web/$ALAN}"
HEDEF="$KOK/public_html"
ZIP="${MG_ZIP:-$KOK/public_html.zip}"
YEDEK="${MG_YEDEK:-/root/matematik-yedek}/$(date +%Y%m%d-%H%M%S)"
export PATH="$PATH:/usr/local/hestia/bin" HESTIA="${HESTIA:-/usr/local/hestia}"
dur() { echo "DURDU: $*"; exit 1; }

[ "$(id -u)" -eq 0 ] || dur "root olarak çalıştırın."
command -v v-add-database > /dev/null || dur "Hestia komutları bulunamadı."
id "$K" > /dev/null 2>&1 || dur "Hestia kullanıcısı yok: $K (MG_KULLANICI ile verin)."
[ -d "$HEDEF" ] || dur "$HEDEF yok. Alan adını önce Hestia'da açın."
[ -f "$ZIP" ] || dur "$ZIP bulunamadı. public_html.zip dosyasını oraya yükleyin."
php -r 'exit(PHP_VERSION_ID >= 80100 && extension_loaded("pdo_mysql") && extension_loaded("mbstring") ? 0 : 1);' \
  || dur "PHP 8.1 veya üstü, pdo_mysql ve mbstring gerekli."
for p in unzip rsync; do command -v "$p" > /dev/null || apt-get install -y "$p" > /dev/null; done

gecici="$(mktemp -d)"
trap 'rm -rf "$gecici"' EXIT
unzip -q "$ZIP" -d "$gecici" || dur "Paket açılamadı; dosyayı yeniden yükleyin."
[ -f "$gecici/public_html/setup.php" ] || dur "Bu dosya Matematik Maceram paketi değil."
chmod 711 "$gecici"; chmod -R a+rX "$gecici/public_html"

echo "1/4 Dosyalar"
mkdir -p "$YEDEK"; chmod 700 "$(dirname "$YEDEK")"
cp -a "$HEDEF/." "$YEDEK/"
# Hestia'nın "Coming Soon" sayfası sitenin önüne geçmesin (yedekte durur)
rm -f "$HEDEF/index.html"
(cd / && umask 022 && runuser -u "$K" -- rsync -rlt --omit-dir-times --exclude /config/ayar.php "$gecici/public_html/" "$HEDEF/")
install -m 0755 "$gecici/public_html/deploy/otomatik-guncelle.sh" "${MG_KOMUT:-/usr/local/bin/matematik-guncelle}"
echo "    Yerleştirildi. Eskilerin yedeği: $YEDEK"

echo "2/4 Veritabanı"
if v-list-database "$K" "${K}_maths" > /dev/null 2>&1; then
  VT="    Zaten var: ${K}_maths (şifresini değiştirmedim; bilmiyorsanız Hestia > Databases'ten yenileyin)"
else
  SIFRE="$(php -r 'echo bin2hex(random_bytes(14));')"
  v-add-database "$K" maths maths "$SIFRE" mysql || dur "Veritabanı açılamadı."
  VT="$(printf '    Sunucu: localhost\n    Veritabanı: %s_maths\n    Kullanıcı: %s_maths\n    Şifre: %s' "$K" "$K" "$SIFRE")"
fi

echo "3/4 Zamanlanmış görev ve web sunucusu"
if ! v-list-cron-jobs "$K" plain 2> /dev/null | grep -qF "$HEDEF/cron/gorev.php"; then
  v-add-cron-job "$K" '*/5' '*' '*' '*' '*' "php $HEDEF/cron/gorev.php" || echo "    UYARI: görev eklenemedi (docs/SUNUCU.md, 6. adım)."
fi
MG_KULLANICI="$K" MG_HEDEF="$HEDEF" "${MG_KOMUT:-/usr/local/bin/matematik-guncelle}" --nginx || echo "    UYARI: web sunucusu adımı tamamlanmadı; yukarıdaki iletiye bakın."

echo "4/4 Sihirbaz anahtarı (2 saat geçerli)"
echo
echo "Sihirbaza yazılacak veritabanı bilgileri:"
echo "$VT"
echo
MG_KULLANICI="$K" MG_HEDEF="$HEDEF" "${MG_KOMUT:-/usr/local/bin/matematik-guncelle}" --kurulum
echo
echo "Şimdi tarayıcıda açın: https://$ALAN/setup.php"
