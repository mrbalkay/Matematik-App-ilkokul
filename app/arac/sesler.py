"""Ses efektlerini üretir (telif sorunu yok, hepsi hesapla). Çalıştırma: python3 arac/sesler.py"""
import math, os, random, struct, wave

SR = 22050
random.seed(7)
K = os.path.join(os.path.dirname(__file__), '..', 'assets', 'ses')

def yaz(ad, ornek):
    en = max(1e-6, max(abs(x) for x in ornek))
    n = len(ornek)
    son = min(n, 300)
    for i in range(son):
        ornek[n - 1 - i] *= i / son
    with wave.open(os.path.join(K, ad + '.wav'), 'wb') as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes(b''.join(struct.pack('<h', int(x / en * 23000)) for x in ornek))

def ton(f0, f1, sn, sonum=5, harm=((1, 1), (2, .25)), titre=0, atak=.006):
    faz, out = 0, []
    n = int(SR * sn)
    for i in range(n):
        t = i / SR
        f = f0 * (f1 / f0) ** (i / n) * (1 + titre * math.sin(2 * math.pi * 7 * t))
        faz += 2 * math.pi * f / SR
        out.append(sum(g * math.sin(h * faz) for h, g in harm) * math.exp(-sonum * t) * min(1, t / atak))
    return out

def gurultu(sn, sonum, yumusat=.5):
    out, y = [], 0
    for i in range(int(SR * sn)):
        y += (random.uniform(-1, 1) - y) * yumusat
        out.append(y * math.exp(-sonum * i / SR))
    return out

def karis(*p):
    n = max(int(SR * b) + len(s) for b, s in p)
    out = [0.0] * n
    for b, s in p:
        o = int(SR * b)
        for i, x in enumerate(s):
            out[o + i] += x
    return out

can = ((1, 1), (2, .4), (3, .15), (4.2, .08))
yaz('dokun', ton(520, 760, .09, 22))
yaz('dogru', karis((0, ton(659, 659, .35, 7, can)), (.11, ton(784, 784, .35, 7, can)), (.22, ton(1047, 1047, .6, 5, can))))
yaz('yanlis', karis((0, ton(330, 300, .22, 9)), (.16, ton(277, 250, .32, 8))))
yaz('pat', karis((0, [x * 1.6 for x in gurultu(.16, 34, .8)]), (0, ton(900, 120, .13, 20))))
yaz('hop', ton(260, 820, .2, 7))
yaz('dus', karis((0, ton(420, 170, .16, 13)), (.1, [x * .5 for x in gurultu(.08, 50, .2)])))
yaz('yildiz', karis(*[(i * .05, ton(f, f, .5, 7, can)) for i, f in enumerate((1047, 1319, 1568, 2093))]))
yaz('tren', karis((0, ton(587, 575, .28, 2, ((1, 1), (1.26, .8), (2, .3)), atak=.03)), (.36, ton(587, 560, .5, 3, ((1, 1), (1.26, .8), (2, .3)), atak=.03))))
g = gurultu(1.7, .9, .18)
yaz('roket', karis((0, [x * 3 * min(1, i / (SR * .35)) for i, x in enumerate(g)]), (0, [x * .35 for x in ton(70, 260, 1.7, .8)])))
yaz('para', karis((0, ton(1976, 1976, .12, 14, can)), (.07, ton(2637, 2637, .4, 8, can))))
def ses_yolu(noktalar, sn, harm):
    faz, out, n = 0, [], int(SR * sn)
    for i in range(n):
        u = i / n
        for (a, fa, ga), (b, fb, gb) in zip(noktalar, noktalar[1:]):
            if a <= u <= b:
                v = (u - a) / (b - a); f = fa + (fb - fa) * v; gg = ga + (gb - ga) * v
                break
        faz += 2 * math.pi * f / SR
        out.append(gg * sum(h_g * math.sin(h * faz) for h, h_g in harm))
    return out
yaz('miyav', ses_yolu([(0, 520, 0), (.15, 760, .8), (.45, 880, 1), (1, 560, 0)], .55, ((1, 1), (2, .6), (3, .35), (4, .15))))
hav = ses_yolu([(0, 300, 0), (.12, 430, 1), (.5, 300, .6), (1, 180, 0)], .15, ((1, 1), (2, .8), (3, .6), (4, .4), (5, .25)))
yaz('hav', karis((0, hav), (.22, hav)))
cik = ses_yolu([(0, 1900, 0), (.3, 2900, 1), (1, 2200, 0)], .09, ((1, 1), (2, .2)))
yaz('cikcik', karis((0, cik), (.13, cik), (.26, cik)))
yaz('yut', karis((0, ton(240, 420, .09, 9)), (.1, ton(260, 520, .1, 9))))
yaz('kutlama', karis(*[(i * .12, ton(f, f, .5, 5, can)) for i, f in enumerate((523, 659, 784, 1047, 784, 1047))], (.72, ton(1319, 1319, .9, 3.5, can))))
