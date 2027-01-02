"""Arka plan müziklerini üretir: açılış ve oyun (özgün ezgi, hepsi hesapla; telif sorunu yok). numpy ve ffmpeg gerekir.
Çalıştırma: python3 arac/muzik.py"""
import os, subprocess
import numpy as np

SR = 44100
SALLAN = .06  # ikinci yarım vuruşlar hafif gecikir
rng = np.random.default_rng(7)
CIKTI = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'assets', 'ses')

NOTA = dict(C=0, D=2, E=4, F=5, G=7, A=9, B=11)
def hz(n): return 440 * 2 ** ((NOTA[n[0]] + 12 * (int(n[1]) + 1) - 69) / 12)

def basla(tempo, olcu):
    global VURUS, OLCU, karisim
    VURUS, OLCU = 60 / tempo, olcu
    karisim = np.zeros((int(SR * (OLCU * 4 * VURUS + 3)), 2))

def zaman(v): return (v + (SALLAN if v % 1 == .5 else 0)) * VURUS

def ekle(v, ses, guc, yan=0., kayma=0.):
    i = int(SR * (zaman(v) + kayma)); n = min(len(ses), len(karisim) - i)
    karisim[i:i + n, 0] += ses[:n] * guc * np.sqrt((1 - yan) / 2)
    karisim[i:i + n, 1] += ses[:n] * guc * np.sqrt((1 + yan) / 2)

def tahta(f, sn=.9):
    """Ksilofon: kısa tık, hızla sönen üst sesler"""
    t = np.arange(int(SR * sn)) / SR
    s = np.sin(2 * np.pi * f * t) * np.exp(-5.5 * t) + .28 * np.sin(2 * np.pi * 3.93 * f * t) * np.exp(-17 * t) + .07 * np.sin(2 * np.pi * 9.2 * f * t) * np.exp(-40 * t)
    return s * np.minimum(1, t / .003)

def zil(f, sn=1.8):
    t = np.arange(int(SR * sn)) / SR
    return (np.sin(2 * np.pi * f * t) + .3 * np.sin(2 * np.pi * 2.76 * f * t) * np.exp(-5 * t)) * np.exp(-3.2 * t) * np.minimum(1, t / .003)

def tel(f, sn=1.1):
    """Ukulele: Karplus-Strong"""
    n = int(SR / f); b = rng.uniform(-1, 1, n); b = (b + np.roll(b, 1) + np.roll(b, 2)) / 3
    out = []
    for _ in range(int(SR * sn / n) + 1):
        out.append(b); b = .991 * (.5 * b + .5 * np.roll(b, 1))
    s = np.concatenate(out)[:int(SR * sn)]
    t = np.arange(len(s)) / SR
    return s * np.exp(-2.2 * t) * np.minimum(1, (sn - t) / .05)

def bas(f, sn):
    t = np.arange(int(SR * sn)) / SR
    return (np.sin(2 * np.pi * f * t) + .25 * np.sin(4 * np.pi * f * t)) * np.exp(-1.8 * t) * np.minimum(1, t / .01) * np.minimum(1, (sn - t) / .06)

def yastik(f, sn):
    t = np.arange(int(SR * sn)) / SR
    return sum(np.sin(2 * np.pi * f * k * t) for k in (.997, 1.003)) * np.minimum(1, t / .5) * np.minimum(1, (sn - t) / .5)

def celik(sn=.06):
    n = int(SR * sn); g = rng.uniform(-1, 1, n); g = g - np.convolve(g, np.ones(6) / 6, 'same')
    return g * np.exp(-70 * np.arange(n) / SR)

def bitir(ad, oran):
    yol = os.path.join(CIKTI, ad + '.mp3')
    # Küçük oda yankısı
    n = int(SR * 1.1); t = np.arange(n) / SR
    for c in (0, 1):
        y = rng.normal(0, 1, n) * np.exp(-6.5 * t); y = np.convolve(y, np.ones(8) / 8, 'same'); y /= np.sqrt((y ** 2).sum())
        N = len(karisim) + n
        karisim[:, c] += .16 * np.fft.irfft(np.fft.rfft(karisim[:, c], N) * np.fft.rfft(y, N), N)[:len(karisim)]
    s = int(SR * 1.2); karisim[-s:] *= np.linspace(1, 0, s)[:, None] ** 2
    k = np.tanh(karisim / np.abs(karisim).max() * 1.5)
    k *= .85 / np.abs(k).max()
    subprocess.run(['ffmpeg', '-v', 'error', '-y', '-f', 's16le', '-ar', str(SR), '-ac', '2', '-i', '-', '-map_metadata', '-1', '-c:a', 'libmp3lame', '-b:a', oran, yol],
                   input=(k * 32767).astype('<i2').tobytes(), check=True)
    print(f'{ad}: {len(karisim) / SR:.1f} sn, {os.path.getsize(yol) // 1024} KB')

# ---- Açılış: neşeli, tıngır mıngır
basla(108, 20)
AKOR = dict(C=('C3', 'G4 C4 E4 C5'), G=('G2', 'G4 D4 G4 B4'), Am=('A2', 'A4 C4 E4 A4'), F=('F2', 'A4 C4 F4 A4'), Dm=('D3', 'A4 D4 F4 A4'))
A = ['C', 'G', 'Am', 'F', 'C', 'G', 'F/G', 'C']
B = ['F', 'C', 'Dm', 'G']
duzen = ['C', 'C'] + A + B + A[4:] + ['C', 'C']

ezA = ['G4:1 C5:.5 E5:.5 G5:1 E5:1', 'D5:1 B4:.5 D5:.5 G5:2', 'A5:1 G5:.5 E5:.5 C5:1 E5:1', 'F5:1 A5:.5 F5:.5 C5:2',
       'G4:1 C5:.5 E5:.5 G5:1 E5:1', 'D5:1 B4:.5 D5:.5 B5:1 G5:1', 'A5:.5 G5:.5 F5:.5 E5:.5 D5:.5 E5:.5 D5:.5 B4:.5', 'C5:1 E5:.5 G5:.5 C6:2']
ezB = ['A5:1.5 C6:.5 A5:1 F5:1', 'G5:1.5 A5:.5 G5:1 E5:1', 'F5:.5 F5:.5 A5:.5 F5:.5 D5:1 F5:1', 'G5:.5 A5:.5 B5:.5 D6:.5 G5:2']
ezgi = ['C5:.5 E5:.5 G5:.5 C6:.5 G5:1 E5:1', 'C5:.5 E5:.5 G5:.5 C6:.5 E6:2'] + ezA + ezB + ezA[4:] + ['G5:.5 E5:.5 G5:.5 C6:.5 E6:1 C6:1', 'C6:4']

for o, (ak, ez) in enumerate(zip(duzen, ezgi)):
    v0, son = o * 4, o == OLCU - 1
    yari = ak.split('/')
    for y, ad in enumerate(yari):
        uz = 4 // len(yari); kok, tl = AKOR[ad]; teller = tl.split(); v = v0 + y * uz
        for n in teller[:3]: ekle(v, yastik(hz(n), uz * VURUS + .4), .022)
        ekle(v, bas(hz(kok), 1.0 if not son else 2.5), .34)
        if uz == 4 and not son: ekle(v + 2, bas(hz(kok) * 1.5 if ad != 'F' else hz('C3'), .9), .24)
        # Tıngır-mıngır: 1, 2, 2+, 3+, 4
        for d, g in ((0, 1), (1, .7), (1.5, .6), (2.5, .75), (3, .7)) if not son else ((0, 1),):
            if d < uz:
                sira = teller if d != 1.5 else teller[::-1]
                for k, n in enumerate(sira): ekle(v + d, tel(hz(n), 1.1 if not son else 2.4), .15 * g, -.35, k * .012)
    if 2 <= o < OLCU - 1:
        for d in np.arange(0, 4, .5): ekle(v0 + d, celik(), .1 if d % 2 == 1 else .045, .4)
    v = v0
    for p in ez.split():
        n, u = p.split(':'); f = hz(n)
        ekle(v, tahta(f), .5 * rng.uniform(.9, 1.05), .12)
        if o < 2 or o >= 14: ekle(v, zil(2 * f), .07, .5)
        v += float(u)
for k, n in enumerate(('C5', 'E5', 'G5', 'C6', 'E6')): ekle((OLCU - 1) * 4, zil(hz(n), 2.5), .12, .3, .07 * k)

bitir('acilis', '128k')

# ---- Oyun: sakin ve seyrek, soru düşünürken geride kalır. Sonu sessizliğe iner, başa dönüş duyulmaz.
basla(88, 28)
AKOR.update(Em=('E2', 'G4 B3 E4 G4'))
A = ['C', 'Am', 'F', 'G', 'C', 'Am', 'Dm', 'G']
duzen = ['C', 'F'] + A + ['F', 'G', 'Em', 'Am', 'F', 'C', 'Dm', 'G'] + A + ['F', 'C']
ezA = ['G4:1.5 E4:.5 G4:2', 'C5:1.5 A4:.5 E4:2', 'F4:1 A4:1 C5:2', 'B4:1.5 A4:.5 G4:2',
       'G4:1.5 E4:.5 C5:2', 'E5:1.5 C5:.5 A4:2', 'F4:1 A4:1 D5:1 C5:1', 'B4:2 -:2']
ezB = ['A4:1 C5:1 F5:2', 'D5:1.5 B4:.5 G4:2', 'E5:1 D5:1 B4:2', 'C5:1.5 B4:.5 A4:2', 'A4:1 C5:1 F5:1 E5:1', 'E5:1.5 D5:.5 C5:2', 'D5:1 F5:1 E5:1 D5:1', 'D5:2 -:2']
ezgi = ['-:4', '-:4'] + ezA + ezB + ezA[:7] + ['B4:1 D5:1 -:2'] + ['C5:1 A4:1 F4:2', 'E4:1 G4:1 C5:2']
for o, (ad, ez) in enumerate(zip(duzen, ezgi)):
    v0, son = o * 4, o == OLCU - 1
    kok, tl = AKOR[ad]; teller = sorted(tl.split(), key=hz)
    for n in teller[:3]: ekle(v0, yastik(hz(n), 4 * VURUS + .6), .045)
    ekle(v0, bas(hz(kok), 2.2), .26)
    # Tek tek çekilen teller
    for d, k in ((0, 0), (1, 1), (1.5, 2), (2, 3), (3, 2), (3.5, 1)) if not son else ((0, 0), (1, 1), (2, 2), (3, 3)):
        ekle(v0 + d, tel(hz(teller[k]), 1.4), .17, -.3)
    v = v0
    for p in ez.split():
        n, u = p.split(':')
        if n != '-':
            ekle(v, tahta(hz(n), 1.2), .36 * rng.uniform(.9, 1.05), .15)
            if 10 <= o < 18: ekle(v, zil(2 * hz(n)), .045, .5)
        v += float(u)
bitir('oyun', '96k')
