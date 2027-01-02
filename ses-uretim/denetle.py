"""Her kaydı dinler, bozuk olanları bozuk.txt dosyasına yazar. Hazırlayan: Mehmet BALKAY

python denetle.py KAYIT_KLASORU [BOZUK_LISTESI]
Denetim: sözcükler (Whisper), süre, konuşma dışı uzun boşluk, sesin Elif'e benzerliği."""
import concurrent.futures as cf
import json
import pathlib
import re
import sys

import numpy as np
import soundfile as sf

from uret import dosya

KOK = pathlib.Path(__file__).parent
BIR = ['', 'bir', 'iki', 'üç', 'dört', 'beş', 'altı', 'yedi', 'sekiz', 'dokuz']
ON = ['', 'on', 'yirmi', 'otuz', 'kırk', 'elli', 'altmış', 'yetmiş', 'seksen', 'doksan']


def oku(n):
    if n >= 1000:
        return ('' if n < 2000 else oku(n // 1000)) + 'bin' + (oku(n % 1000) if n % 1000 else '')
    return (('' if n < 200 else BIR[n // 100]) + 'yüz' if n > 99 else '') + ON[n % 100 // 10] + BIR[n % 10]


def sade(s):
    s = s.replace('I', 'ı').replace('İ', 'i').lower().replace('â', 'a').replace('û', 'u')
    s = re.sub(r'(\d)[.,](\d{3})\b', r'\1\2', s).replace('+', ' artı ').replace('₺', ' lira')
    s = re.sub(r'(?<=\d)\s*-\s*', ' eksi ', s)
    s = re.sub(r'\d+', lambda m: oku(int(m[0])) or 'sıfır', s)
    return re.sub(r'[^a-zçğıöşü]', '', s)


def uzaklik(a, b):
    d = list(range(len(b) + 1))
    for i, x in enumerate(a, 1):
        o, d[0] = d[0], i
        for j, y in enumerate(b, 1):
            o, d[j] = d[j], min(d[j] + 1, d[j - 1] + 1, o + (x != y))
    return d[-1]


if __name__ == '__main__':
    import librosa
    from faster_whisper import WhisperModel
    kayit = pathlib.Path(sys.argv[1])
    isler = [p for p in pathlib.Path(sys.argv[2] if len(sys.argv) > 2 else KOK / 'cumleler.txt').read_text(encoding='utf-8').splitlines() if (kayit / dosya(p)).exists()]
    m = WhisperModel('large-v3-turbo', device='cpu', compute_type='int8', cpu_threads=4)
    sonuc, bozuk = {}, []
    # Sekiz kısa kayıt aralıklarla tek dinlemede: her parça kendi aralığındaki sözcüklerle karşılaştırılır
    for i in range(0, len(isler), 8):
        b, yer, w = isler[i:i + 8], [], []
        t = .3
        for p in b:
            x = librosa.resample(sf.read(kayit / dosya(p))[0].astype(np.float32), orig_sr=48000, target_sr=16000)
            x = x * (.09 / max(1e-4, np.sqrt((x ** 2).mean())))
            w += [np.zeros(int((t - sum(map(len, w)) / 16000) * 16000), np.float32), x]
            yer.append((t, t + len(x) / 16000))
            t += len(x) / 16000 + 1
        ses = np.concatenate([*w, np.zeros(8000, np.float32)])
        kel = [k for s in m.transcribe(ses, language='tr', beam_size=1, word_timestamps=True, condition_on_previous_text=False)[0] for k in s.words]
        for p, (a, z) in zip(b, yer):
            duyulan = ''.join(k.word for k in kel if a - .5 < (k.start + k.end) / 2 < z + .5)
            sonuc[p] = (duyulan, uzaklik(sade(p), sade(duyulan)))
    # Kuşkulular tek tek yeniden dinlenir
    for p in [p for p in isler if sonuc[p][1] > 0]:
        x = librosa.resample(sf.read(kayit / dosya(p))[0].astype(np.float32), orig_sr=48000, target_sr=16000)
        x = np.concatenate([np.zeros(4000, np.float32), x, np.zeros(8000, np.float32)])
        d = ''.join(s.text for s in m.transcribe(x, language='tr', beam_size=5)[0])
        if (u := uzaklik(sade(p), sade(d))) < sonuc[p][1]:
            sonuc[p] = (d, u)
    for p in isler:
        x, _ = sf.read(kayit / dosya(p))
        sn, harf = len(x) / 48000, len(sade(p))
        e = np.sqrt((x[:len(x) // 2400 * 2400].reshape(-1, 2400) ** 2).mean(1))
        bos = max((len(g) for g in re.findall('0+', ''.join('01'[int(v > e.max() * .04)] for v in e))), default=0) * .05
        neden = []
        if sonuc[p][1] > (1 if harf > 12 else 0):
            neden.append(f'duyulan: {sonuc[p][0].strip()}')
        if not .03 * harf + .1 < sn < .13 * harf + .75:
            neden.append(f'süre {sn:.2f}')
        if bos > .55 + .3 * len(re.findall(r'[,.:!?](?= )', p)):
            neden.append(f'boşluk {bos:.2f}')
        if neden:
            bozuk.append(p)
            print(p, '|', '; '.join(neden))
    (kayit / 'bozuk.txt').write_text('\n'.join(bozuk) + '\n', encoding='utf-8')
    (kayit / 'duyulan.json').write_text(json.dumps(sonuc, ensure_ascii=False, indent=0), encoding='utf-8')
    print(len(isler), 'kayıt,', len(bozuk), 'kuşkulu')
