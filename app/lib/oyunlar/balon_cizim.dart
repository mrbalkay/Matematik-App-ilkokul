part of 'balon.dart';

const _balonRenk = [Renk.nar, Renk.gece, Color(0xFF1579B8), Color(0xFFC2410C)];

/// Güneş, bulutlar, gökkuşağı ve geçen kuşlar
class _GokCizer extends CustomPainter {
  _GokCizer(this.s) : super(repaint: s.kare);
  final _BalonSahnesiState s;

  static final _bulut = yol('M10 40q-16-2-10-18 6-12 20-8 6-18 26-14 16 2 18 16 18-4 22 10 2 14-14 14z');
  static final _bulutAlt = yol('M4 32q34 8 80 2-2 6-12 6H10q-4-2-6-8z');
  static const _kusak = [Renk.nar, Renk.turuncu, Renk.gunes, Renk.yaprak, Renk.gece];
  static final _kusakBoya = [for (final r in _kusak) cizgi(r, 6, StrokeCap.butt)];
  static final _gulus = cizgi(Renk.murekkep, 3.2);

  @override
  void paint(Canvas c, Size z) {
    _gunes(c);
    for (var i = 0; i < 3; i++) {
      _bulutCiz(c, i);
    }
    if (!s.az) _kuslar(c, z);
  }

  void _gunes(Canvas c) {
    final m = s._gunesM, r = s._gunesR, k = s.canli, t = s.zaman, mutlu = s._gunesSevinc > 0;
    c
      ..drawCircle(m, r * (1.66 + .06 * sin(t * 1.3) * k), boya(const Color(0xFFB4E9F9)))
      ..save()
      ..translate(m.dx, m.dy)
      ..scale(1 - s._gunesEz.x * .5, 1 + s._gunesEz.x * .5)
      ..save()
      ..rotate(t * .22 * k + s._gunesDon.x);
    for (var i = 0; i < 12; i++) {
      final uz = 1.2 + .1 * sin(t * 2.4 + i * 2.1) * k + (mutlu ? .1 : 0);
      c
        ..rotate(pi / 6)
        ..drawRRect(RRect.fromRectAndRadius(Rect.fromLTRB(-r * .1, -r * (uz + .14), r * .1, -r * .8), Radius.circular(r * .1)), boya(const Color(0xFFFFDC6B)));
    }
    c
      ..restore()
      ..drawCircle(Offset.zero, r, boya(Renk.gunes))
      ..drawPath(yol('M12-42A44 44 0 0 1-22 38Q34 26 12-42z').transform(Matrix4.diagonal3Values(r / 44, r / 44, 1).storage), boya(const Color(0xFFFFB81C)))
      ..scale(r / 44);
    final b = s._bakis == null ? 0.0 : ((s._bakis!.dx - m.dx) / 90).clamp(-3.0, 3.0);
    gozCiz(c, const Offset(-14, -5), const Offset(12, -5), 5.2, kapali: k * kirp(t, 2), mutlu: mutlu, bak: b);
    c
      ..drawOval(const Rect.fromLTWH(-31, 4, 11, 7), boya(const Color(0xFFFF9C5B)))
      ..drawOval(const Rect.fromLTWH(17, 4, 11, 7), boya(const Color(0xFFFF9C5B)))
      ..drawArc(Rect.fromCenter(center: const Offset(-1, 6), width: mutlu ? 22 : 17, height: mutlu ? 20 : 13), .25, pi - .5, false, _gulus)
      ..restore();
  }

  void _bulutCiz(Canvas c, int i) {
    final m = s._bulutM(i), b = s._bulutB * const [1.05, .95, .85][i], t = s._bulutT[i], e = s._bulutEz[i].x;
    c
      ..save()
      ..translate(m.dx, m.dy);
    if (t > .7 && t < 3.5) {
      final g = yumusak((t - .7) / .6), g2 = yumusak((t - 2.8) / .7);
      for (var j = 0; j < 5; j++) {
        c.drawArc(Rect.fromCircle(center: Offset(0, 14 * b), radius: (58 - j * 5.6) * b), pi + pi * g2, pi * (g - g2).clamp(0, 1), false, _kusakBoya[j]);
      }
    }
    final nefes = .02 * sin(s.zaman * 1.1 + i) * s.canli;
    c
      ..scale(b * (1 - e * .6 + nefes), b * (1 + e * .6 - nefes))
      ..translate(-43, -22)
      ..drawPath(_bulut, boya(Colors.white))
      ..drawPath(_bulutAlt, boya(const Color(0xFFD8EEF8)));
    // Dokunulunca yüzü belirir
    if (t < 3.5) {
      gozCiz(c, const Offset(36, 22), const Offset(52, 22), 2.6, mutlu: t > .25);
      c
        ..drawOval(const Rect.fromLTWH(26, 25, 7, 4), boya(const Color(0xFFFFB8A8)))
        ..drawOval(const Rect.fromLTWH(55, 25, 7, 4), boya(const Color(0xFFFFB8A8)));
    }
    c.restore();
  }

  void _kuslar(Canvas c, Size z) {
    for (var i = 0; i < 2; i++) {
      final u = (s.zaman * .085 + i * .07) % 1.25, x = -40 + u * (z.width + 80), y = z.height * (.42 + i * .05) + sin(s.zaman * 1.4 + i) * 9, b = s._bulutB * (.9 - i * .15);
      if (u > 1.05) continue;
      final k = sin(s.zaman * 9 + i * 2);
      c
        ..save()
        ..translate(x, y)
        ..scale(b)
        ..rotate(-.06 + .05 * k)
        ..drawPath(yol('M-20 2l-9-5 1 9z'), boya(const Color(0xFF1579B8)))
        ..drawOval(const Rect.fromLTWH(-21, -7, 34, 15), boya(const Color(0xFF2E9BD6)))
        ..drawCircle(const Offset(12, -5), 8, boya(const Color(0xFF2E9BD6)))
        ..drawPath(yol('M19-7l8 3-8 3z'), boya(Renk.gunes))
        ..drawCircle(const Offset(14, -7), 1.8, boya(Renk.murekkep))
        ..translate(-3, -3)
        ..scale(1, k)
        ..drawPath(yol('M-9 0q-4-16-11-20 20 1 23 20z'), boya(const Color(0xFF1579B8)))
        ..restore();
    }
  }

  @override
  bool shouldRepaint(_GokCizer o) => false;
}

class _TepeCizer extends CustomPainter {
  _TepeCizer(this.cayir);
  final double cayir;

  @override
  void paint(Canvas c, Size z) {
    c
      ..save()
      ..translate(0, z.height - cayir * .66)
      ..scale(z.width / 390, cayir / 112)
      ..drawPath(yol('M0 0q90-60 190-20t200-30v300H0z'), boya(const Color(0xFF7CCB6B)))
      ..drawPath(yol('M0 42q110-46 220-10t170-20v300H0z'), boya(Renk.yaprak))
      ..restore();
  }

  @override
  bool shouldRepaint(_TepeCizer o) => o.cayir != cayir;
}

/// Ağaçlar, köpek, kelebek ve ipucu kartı
class _CayirCizer extends CustomPainter {
  _CayirCizer(this.s) : super(repaint: s.kare);
  final _BalonSahnesiState s;

  @override
  void paint(Canvas c, Size z) {
    for (var i = 0; i < 2; i++) {
      _cicek(c, Offset(z.width * (i == 0 ? .2 : .8), 0), i);
      _agac(c, i);
    }
    _kopek(c);
    _kelebek(c);
    if (s._kartYay.x > .01) _kart(c);
  }

  void _cicek(Canvas c, Offset o, int i) {
    for (var j = 0; j < 3; j++) {
      final x = o.dx + (j - 1) * 24, y = s._alan.height - s._cayir * (.16 + .09 * (j % 2)), a = .16 * sin(s.zaman * 1.5 + x) * s.canli;
      c
        ..save()
        ..translate(x, y)
        ..scale(s._agacB * .85)
        ..rotate(a)
        ..drawLine(Offset.zero, const Offset(0, -13), _sap);
      for (var k = 0; k < 5; k++) {
        c.drawCircle(const Offset(0, -16) + kutup(k * 2 * pi / 5 + a, 4.2), 3.4, boya((i + j).isEven ? Colors.white : const Color(0xFFFFB8A8)));
      }
      c
        ..drawCircle(const Offset(0, -16), 2.8, boya(Renk.gunes))
        ..restore();
    }
  }

  static final _sap = cizgi(Renk.yaprakKoyu, 2.6);

  void _agac(Canvas c, int i) {
    final m = s._agacM(i), a = s._agac[i].x * .35 + .035 * sin(s.zaman * 1.2 + i * 2) * s.canli;
    c
      ..save()
      ..translate(m.dx, m.dy)
      ..scale(s._agacB * (i == 0 ? .95 : 1.05))
      ..rotate(a * .3)
      ..drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-5, -24, 10, 28), const Radius.circular(4)), boya(const Color(0xFFA8612F)))
      ..translate(0, -22)
      ..rotate(a)
      ..translate(0, 22)
      ..scale(1 + a.abs() * .12, 1 - a.abs() * .12)
      ..drawCircle(const Offset(0, -42), 26, boya(Renk.yaprak))
      ..drawPath(yol('M10-66a26 26 0 0 1-22 47 30 30 0 0 0 22-47z'), boya(Renk.yaprakKoyu))
      ..restore();
  }

  static const _krem = Color(0xFFF1CF9B), _kremKoyu = Color(0xFFD9AE72), _kara = Color(0xFF40302B);
  static final _bacak = cizgi(_krem, 7), _bacakArka = cizgi(_kremKoyu, 7), _kuyruk = cizgi(_krem, 7);

  void _kopek(Canvas c) {
    final m = s._kopekM, t = s.zaman, zip = s._kopekZipla.x, mutlu = s._kopekT < 1.4;
    final f = s._adimFaz, kos = s.canli, takla = s._kopekT < .6 && !s.az ? s._kopekT / .6 : 0.0;
    final y = s._kopekYon.abs() < .25 ? .25 * (s._kopekYon < 0 ? -1 : 1) : s._kopekYon;
    final sek = kos * (sin(f * 2).abs() * 4), b = s._kopekB;
    c
      ..drawOval(Rect.fromCenter(center: m + const Offset(0, 1), width: 48 * b * (1 - zip.clamp(0, 1) * .4), height: 7 * b), boya(const Color(0xFF5DB653)))
      ..save()
      ..translate(m.dx, m.dy - zip * 46 * b - sek * b)
      ..scale(b * y, b)
      ..translate(0, -24)
      ..rotate(-2 * pi * yumusak(takla) + sin(f * 2) * .06 * kos)
      ..translate(0, 24);
    void ayak(double x, double faz, Paint p) {
      final a = sin(f * 2 + faz) * .75 * kos + (zip > .15 ? (x < 0 ? .7 : -.7) : 0);
      c.drawLine(Offset(x, -15), Offset(x - sin(a) * 13, -15 + cos(a) * 12 + sek * .4), p);
    }

    ayak(-13, pi, _bacakArka);
    ayak(13, 0, _bacakArka);
    final kuy = .5 * sin(t * (mutlu ? 22 : 10)) * (mutlu ? 1 : kos);
    c
      ..save()
      ..translate(-21, -26)
      ..rotate(kuy)
      ..drawPath(yol('M0 0q-12-2-12-14'), _kuyruk)
      ..restore()
      ..drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-25, -34, 48, 22), const Radius.circular(11)), boya(_krem))
      ..drawPath(yol('M-20-16q20 6 40-3-2 7-9 7h-24q-5 0-7-4z'), boya(_kremKoyu));
    ayak(-18, 0, _bacak);
    ayak(17, pi, _bacak);
    c
      ..drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(12, -37, 8, 18), const Radius.circular(4)), boya(Renk.nar))
      ..save()
      ..translate(20, -37)
      ..rotate(-.12 + .08 * sin(f * 2 + 1) * kos)
      ..drawCircle(const Offset(3, -4), 13.5, boya(_krem))
      ..drawOval(const Rect.fromLTWH(8, -5, 16, 12), boya(_kara))
      ..drawOval(const Rect.fromLTWH(19, -6, 6, 5), boya(Renk.murekkep));
    if (mutlu) {
      c.drawPath(yol('M12 5q5 9 9 0z'), boya(Renk.nar));
    }
    gozCiz(c, const Offset(4, -8), const Offset(13, -8), 2.3, kapali: kos * kirp(t, 5), mutlu: mutlu);
    c
      ..translate(-5, -12)
      ..rotate(.25 + .4 * sin(f * 2 - .8) * kos + (mutlu ? .5 : 0))
      ..drawPath(yol('M-4-2q8-3 9 4 0 14-6 14-7-1-3-18z'), boya(_kara))
      ..restore()
      ..restore();
  }

  void _kelebek(Canvas c) {
    final t = s.zaman, b = s._kopekB, k = s.canli, w = s._alan.width;
    final x = s.az ? w * .5 + 64 * b : s._kopekX + s._kopekYon * (66 + 9 * sin(t * 1.3)) * b, m = Offset(x, s._kopekM.dy - (58 + 11 * sin(t * 2.3) * k) * b), kan = .35 + .65 * (k == 0 ? 1 : sin(t * 15).abs());
    for (final y in const [-1.0, 1.0]) {
      c
        ..save()
        ..translate(m.dx, m.dy)
        ..rotate(.2 * sin(t * 3))
        ..scale(y * kan * b, b)
        ..drawPath(yol('M0 0q3-14 12-11 5 6-12 11z'), boya(const Color(0xFFFF7D66)))
        ..drawPath(yol('M0 0q12 0 9 7-5 4-9-7z'), boya(Renk.gunes))
        ..restore();
    }
    c.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: m, width: 2.6 * b, height: 11 * b), const Radius.circular(2)), boya(Renk.murekkep));
  }

  // ---- ipucu kartı ----

  void _kart(Canvas c) {
    final k = s._kart, q = s.widget.soru, az = s.az;
    final y = (1 - s._kartYay.x) * (k.height + 30);
    c
      ..save()
      ..translate(0, y)
      ..drawRRect(RRect.fromRectAndRadius(k.shift(const Offset(0, 5)), const Radius.circular(22)), boya(const Color(0xFF237A3F)))
      ..drawRRect(RRect.fromRectAndRadius(k, const Radius.circular(22)), boya(const Color(0xFFFFFBEF)));
    final topla = q.konu == Konu.toplama, bas = topla ? max(q.a, q.b) : q.a, adim = topla ? min(q.a, q.b) : q.b, yon = topla ? 1 : -1;
    if (adim <= 5 || bas <= 20 && q.cevap <= 20 && adim <= 10) {
      _sayiDogrusu(c, k, bas, adim, yon, az);
    } else if (max(bas, q.cevap) <= 20) {
      _onluk(c, k, q.a, q.b, az);
    } else {
      _atlamali(c, k, bas, _adimlar(bas, adim, yon), yon, az);
    }
    c.restore();
  }

  static final _hat = cizgi(Renk.murekkep, 3.5), _atlama = cizgi(Renk.turuncu, 3);

  /// Tavşan başlangıç sayısından sonuca doğru adım adım zıplar; son sayı çocuğa bırakılır
  void _sayiDogrusu(Canvas c, Rect k, int bas, int adim, int yon, bool az) {
    final aralik = min((k.width - 64) / max(1, adim), k.height * .78), en = aralik * adim, hatY = k.bottom - k.height * .33;
    final x0 = k.center.dx - yon * en / 2, yuk = k.height * .25, yazB = k.height * .2;
    double x(num i) => x0 + yon * aralik * i;
    c.drawLine(Offset(k.center.dx - en / 2 - 16, hatY), Offset(k.center.dx + en / 2 + 16, hatY), _hat);
    const hiz = .75;
    final dongu = .8 + adim * hiz + 2.4, t = az ? dongu - .01 : s._kartT % dongu, ilerle = ((t - .8) / hiz).clamp(0.0, adim.toDouble()), tam = ilerle.floor(), ic = ilerle - tam;
    for (var i = 0; i <= adim; i++) {
      final ulasti = i <= ilerle + .001, o = Offset(x(i), hatY);
      c.drawCircle(o, i == 0 || i == adim ? 6.5 : 5, boya(ulasti ? Renk.turuncu : Renk.murekkep));
      final yz = Offset(x(i), hatY + k.height * .175);
      if (i == adim && adim > 0) {
        final nab = az ? 1.0 : 1 + .12 * sin(s.zaman * 5).abs();
        c.drawCircle(yz, yazB * .68 * nab, boya(Renk.gunes));
        yaziCiz(c, '?', yz, yazB, Renk.murekkep, olcek: nab);
      } else {
        yaziCiz(c, '${bas + yon * i}', yz, yazB, Renk.murekkep);
      }
      if (i > 0 && i <= tam) {
        c.drawArc(Rect.fromLTRB(min(x(i - 1), x(i)) + 3, hatY - yuk - 5, max(x(i - 1), x(i)) - 3, hatY + yuk - 5), pi, pi, false, _atlama);
        final sm = Offset(x(i - .5), hatY - yuk - 7), r = min(k.height * .11, aralik * .36);
        c.drawCircle(sm, r, boya(Renk.turuncu));
        yaziCiz(c, '$i', sm, r * 1.55, Colors.white);
      }
    }
    final zip = sin(pi * ic), yer = Offset(x(tam + yumusak(ic)), hatY - 6 - zip * yuk * 1.25);
    // Yere değerken basılır, havada uzar
    final bas2 = ic == 0 ? .05 * sin(s.zaman * 4) * s.canli : (ic < .15 || ic > .88 ? -.16 : .12);
    _tavsan(c, yer, k.height / 100 * .8, yon, bas2, zip);
  }

  static const _tGolge = Color(0xFFD9DDF0);

  void _tavsan(Canvas c, Offset m, double b, int yon, double esne, double hava) {
    c
      ..save()
      ..translate(m.dx, m.dy)
      ..scale(b * yon * (1 - esne), b * (1 + esne))
      ..rotate(-hava * .18);
    for (final x in const [3.0, 9.0]) {
      c
        ..save()
        ..translate(x, -25)
        ..rotate(-.15 - hava * .9 + .06 * sin(s.zaman * 3 + x) * s.canli)
        ..drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-3.6, -19, 7.2, 22), const Radius.circular(3.6)), boya(x < 5 ? _tGolge : const Color(0xFFC4CAE6)))
        ..drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-1.6, -15, 3.2, 14), const Radius.circular(1.6)), boya(const Color(0xFFFFB8A8)))
        ..restore();
    }
    c
      ..drawCircle(const Offset(-15, -8), 5, boya(Colors.white))
      ..drawCircle(const Offset(-15, -8), 5, boya(const Color(0xFFC4CAE6)))
      ..drawOval(const Rect.fromLTWH(-15, -18, 27, 19), boya(_tGolge))
      ..drawOval(Rect.fromLTWH(-13, -4 + hava * 3, 15, 6), boya(const Color(0xFFC4CAE6)))
      ..drawOval(Rect.fromLTWH(3, -4 + hava * 2, 10, 5), boya(const Color(0xFFC4CAE6)))
      ..drawCircle(const Offset(8, -20), 10, boya(_tGolge))
      ..drawCircle(const Offset(12, -22), 1.9, boya(Renk.murekkep))
      ..drawCircle(const Offset(17.5, -18.5), 1.8, boya(Renk.nar))
      ..drawOval(const Rect.fromLTWH(7, -18, 6, 4), boya(const Color(0xFFFFB8A8)))
      ..restore();
  }

  static final _carpi = cizgi(Renk.murekkep, 3);

  /// Onluk çerçeveler: a tane dolu, b tanesi sırayla çizilir
  void _onluk(Canvas c, Rect k, int a, int b, bool az) {
    final h = min((k.width - 44) / 10.4, (k.height - 18) / 2), t = az ? 99.0 : s._kartT % (1 + b * .4 + 2.6), cizilen = ((t - 1) / .4).floor().clamp(0, b);
    final x0 = k.center.dx - h * 5.2;
    for (var i = 0; i < 20; i++) {
      final x = x0 + (i % 10 ~/ 5) * 0 + (i ~/ 10) * h * 5.4 + (i % 5) * h, y = k.center.dy - h + (i % 10 ~/ 5) * h, kutu = Rect.fromLTWH(x + 1.5, y + 1.5, h - 3, h - 3), m = kutu.center;
      c.drawRRect(RRect.fromRectAndRadius(kutu, Radius.circular(h * .22)), boya(const Color(0xFFE6F4D6)));
      if (i >= a) continue;
      final gitti = a - 1 - i < cizilen;
      c.drawCircle(m, h * .33, boya(gitti ? const Color(0xFFD3D7E4) : Renk.nar));
      if (gitti) {
        final d = h * .2;
        c
          ..drawLine(m - Offset(d, d), m + Offset(d, d), _carpi)
          ..drawLine(m + Offset(-d, d), m + Offset(d, -d), _carpi);
      } else {
        c.drawCircle(m - Offset(h * .1, h * .12), h * .07, boya(const Color(0xFFFFB0A3)));
      }
    }
  }

  /// Yazılı ipucunun adımları: önce en büyük basamak, kalan da yuvarlak sayıda durarak (93 − 29: 20, 3, 6)
  static List<int> _adimlar(int bas, int adim, int yon) {
    final us = adim >= 1000 ? 1000 : (adim >= 100 ? 100 : 10), ilk = adim ~/ us * us, son = adim - ilk, ara = bas + yon * ilk;
    final yuvarlaga = yon > 0 ? (us - ara % us) % us : ara % us;
    return [
      if (ilk > 0) ilk,
      if (yuvarlaga > 0 && yuvarlaga < son) ...[yuvarlaga, son - yuvarlaga] else if (son > 0) son,
    ];
  }

  /// Boş sayı doğrusu: tavşan büyük adımlarla zıplar, her durakta varılan sayı belirir
  void _atlamali(Canvas c, Rect k, int bas, List<int> adimlar, int yon, bool az) {
    final n = adimlar.length, hatY = k.bottom - k.height * .33, yuk = k.height * .3, yazB = k.height * .21;
    // Büyük adım daha geniş çizilir
    final pay = [for (final a in adimlar) 1 + .22 * (log(a) / ln10)], genis = min(k.width - 2 * (16 + yazB * .32 * '$bas'.length), k.height * 1.5 * n), birim = genis / pay.fold(0.0, (t, x) => t + x);
    final yerler = [k.center.dx - yon * genis / 2], sayilar = [bas];
    for (var i = 0; i < n; i++) {
      yerler.add(yerler.last + yon * pay[i] * birim);
      sayilar.add(sayilar.last + yon * adimlar[i]);
    }
    c.drawLine(Offset(k.center.dx - genis / 2 - 16, hatY), Offset(k.center.dx + genis / 2 + 16, hatY), _hat);
    const hiz = 1.3;
    final dongu = .8 + n * hiz + 2.8, t = az ? dongu - .01 : s._kartT % dongu, ilerle = ((t - .8) / hiz).clamp(0.0, n.toDouble()), tam = ilerle.floor();
    // Her adımda önce zıplar, sonra konup sayıyı okutur
    final ic = ((ilerle - tam) / .7).clamp(0.0, 1.0);
    for (var i = 0; i <= n; i++) {
      final ulasti = i < tam + (ic == 1 ? 2 : 1);
      c.drawCircle(Offset(yerler[i], hatY), i == 0 || i == n ? 6.5 : 5, boya(ulasti ? Renk.turuncu : Renk.murekkep));
      final yz = Offset(yerler[i], hatY + k.height * .18);
      if (i == n) {
        final nab = az ? 1.0 : 1 + .12 * sin(s.zaman * 5).abs();
        c.drawCircle(yz, yazB * .68 * nab, boya(Renk.gunes));
        yaziCiz(c, '?', yz, yazB, Renk.murekkep, olcek: nab);
      } else if (ulasti) {
        yaziCiz(c, '${sayilar[i]}', yz, yazB, Renk.murekkep);
      }
      if (i > 0 && (i <= tam || i == tam + 1 && ic > 0)) {
        final x0 = yerler[i - 1], x1 = yerler[i], u = i <= tam ? 1.0 : yumusak(ic);
        c.drawArc(Rect.fromLTRB(min(x0, x1) + 3, hatY - yuk - 5, max(x0, x1) - 3, hatY + yuk - 5), yon > 0 ? pi : 0, yon * pi * u, false, _atlama);
        final m = '${yon > 0 ? '+' : '−'}${adimlar[i - 1]}', pb = k.height * .17, sm = Offset((x0 + x1) / 2, hatY - yuk - 5), o = i <= tam ? 1.0 : yumusak(ic * 3);
        c.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: sm, width: (yaziEni(m, pb) + pb * .8) * o, height: pb * 1.3 * o), Radius.circular(pb * .65)), boya(Renk.turuncu));
        yaziCiz(c, m, sm, pb, Colors.white, olcek: o);
      }
    }
    final zip = sin(pi * ic), x = tam >= n ? yerler[n] : yerler[tam] + (yerler[tam + 1] - yerler[tam]) * yumusak(ic);
    _tavsan(c, Offset(x, hatY - 6 - zip * yuk * .9), k.height / 100 * .62, yon, ic == 0 || ic == 1 ? .05 * sin(s.zaman * 4) * s.canli : (ic < .15 || ic > .88 ? -.16 : .12), zip);
  }

  @override
  bool shouldRepaint(_CayirCizer o) => false;
}

/// Balonlar, yolcular, parçacıklar ve uçan sayı
class _BalonCizer extends CustomPainter {
  _BalonCizer(this.s) : super(repaint: s.kare);
  final _BalonSahnesiState s;

  static final _govde = yol('M62 4c34 0 54 26 54 58 0 38-30 76-54 76S8 100 8 62C8 30 28 4 62 4z').shift(const Offset(-62, -71));
  static final _govdeGolge = yol('M92 13c16 11 24 29 24 49 0 38-30 76-54 76-7 0-14-3-21-8 46-10 68-66 51-117z').shift(const Offset(-62, -71));
  static final _dugum = yol('M52 146l10-14 10 14z').shift(const Offset(-62, -71));
  static final _parlak = yol('M26 52q4-22 22-30').shift(const Offset(-62, -71));
  static final _ip = cizgi(Renk.murekkep, 2.5), _isik = cizgi(const Color(0xB3FFFFFF), 8);
  static const _solgun = Color(0xFFA9C3D6);

  @override
  void paint(Canvas c, Size z) {
    for (final b in s._balonlar) {
      if (b.hal != _Hal.soniyor && b.hal != _Hal.patladi && b.hal != _Hal.sisiyor) _balon(c, b);
    }
    for (final b in s._balonlar) {
      if (b.hal == _Hal.soniyor || b.hal == _Hal.sisiyor) _balon(c, b);
    }
    for (final p in s._parcalar) {
      p.ciz(c);
    }
    final d = s._dogru;
    if (d != null && d.hal == _Hal.patladi) {
      _kurtulan(c, d);
      _sayiUc(c, d, z);
    }
  }

  void _yolcu(Canvas c, int i, {double kanat = 0, bool mutlu = false, double bak = 0}) {
    final g = s.canli * kirp(s.zaman, i * 1.3);
    switch (i % 4) {
      case 0:
        kusCiz(c, renk: const Color(0xFFFFD84D), golge: const Color(0xFFF2B41F), kanat: kanat, goz: g, mutlu: mutlu, bak: bak);
      case 1:
        ariCiz(c, kanat: kanat, goz: g, mutlu: mutlu, bak: bak);
      case 2:
        kusCiz(c, renk: const Color(0xFFFF9C8B), golge: const Color(0xFFF2705B), kanat: kanat, goz: g, mutlu: mutlu, bak: bak);
      default:
        kusCiz(c, renk: const Color(0xFF7FDCEB), golge: const Color(0xFF3BB9D1), kanat: kanat, goz: g, mutlu: mutlu, bak: bak);
    }
  }

  void _balon(Canvas c, _Balon b) {
    final boy = b.boy.x.clamp(0.0, 1.6), o = s._olcek * boy;
    if (o <= .01) return;
    final m = s._yer(b), sonuk = b.hal == _Hal.sonuk, soniyor = b.hal == _Hal.soniyor, k = s.canli, t = s.zaman + b.i * 1.7;
    var sx = 1 - b.ez.x * .9 + .012 * sin(t * 2.1) * k, sy = 1 + b.ez.x * .9 - .012 * sin(t * 2.1) * k;
    if (b.hal == _Hal.sisiyor) {
      final u = (b.t / .26).clamp(0.0, 1.0), g = u < .25 ? -.1 * sin(pi * u / .25) : .27 * yumusak((u - .25) / .75);
      sx += g + .02 * sin(b.t * 90);
      sy += g - .02 * sin(b.t * 90);
    }
    if (soniyor) {
      final ti = .09 * sin(b.t * 46);
      sx += ti - .1;
      sy += .1 - ti;
    }
    final renk = sonuk ? Color.lerp(_balonRenk[b.i % 4], _solgun, .7)! : _balonRenk[b.i % 4];
    final golge = Color.lerp(renk, Renk.murekkep, .16)!;
    c
      ..save()
      ..translate(m.dx, m.dy)
      ..rotate(b.egim.x + b.yon + (sonuk ? .16 : 0))
      ..scale(o);
    // İp: ucu balonun hareketini geriden izler
    if (!soniyor) {
      final u = b.ip.x / max(.4, s._olcek) + 5 * sin(t * 1.9) * k, ipB = sonuk ? 26.0 : 42.0 - 18 * s._kartYay.x.clamp(0, 1);
      c.drawPath(
        Path()
          ..moveTo(0, 70)
          ..cubicTo(-9 - u * .3, 70 + ipB * .35, 9 + u * .2, 70 + ipB * .6, u + 2, 70 + ipB),
        _ip,
      );
    }
    final me = b.merak.x;
    if (me > .02 && !sonuk) {
      final yan = b.i.isEven ? 1.0 : -1.0;
      c
        ..save()
        ..translate(yan * (26 + 17 * me) * s._genis, -38 - 22 * me)
        ..rotate(yan * .5 * me + .1 * sin(t * 6) * k)
        ..scale(.95);
      _yolcu(c, b.i, kanat: .5 + .5 * sin(t * 12), mutlu: b.hal == _Hal.ayriliyor, bak: -yan * .8);
      c.restore();
    }
    c
      ..save()
      ..translate(0, 65)
      ..scale(s._genis * sx, sy)
      ..translate(0, -65)
      ..drawPath(_dugum, boya(renk))
      ..drawPath(_govde, boya(renk))
      ..drawPath(_govdeGolge, boya(golge));
    if (!sonuk) c.drawPath(_parlak, _isik);
    c.restore();
    if (sonuk) _bant(c);
    final m2 = '${b.deger}', pb = _punto(m2);
    yaziCiz(c, m2, Offset(0, m2.length > 2 ? 7 : -5), pb, sonuk ? Renk.murekkep : Colors.white, olcek: (sx + sy) / 2);
    c.restore();
  }

  /// Denenmiş balonda yara bandı
  void _bant(Canvas c) {
    c
      ..save()
      ..translate(20 * s._genis, 34)
      ..rotate(-.7)
      ..drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-17, -6, 34, 12), const Radius.circular(6)), boya(const Color(0xFFFFD9B0)))
      ..drawRect(const Rect.fromLTWH(-6, -6, 12, 12), boya(const Color(0xFFF2B98A)));
    for (final p in const [Offset(-2.4, -2.4), Offset(2.4, -2.4), Offset(-2.4, 2.4), Offset(2.4, 2.4)]) {
      c.drawCircle(p, 1, boya(const Color(0xFFB97B4B)));
    }
    c.restore();
  }

  /// Sayının balona sığan puntosu
  double _punto(String m) {
    final yer = 84 * s._genis, en = yaziEni(m, 54);
    return en <= yer ? 54 : 54 * yer / en;
  }

  /// Patlayan balondan çıkan yolcu kanat çırpıp sevinir
  void _kurtulan(Canvas c, _Balon b) {
    final t = b.t, gir = Curves.easeOutBack.transform((t / .35).clamp(0, 1)), zip = s.az ? 0.0 : sin(t * 9).abs() * 16, bas = b.ev + b.sapma, enUst = 190 * s._olcek.clamp(.8, 1.4);
    final m = Offset(bas.dx, bas.dy + max(0, enUst - bas.dy) * yumusak(t / .5));
    c
      ..save()
      ..translate(m.dx, m.dy + 10 - zip * s._olcek)
      ..scale(1.9 * gir * s._olcek)
      ..rotate(s.az ? 0 : sin(t * 9) * .16);
    _yolcu(c, b.i, kanat: s.az ? 1 : .55 + .45 * sin(t * 26), mutlu: true);
    c.restore();
  }

  void _sayiUc(Canvas c, _Balon b, Size z) {
    final t = b.t, u = yumusak(t / .6), m = b.ev + b.sapma, h = Offset(z.width / 2, 58 * s._olcek.clamp(.8, 1.4) + 6);
    final yol = Offset.lerp(m - Offset(0, 30 * s._olcek), h, u)! - Offset(0, sin(pi * u) * 30);
    final vur = t > .6 ? 1 + .22 * exp(-(t - .6) * 6) * cos((t - .6) * 18) : .7 + .3 * u, sy = '${b.deger}';
    final pb = 64 * s._olcek.clamp(.8, 1.4), en = max(yaziEni(sy, pb) + pb * .8, pb * 1.5), bY = pb * 1.35;
    // Kart soru yazısının altında kalır
    final o = Offset(yol.dx, max(yol.dy, bY / 2 * vur + 4));
    c
      ..save()
      ..translate(o.dx, o.dy)
      ..scale(vur);
    final k = RRect.fromRectAndRadius(Rect.fromCenter(center: Offset.zero, width: en, height: bY), Radius.circular(bY / 2));
    c
      ..drawRRect(k.shift(Offset(0, pb * .1)), boya(const Color(0xFF8FB4CC)))
      ..drawRRect(k, boya(Colors.white));
    yaziCiz(c, sy, Offset.zero, pb, Renk.murekkep);
    c.restore();
  }

  @override
  bool shouldRepaint(_BalonCizer o) => false;
}
