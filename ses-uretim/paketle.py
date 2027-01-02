"""Kayıtları uygulama paketine çevirir: app/assets/konusma/elif.bin + elif.json. Hazırlayan: Mehmet BALKAY

python paketle.py KAYIT_KLASORU     (ffmpeg gerekir)"""
import json
import pathlib
import subprocess
import sys
from concurrent.futures import ThreadPoolExecutor

import numpy as np
import soundfile as sf

from uret import dosya

KOK = pathlib.Path(__file__).parent
KARE = 144  # 48 kbit/sn, 24 kHz: 24 ms


def denk(w):
    """Bütün parçalar aynı yükseklikte duyulsun: konuşulan bölümlerin gücü eşitlenir, tepeler yumuşak sınırlanır"""
    k = w[:len(w) // 960 * 960].reshape(-1, 960)
    e = np.sqrt((k ** 2).mean(1))
    w = w * (.13 / np.sqrt((e[e > e.max() * .15] ** 2).mean()))
    a = np.abs(w)
    return np.where(a > .6, np.sign(w) * (.6 + .32 * np.tanh((a - .6) / .32)), w)


def mp3(w):
    # Ardındaki sözcükle arası doğal kalsın diye kodlayıcının eklediği sessizlik yeter
    c = subprocess.run(['ffmpeg', '-v', 'error', '-f', 'f32le', '-ar', '48000', '-ac', '1', '-i', '-', '-ar', '24000', '-c:a', 'libmp3lame', '-b:a', '48k',
                        '-reservoir', '0', '-write_xing', '0', '-id3v2_version', '0', '-write_id3v1', '0', '-f', 'mp3', '-'],
                       input=w.astype(np.float32).tobytes(), stdout=subprocess.PIPE, check=True).stdout
    assert len(c) % KARE == 0 and c[0] == 0xFF, len(c)
    return c


if __name__ == '__main__':
    kayit = pathlib.Path(sys.argv[1])
    parcalar = (KOK / 'cumleler.txt').read_text(encoding='utf-8').splitlines()
    with ThreadPoolExecutor(3) as h:
        veri = list(h.map(lambda p: mp3(denk(sf.read(kayit / dosya(p))[0])), parcalar))
    parcalar.append('_')
    veri.append(mp3(np.zeros(48000)))
    hedef = KOK.parent / 'app/assets/konusma'
    hedef.mkdir(exist_ok=True)
    yer, dizin = 0, {}
    for p, v in zip(parcalar, veri):
        dizin[p] = [yer, len(v)]
        yer += len(v)
    (hedef / 'elif.bin').write_bytes(b''.join(veri))
    (hedef / 'elif.json').write_text(json.dumps(dizin, ensure_ascii=False, separators=(',', ':')), encoding='utf-8')
    print(len(parcalar), 'parça', round(yer / 1e6, 2), 'MB')
