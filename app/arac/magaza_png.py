#!/usr/bin/env python3
"""build/magaza/ altındaki ham görselleri mağazaların istediği biçime getirip app/magaza/ altına koyar.

App Store ve Google Play saydamlık kanalını kabul etmez: PNG'ler 24 bit RGB yazılır ve boyutları denetlenir.
Önce: flutter test test/araclar/magaza_goruntu.dart   (Pillow gerekir: pip install pillow)
"""
import os
import sys

from PIL import Image

KOK = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')
HAM, HEDEF = os.path.join(KOK, 'build', 'magaza'), os.path.join(KOK, 'magaza')
BOYUT = {
    'ekran/APP_IPHONE_67': (1320, 2868),
    'ekran/APP_IPAD_PRO_3GEN_129': (2064, 2752),
    'play/telefon': (1080, 1920),
    'play/tablet': (1440, 2560),
    'play': (1024, 500),
}

if not os.path.isdir(HAM):
    sys.exit('build/magaza yok: önce flutter test test/araclar/magaza_goruntu.dart')
toplam = 0
for klasor, boyut in BOYUT.items():
    ham = os.path.join(HAM, klasor)
    for ad in sorted(a for a in os.listdir(ham) if a.endswith('.png')):
        g = Image.open(os.path.join(ham, ad))
        if g.size != boyut:
            sys.exit(f'{klasor}/{ad}: {g.size}, beklenen {boyut}')
        if g.convert('RGBA').getextrema()[3][0] != 255:
            sys.exit(f'{klasor}/{ad}: saydam nokta var')
        yol = os.path.join(HEDEF, klasor, ad)
        os.makedirs(os.path.dirname(yol), exist_ok=True)
        g.convert('RGB').save(yol, optimize=True)
        toplam += os.path.getsize(yol)
# Google Play simgesi: App Store simgesinin 512 piksellik hâli
simge = os.path.join(KOK, 'ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-1024x1024@1x.png')
Image.open(simge).convert('RGB').resize((512, 512), Image.LANCZOS).save(os.path.join(HEDEF, 'play', 'simge.png'), optimize=True)
print(f'Görseller hazır: {toplam / 1e6:.1f} MB')
