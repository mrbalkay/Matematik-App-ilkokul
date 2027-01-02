"""Cümleleri Elif Öğretmen'in sesiyle üretir. Hazırlayan: Mehmet BALKAY

python uret.py LISTE HEDEF [TOHUM] [ISCI]     LISTE: cumleler.txt ya da eksik/bozuk parçaların listesi
Var olan dosyalar atlanır; yarıda kalırsa yeniden çalıştırmak yeter. Ayrıntı: README.md"""
import hashlib
import os
import pathlib
import sys
import time

import numpy as np
import soundfile as sf
import torch

KOK = pathlib.Path(__file__).parent
ANA = str(KOK / 'ana/1-elif-ogretmen.flac')
# Ana kayıtta okunan metin; ses kimliğini kilitlemek için birebir aynı kalmalı
METIN = 'Merhaba! Hadi birlikte oynayalım. Yedi artı beş kaç eder? Doğru balona dokun. Harika, çok güzel bildin!'


def dosya(parca):
    return hashlib.sha1(parca.encode()).hexdigest()[:16] + '.flac'


def okunacak(parca):
    """'~': arkasından söz gelecek, virgüllü okunur ki ses düşmesin"""
    if parca.endswith(' ~') or parca in ('artı', 'eksi') or parca.endswith((' artı', ' eksi', ' çarpı')) or parca.startswith('Bu ') and parca[-1].isalpha():
        parca = parca.removesuffix(' ~') + ','
    elif parca[-1].isalpha():
        parca += '.'
    return parca[0].replace('i', 'İ').upper() + parca[1:]


def kirp(w, hz=48000):
    """Baştaki ve sondaki sessizliği keser"""
    k = hz // 200
    e = np.sqrt(np.convolve(w ** 2, np.ones(k) / k, 'same'))
    a = np.flatnonzero(e > max(.004, e.max() * .025))
    if not len(a):
        return w[:0]
    w = w[max(0, a[0] - hz // 50):a[-1] + hz // 20].copy()
    n = hz // 100
    w[:n] *= np.linspace(0, 1, n)
    w[-2 * n:] *= np.linspace(1, 0, 2 * n)
    return w


if __name__ == '__main__':
    from voxcpm import VoxCPM
    liste, hedef = pathlib.Path(sys.argv[1]), pathlib.Path(sys.argv[2])
    tohum, isci = int(sys.argv[3]) if len(sys.argv) > 3 else 7, int(sys.argv[4]) if len(sys.argv) > 4 else 4
    hedef.mkdir(parents=True, exist_ok=True)
    isler = [p for p in liste.read_text(encoding='utf-8').splitlines() if p and not (hedef / dosya(p)).exists()]
    isler.sort(key=len)
    torch.set_num_threads(1)
    m = VoxCPM.from_pretrained('openbmb/VoxCPM2', load_denoiser=False, optimize=False).tts_model
    onbellek = m.build_prompt_cache(prompt_text=METIN, prompt_wav_path=ANA, reference_wav_path=ANA)
    # Model bir kez yüklenir, işçiler belleği paylaşır
    for k in range(isci):
        if os.fork() == 0:
            t0 = time.time()
            for i, p in enumerate(isler[k::isci]):
                torch.manual_seed(tohum)
                w = m.generate_with_prompt_cache(target_text=okunacak(p), prompt_cache=onbellek, inference_timesteps=10, cfg_value=2.0)[0]
                gec = hedef / f'_{k}.flac'
                sf.write(gec, kirp(w.squeeze().float().numpy()), 48000)
                gec.rename(hedef / dosya(p))
                print(f'\nPARCA {k} {i + 1}/{len(isler[k::isci])} {time.time() - t0:.0f}sn {p}', flush=True)
            os._exit(0)
    for _ in range(isci):
        os.wait()
    print('\nBITTI', flush=True)
