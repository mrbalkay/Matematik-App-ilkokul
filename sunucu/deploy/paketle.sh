#!/usr/bin/env bash
# Sunucu paketini Hestia'ya uygun düz yerleşimde üretir.
# Hazırlayan: Mehmet BALKAY
#   bash sunucu/deploy/paketle.sh HEDEF
# HEDEF/public_html.zip  public/* (kökte), src, config, database, cron, deploy; hepsi public_html/ altında
# HEDEF/SURUM.txt        1. satır paketin kimliği (güncelleyici bunu karşılaştırır), 2. satır okunur sürüm
# Ayar dosyaları ve testler pakete girmez.
# Ortam (CI verir): MG_SIRA (artan derleme numarası), MG_COMMIT, MG_DERLENDI
set -euo pipefail
HEDEF="${1:?Kullanım: paketle.sh HEDEF}"
KOK="$(cd "$(dirname "$0")/.." && pwd)"
SIRA="${MG_SIRA:-0}"
COMMIT="${MG_COMMIT:-yerel}"
DERLENDI="${MG_DERLENDI:-$(date -u '+%Y-%m-%d %H:%M UTC')}"
# Değerler PHP dosyasına yazılır: yalnızca beklenen karakterler kalır
temiz() { printf '%s' "$1" | tr -cd 'A-Za-z0-9 .:_-'; }
SURUM="1.0.$(temiz "$SIRA")"

mkdir -p "$HEDEF"
HEDEF="$(cd "$HEDEF" && pwd)"
CIKTI="$HEDEF/public_html"
rm -rf "$CIKTI" "$HEDEF/public_html.zip" "$HEDEF/SURUM.txt"
mkdir -p "$CIKTI"
cp -a "$KOK/public/." "$CIKTI/"
for d in src config database cron deploy; do
  cp -a "$KOK/$d" "$CIKTI/$d"
done
rm -f "$CIKTI/config/ayar.php" "$CIKTI"/config/kurulum-*.php
printf "<?php\nreturn ['surum' => '%s', 'commit' => '%s', 'derlendi' => '%s'];\n" \
  "$SURUM" "$(temiz "$COMMIT")" "$(temiz "$DERLENDI")" > "$CIKTI/config/surum.php"

(cd "$HEDEF" && zip -qrX public_html.zip public_html)
printf '%s-%s\n%s (%s, %s)\n' "$(temiz "$SIRA")" "$(temiz "$COMMIT")" "$SURUM" "$(temiz "${COMMIT:0:7}")" "$(temiz "$DERLENDI")" > "$HEDEF/SURUM.txt"
rm -rf "$CIKTI"
echo "Paket hazır: $HEDEF/public_html.zip"
sed -n 2p "$HEDEF/SURUM.txt"
