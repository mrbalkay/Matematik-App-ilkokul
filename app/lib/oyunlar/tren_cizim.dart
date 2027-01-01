part of 'tren.dart';

// Onaylı ekranın renkleri
const _tepe = Color(0xFFFFB59F), _daga = Color(0xFFE77A6B), _dagKoyu = Color(0xFFCF5F55), _cayir = Color(0xFFF7B733), _cayirAcik = Color(0xFFFFCB57), _toprak = Color(0xFFE59A15);
const _vagonRenk = [
  (Color(0xFF1579B8), Color(0xFF0F5C8E), Color(0xFF3C9AD6)),
  (Color(0xFF1F7F3E), Color(0xFF16602E), Color(0xFF3CA45E)),
  (Color(0xFF5A48C8), Color(0xFF43339E), Color(0xFF7D6DE0)),
  (Color(0xFFC2410C), Color(0xFF96300A), Color(0xFFE2652E)),
  (Color(0xFF0E7C8F), Color(0xFF0A5D6C), Color(0xFF2FA3B7)),
];
const _beyazVagon = (Color(0xFFFFFFFF), Color(0xFFD9E6F2), Color(0xFFEAF2FA));

/// Gökyüzü, güneş, dağlar, tepeler ve raylar. Yalnızca kamera kayarken yeniden çizilir (derinlik etkisi).
class _ArkaCizer extends CustomPainter {
  _ArkaCizer(this.kamera, this.o) : super(repaint: kamera);
  final ValueNotifier<double> kamera;
  final _Olcu o;

  @override
  void paint(Canvas c, Size s) {
    final w = s.width, h = s.height, r = o.ray, k = -kamera.value * w;
    c.drawRect(Offset.zero & s, boya(_tepe));
    c.drawCircle(Offset(w * .5 + k * .02, r * .46), min(w * .3, r * .42), boya(const Color(0xFFFFD960)));
    // Dağlar: uzak, yavaş kayar
    c
      ..save()
      ..translate(k * .07, 0);
    final dag = Path()
      ..moveTo(-w * .4, r * .75)
      ..lineTo(-w * .12, r * .2)
      ..lineTo(0, r * .42)
      ..lineTo(w * .23, r * .17)
      ..lineTo(w * .41, r * .37)
      ..lineTo(w * .64, r * .05)
      ..lineTo(w, r * .5)
      ..lineTo(w * 1.16, r * .26)
      ..lineTo(w * 1.5, r * .75)
      ..lineTo(w * 1.5, r)
      ..lineTo(-w * .4, r)
      ..close();
    c
      ..drawPath(dag, boya(_daga))
      ..drawPath(
          Path()
            ..moveTo(w * .64, r * .05)
            ..lineTo(w, r * .5)
            ..lineTo(w * 1.1, r)
            ..lineTo(w * .56, r)
            ..close(),
          boya(_dagKoyu))
      ..drawPath(
          Path()
            ..moveTo(w * .23, r * .17)
            ..lineTo(w * .41, r * .37)
            ..lineTo(w * .36, r)
            ..lineTo(w * .2, r)
            ..close(),
          boya(const Color(0xFFDD6E60)))
      ..restore();
    // Uzak tepe
    c
      ..save()
      ..translate(k * .16, 0)
      ..drawPath(
          Path()
            ..moveTo(-w * .5, r)
            ..lineTo(-w * .5, r * .66)
            ..quadraticBezierTo(0, r * .5, w * .34, r * .58)
            ..quadraticBezierTo(w * .62, r * .48, w * 1.02, r * .57)
            ..quadraticBezierTo(w * 1.3, r * .6, w * 1.5, r * .54)
            ..lineTo(w * 1.5, r)
            ..close(),
          boya(_cayirAcik));
    for (final (x, y, b) in const [(.30, .58, .8), (.345, .585, .6), (.83, .565, .7), (-.2, .62, 1.0), (1.2, .6, 1.0)]) {
      _agac(c, Offset(w * x, r * y), r / 290 * b);
    }
    c.restore();
    // Yakın çayır ve toprak
    c
      ..drawPath(
          Path()
            ..moveTo(0, h)
            ..lineTo(0, r * .76)
            ..quadraticBezierTo(w * .3, r * .66, w * .6, r * .74)
            ..quadraticBezierTo(w * .8, r * .79, w, r * .7)
            ..lineTo(w, h)
            ..close(),
          boya(_cayir))
      ..drawPath(
          Path()
            ..moveTo(0, r + h * .045)
            ..quadraticBezierTo(w * .36, r + h * .015, w, r + h * .035)
            ..lineTo(w, h)
            ..lineTo(0, h)
            ..close(),
          boya(_toprak));
    // Çimen öbekleri ve çiçekler
    final rr = Random(4);
    for (var i = 0; i < 9; i++) {
      final m = Offset(w * (.22 + .62 * rr.nextDouble()), r + h * (.06 + .055 * rr.nextDouble())), b = h * .008 + 2;
      for (final a in const [-.5, 0.0, .5]) {
        c.drawLine(m, m + Offset(sin(a) * b * 1.6, -cos(a) * b * 1.6), cizgi(const Color(0xFFC57F0B), 3));
      }
      if (i % 3 == 0) {
        c
          ..drawCircle(m.translate(0, -b * 1.8), b * .55, boya(Colors.white))
          ..drawCircle(m.translate(0, -b * 1.8), b * .24, boya(Renk.nar));
      }
    }
    _ray(c, w, o.u, o.yol);
    _ray(c, w, o.teker, (_) => o.serit);
  }

  void _ray(Canvas c, double w, double u, double Function(double) y) {
    final adim = 26 * u;
    for (var x = adim * .3; x < w; x += adim) {
      c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x, y(x) + 3 * u, 14 * u, 13 * u), Radius.circular(3 * u)), boya(const Color(0xFFA8612F)));
    }
    final yol = Path()..moveTo(-5, y(0) + 3 * u);
    for (var x = 0.0; x <= w + 10; x += w / 24) {
      yol.lineTo(x, y(x) + 3 * u);
    }
    c.drawPath(yol, cizgi(const Color(0xFF7A4420), 6.5 * u));
  }

  void _agac(Canvas c, Offset m, double s) {
    c
      ..save()
      ..translate(m.dx, m.dy)
      ..scale(s);
    c
      ..drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-4, -16, 8, 20), const Radius.circular(3)), boya(const Color(0xFFA8612F)))
      ..drawCircle(const Offset(0, -28), 19, boya(Renk.yaprak))
      ..drawPath(_agacGolge, boya(Renk.yaprakKoyu))
      ..restore();
  }

  static final _agacGolge = Path()
    ..moveTo(7, -46)
    ..arcToPoint(const Offset(-9, -11), radius: const Radius.circular(19))
    ..arcToPoint(const Offset(7, -46), radius: const Radius.circular(23), clockwise: false)
    ..close();

  @override
  bool shouldRepaint(_ArkaCizer e) => e.o != o;
}

Path _kesikli(Path p, double dolu, double bosluk) {
  final y = Path();
  for (final m in p.computeMetrics()) {
    for (var d = 0.0; d < m.length; d += dolu + bosluk) {
      y.addPath(m.extractPath(d, min(d + dolu, m.length)), Offset.zero);
    }
  }
  return y;
}

final _hayaletKutu = _kesikli(Path()..addRRect(RRect.fromRectAndRadius(const Rect.fromLTRB(-31, -86, 31, -22), const Radius.circular(12))), 8.2, 6.2);
final _hayaletTeker = _kesikli(
    Path()
      ..addOval(Rect.fromCircle(center: const Offset(-17, -11), radius: 9))
      ..addOval(Rect.fromCircle(center: const Offset(17, -11), radius: 9)),
    5,
    4.4);

class _TrenCizer extends CustomPainter {
  _TrenCizer(this.s) : super(repaint: s.kare);
  final _TrenSahnesiState s;

  @override
  bool shouldRepaint(_TrenCizer e) => e.s != s || true;

  @override
  void paint(Canvas c, Size boy) {
    final o = s._o;
    if (o == null) return;
    _bulutlar(c, o);
    _degirmen(c, o);
    _ciftlik(c, o);
    _tren(c, o);
    s._parca.ciz(c);
    _ipucuCiz(c, o);
    _sinyal(c, o);
    _kopek(c, o);
    for (final ust in const [false, true]) {
      for (final a in s._adaylar) {
        if (a.mod == _Mod.takili || (a.mod != _Mod.evde) != ust) continue;
        _aday(c, o, a);
      }
    }
  }

  void _bulutlar(Canvas c, _Olcu o) {
    final w = o.boy.width, b = min(w / 390, 1.9);
    for (final (x, y, k, hiz) in const [(.06, .03, .95, .012), (.55, .1, .7, .018), (.98, .0, .85, .009)]) {
      final gx = ((x + s.bos * hiz + .3 - s._kamera.value * .12) % 1.45 - .3) * w;
      c
        ..save()
        ..translate(gx, o.ray * y + 4 + sin(s.bos * .7 + x * 9) * 3)
        ..scale(k * b);
      c
        ..drawPath(_bulut, boya(Colors.white))
        ..drawPath(_bulutGolge, boya(const Color(0xFFFFE0D6)))
        ..restore();
    }
  }

  static final _bulut = Path()
    ..moveTo(10, 40)
    ..relativeQuadraticBezierTo(-16, -2, -10, -18)
    ..relativeQuadraticBezierTo(6, -12, 20, -8)
    ..relativeQuadraticBezierTo(6, -18, 26, -14)
    ..relativeQuadraticBezierTo(16, 2, 18, 16)
    ..relativeQuadraticBezierTo(18, -4, 22, 10)
    ..relativeQuadraticBezierTo(2, 14, -14, 14)
    ..close();
  static final _bulutGolge = Path()
    ..moveTo(4, 32)
    ..relativeQuadraticBezierTo(34, 8, 80, 2)
    ..relativeQuadraticBezierTo(-2, 6, -12, 6)
    ..lineTo(10, 40)
    ..relativeQuadraticBezierTo(-4, -2, -6, -8)
    ..close();

  void _degirmen(Canvas c, _Olcu o) {
    final k = o.ray / 290;
    c
      ..save()
      ..translate(o.degirmen.dx - s._kamera.value * o.boy.width * .16, o.degirmen.dy)
      ..scale(k);
    c
      ..drawPath(_kule, boya(const Color(0xFFFFF3DD)))
      ..drawPath(_kuleGolge, boya(const Color(0xFFEBD3AE)))
      ..drawRRect(RRect.fromRectAndCorners(const Rect.fromLTRB(-7, -20, 7, 0), topLeft: const Radius.circular(7), topRight: const Radius.circular(7)), boya(const Color(0xFFA8612F)))
      ..drawCircle(const Offset(0, -40), 5, boya(const Color(0xFF8FD9EC)))
      ..drawPath(_kuleCati, boya(Renk.nar))
      ..translate(0, -66)
      ..rotate(s._degirmenAci);
    for (var i = 0; i < 4; i++) {
      c
        ..drawLine(const Offset(0, 0), const Offset(0, -42), cizgi(const Color(0xFF8C5228), 3.2))
        ..drawRRect(RRect.fromRectAndRadius(const Rect.fromLTRB(1, -43, 13, -12), const Radius.circular(3)), boya(Colors.white))
        ..drawRect(const Rect.fromLTRB(1, -29, 13, -26), boya(const Color(0xFFFFB59F)))
        ..rotate(pi / 2);
    }
    c
      ..drawCircle(Offset.zero, 5.5, boya(Renk.gunes))
      ..restore();
  }

  static final _kule = Path()
    ..moveTo(-12, -62)
    ..lineTo(12, -62)
    ..lineTo(19, 0)
    ..quadraticBezierTo(0, 5, -19, 0)
    ..close();
  static final _kuleGolge = Path()
    ..moveTo(4, -62)
    ..lineTo(12, -62)
    ..lineTo(19, 0)
    ..quadraticBezierTo(14, 2, 8, 2.4)
    ..close();
  static final _kuleCati = Path()
    ..moveTo(-15, -60)
    ..quadraticBezierTo(-12, -80, 0, -82)
    ..quadraticBezierTo(12, -80, 15, -60)
    ..close();

  void _ciftlik(Canvas c, _Olcu o) {
    final kx = -s._kamera.value * o.boy.width * .16, b = o.hayvanB, z1 = s._koyunZip.x, z2 = s._inekZip.x;
    _esnet(c, o.koyun.translate(kx, -max(0, z1) * b * 1.1), z1 * .5, () => koyunCiz(c, Offset.zero, b, faz: s.bos * 2.2, goz: gozKirp(s.bos, 1), otlar: s.t - s._koyunSen > 2.5 && (s.bos % 9) > 5.4));
    _esnet(c, o.inek.translate(kx, -max(0, z2) * b * .9), z2 * .5, () => inekCiz(c, Offset.zero, b * 1.06, faz: s.bos * 2, goz: gozKirp(s.bos, 2), otlar: s.t - s._inekSen > 2.5 && ((s.bos + 4) % 11) > 7));
  }

  /// Hacmi koruyarak ezer ya da uzatır; [e] > 0 uzama
  void _esnet(Canvas c, Offset taban, double e, VoidCallback ciz) {
    final k = e.clamp(-.35, .4);
    c
      ..save()
      ..translate(taban.dx, taban.dy)
      ..scale(1 - k * .6, 1 + k);
    ciz();
    c.restore();
  }

  void _kopek(Canvas c, _Olcu o) {
    final w = o.boy.width, b = o.kopekB;
    var x = o.kopekX, kosu = 0.0;
    if (!s._geldi) {
      // Trenin yanında koşar, yerine gelince oturur
      x -= w * .55 * pow(1 - oran(s.t, .1, 1.5), 2);
      kosu = s.t < 1.42 ? 1 : 0;
    } else if (s._kalkis != null && s.t > s._kalkis! + .1) {
      x += pow(oran(s.t, s._kalkis! + .1, 1.15), 1.7) * w * 1.1;
      kosu = 1;
    }
    final z = s._kopekZip.x, sen = s.t - s._kopekSen < 1.4 || s._kilit;
    c.drawOval(Rect.fromCenter(center: Offset(x, o.kopekY), width: b * .8, height: b * .12), boya(const Color(0x33A8612F)));
    _esnet(c, Offset(x, o.kopekY - max(0, z) * b * .9), z * .5, () => kopekCiz(c, Offset.zero, b, faz: kosu > 0 ? s.t * 17 : s.bos * 2.4, kosu: kosu, goz: gozKirp(s.bos, 3), kuyruk: (sen ? s.t : s.bos) * (sen ? 22 : 7), dil: sen || (s.bos % 6) < 4 || kosu > 0));
  }

  void _sinyal(Canvas c, _Olcu o) {
    final k = o.kopekB / 52, calisiyor = !s._geldi || s.t - s._sinyalAn < 1.5, sol = (s.t * 3.4).floor().isEven;
    c
      ..save()
      ..translate(o.sinyal.dx, o.sinyal.dy)
      ..scale(k)
      ..rotate(calisiyor && !s.az ? sin(s.t * 20) * .02 : 0);
    c
      ..drawOval(const Rect.fromLTRB(-13, -3, 13, 4), boya(const Color(0xFFB97A0C)))
      ..drawRRect(RRect.fromRectAndRadius(const Rect.fromLTRB(-2.5, -50, 2.5, 1), const Radius.circular(2)), boya(Colors.white))
      ..drawRect(const Rect.fromLTRB(-2.5, -14, 2.5, -8), boya(Renk.nar))
      ..drawRRect(RRect.fromRectAndRadius(const Rect.fromLTRB(-16, -38, 16, -23), const Radius.circular(7.5)), boya(Renk.murekkep));
    for (final y in const [-1.0, 1.0]) {
      final yanik = calisiyor && (y < 0) == sol;
      if (yanik) c.drawCircle(Offset(y * 8, -30.5), 9, boya(const Color(0x66FF8A75)));
      c.drawCircle(Offset(y * 8, -30.5), 5, boya(yanik ? const Color(0xFFFF6B55) : (calisiyor ? const Color(0xFF5B2B3C) : const Color(0xFF4FCB76))));
    }
    c
      ..save()
      ..translate(0, -47)
      ..rotate(pi / 4);
    for (var i = 0; i < 2; i++) {
      c
        ..drawRRect(RRect.fromRectAndRadius(const Rect.fromLTRB(-13, -3, 13, 3), const Radius.circular(2)), boya(Colors.white))
        ..drawRect(const Rect.fromLTRB(-7, -3, -2, 3), boya(Renk.nar))
        ..drawRect(const Rect.fromLTRB(3, -3, 8, 3), boya(Renk.nar))
        ..rotate(pi / 2);
    }
    c
      ..restore()
      ..restore();
  }

  // ---- Tren ----

  void _tren(Canvas c, _Olcu o) {
    final bos = s._bosluk, dizi = s.widget.soru.dizi, u = o.u, hareketli = s._yolda && !s.az;
    final kay = [for (var i = 0; i < 6; i++) s.trenKayma(i)];
    final lx = o.lokoX + kay[5];
    if (o.sol + kay[0] > o.boy.width + 20) return;
    // Bağlantılar
    for (var i = 0; i < 5; i++) {
      final x1 = o.vagonX(i) + kay[i] + 20 * u, x2 = (i == 4 ? lx + 6 * u : o.vagonX(i + 1) + kay[i + 1] - 20 * u);
      c.drawLine(Offset(x1, o.yol(x1) - 30 * u), Offset(x2, o.yol(x2) - 30 * u), cizgi(Renk.murekkep, 6 * u));
    }
    for (var i = 0; i < 5 && i < dizi.length; i++) {
      final x = o.vagonX(i) + kay[i];
      if (x < -60 * u || x > o.boy.width + 60 * u) continue;
      final sars = hareketli ? sin(s.t * 24 + i * 1.9) * 1.3 * u : 0.0;
      c
        ..save()
        ..translate(x, o.yol(x))
        ..rotate(o.yolAci(x));
      if (i == bos && !s._kilit) {
        _hayalet(c, u);
      } else {
        final p = i == bos && s._dogruAn != null ? oran(s.t, s._dogruAn!, .45) : 1.0;
        final renk = _vagonRenk[i % 5];
        _vagon(c,
            en: 63 * u,
            boy: 66 * u,
            tk: u,
            renk: p >= 1 ? renk : _harman(_beyazVagon, renk, Curves.easeOut.transform(p)),
            yaziRenk: p < .4 ? Renk.murekkep : Colors.white,
            sayi: dizi[i],
            donus: kay[i] / (11 * u),
            e: s._zip[i].x * .16,
            sars: sars,
            yolcu: s._yolcular[i],
            cikis: s._bas[i].x,
            nabiz: s._nabiz[i].x,
            sira: i);
      }
      c.restore();
    }
    if (lx < o.boy.width + 20) {
      final m = lx + 40 * u;
      c
        ..save()
        ..translate(lx, o.yol(m))
        ..rotate(o.yolAci(m));
      _lokomotif(c, u, kay[5] / (15 * u), hareketli ? sin(s.t * 26) * 1.2 * u : sin(s.bos * 7) * .35 * u);
      c.restore();
    }
  }

  (Color, Color, Color) _harman((Color, Color, Color) a, (Color, Color, Color) b, double t) {
    // Adımlı karışım: boya önbelleği büyümesin
    final k = (t * 12).round() / 12;
    return (Color.lerp(a.$1, b.$1, k)!, Color.lerp(a.$2, b.$2, k)!, Color.lerp(a.$3, b.$3, k)!);
  }

  void _hayalet(Canvas c, double u) {
    final n = s.az ? 0.0 : sin(s.bos * 3.2), y = s._yakin.x.clamp(0.0, 1.3), k = 1 + .025 * n + .09 * y;
    c
      ..save()
      ..translate(0, -44 * u)
      ..scale(u * k)
      ..translate(0, 44);
    c
      ..drawRRect(RRect.fromRectAndRadius(const Rect.fromLTRB(-31, -86, 31, -22), const Radius.circular(12)), boya(y > .5 ? const Color(0xE6FFF6D8) : const Color(0x99FFFFFF)))
      ..drawPath(_hayaletKutu, cizgi(Renk.murekkep, 3.6))
      ..drawPath(_hayaletTeker, cizgi(Renk.murekkep, 3));
    s.kalem.ciz(c, '?', const Offset(0, -54), 42, Renk.murekkep, olcek: 1 + .07 * n);
    c.restore();
  }

  void _teker(Canvas c, Offset m, double r, double a) {
    c
      ..save()
      ..translate(m.dx, m.dy)
      ..rotate(a)
      ..scale(r);
    c.drawCircle(Offset.zero, 1, boya(Renk.murekkep));
    for (var i = 0; i < 4; i++) {
      c
        ..drawLine(const Offset(0, .5), const Offset(0, .74), cizgi(const Color(0xFF6272B0), .17))
        ..rotate(pi / 2);
    }
    c
      ..drawCircle(Offset.zero, .42, boya(Renk.gunes))
      ..restore();
  }

  /// Sıfır noktası: rayın üstünde, vagonun ortası
  void _vagon(Canvas c,
      {required double en,
      required double boy,
      required double tk,
      required (Color, Color, Color) renk,
      required Color yaziRenk,
      required int sayi,
      double donus = 0,
      double e = 0,
      double sars = 0,
      Hayvan? yolcu,
      double cikis = 0,
      double nabiz = 0,
      int sira = 0}) {
    final k = e.clamp(-.26, .3), ust = -22 * tk - boy, r = Radius.circular(min(en, boy) * .18);
    c
      ..save()
      ..translate(0, sars)
      ..translate(0, -14 * tk)
      ..scale(1 - k * .55, 1 + k)
      ..translate(0, 14 * tk);
    // Yolcu vagonun içinden yükselir
    if (yolcu != null && cikis > .02) {
      final br = min(en * .27, boy * .31), tam = br * (yolcu == Hayvan.tavsan ? 1.0 : .92);
      final acik = cikis > .8, el = acik ? .35 + (s.az ? 0 : sin(s.t * 11 + sira) * .42) : null;
      hayvanBasi(c, yolcu, Offset(acik && !s.az ? sin(s.t * 5.5 + sira * 1.3) * en * .03 : 0, ust + br * 1.25 - cikis * (br * 1.25 + tam * .72)), br, goz: gozKirp(s.t, sira + 2), sallanma: s.az ? 0 : sin(s.t * 7 + sira) * .12, el: el, mutlu: acik, egim: acik && !s.az ? sin(s.t * 5.5 + sira * 1.3) * .1 : 0);
    }
    final govde = Rect.fromLTRB(-en / 2, ust, en / 2, -22 * tk);
    // Yürüyen aksam
    c
      ..drawRRect(RRect.fromRectAndRadius(Rect.fromLTRB(-en * .4, -24 * tk, en * .4, -13 * tk), Radius.circular(3 * tk)), boya(Renk.murekkep))
      ..drawRRect(RRect.fromRectAndRadius(govde, r), boya(renk.$1))
      ..drawRRect(RRect.fromRectAndCorners(Rect.fromLTRB(govde.left, govde.bottom - boy * .22, govde.right, govde.bottom), bottomLeft: r, bottomRight: r), boya(renk.$2))
      ..drawRRect(RRect.fromRectAndRadius(Rect.fromLTRB(govde.left - en * .02, ust - boy * .03, govde.right + en * .02, ust + boy * .1), Radius.circular(boy * .065)), boya(renk.$3));
    final metin = '$sayi';
    s.kalem.ciz(c, metin, Offset(0, ust + boy * .46), min(boy * .66, en * .62), yaziRenk, enCok: en * .9, olcek: 1 + nabiz * .5);
    c.restore();
    final tr = 11 * tk, tx = en * .27;
    _teker(c, Offset(-tx, -tr), tr, donus);
    _teker(c, Offset(tx, -tr), tr, donus + .5);
    // Işıklar doğru yanıtta sırayla yanar
    if (sira < 6 && s._kilit && s._dogruAn != null && s.t > s._dogruAn! + .15) {
      for (var j = 0; j < 4; j++) {
        final acik = s.az || ((s.t * 7).floor() + j + sira) % 3 != 0;
        c.drawCircle(Offset(en * (-.36 + .24 * j), ust + boy * .035 + sars), en * .043, boya(acik ? (j.isEven ? const Color(0xFFFFE680) : Colors.white) : renk.$2));
      }
    }
  }

  /// Sıfır noktası: rayın üstünde, lokomotifin sol ucu
  void _lokomotif(Canvas c, double u, double donus, double sars) {
    final e = (s._zip[_loko].x * .1).clamp(-.2, .24);
    c
      ..save()
      ..scale(u)
      ..save()
      ..translate(40, sars / u - 14)
      ..scale(1 - e * .6, 1 + e)
      ..translate(-40, 14);
    c
      ..drawPath(_mahmuz, boya(Renk.murekkep))
      ..drawRRect(RRect.fromRectAndRadius(const Rect.fromLTRB(4, -28, 76, -14), const Radius.circular(4)), boya(Renk.murekkep));
    // Baca: duman çıkarken şişer
    c
      ..save()
      ..translate(56, -74)
      ..scale(1 - e * .8, 1 + e * 1.4)
      ..drawPath(_bacaYol, boya(Renk.murekkep))
      ..drawRRect(RRect.fromRectAndRadius(const Rect.fromLTRB(-13.5, -42, 13.5, -35), const Radius.circular(3.5)), boya(const Color(0xFF32437E)))
      ..restore();
    c
      ..drawRRect(RRect.fromRectAndRadius(const Rect.fromLTRB(34, -82, 78, -22), const Radius.circular(14)), boya(Renk.nar))
      ..drawPath(_kazanGolge, boya(Renk.narKoyu))
      ..drawRect(const Rect.fromLTRB(50, -82, 55, -22), boya(Renk.gunes))
      ..drawRRect(RRect.fromRectAndRadius(const Rect.fromLTRB(0, -120, 44, -22), const Radius.circular(8)), boya(Renk.nar))
      ..drawRRect(RRect.fromRectAndCorners(const Rect.fromLTRB(0, -44, 44, -22), bottomLeft: const Radius.circular(8), bottomRight: const Radius.circular(8)), boya(Renk.narKoyu))
      ..drawRRect(RRect.fromRectAndRadius(const Rect.fromLTRB(6, -110, 38, -72), const Radius.circular(8)), boya(const Color(0xFFBFF0FF)));
    // Sürücü: çocuğun karakteri camda
    c
      ..save()
      ..clipRRect(RRect.fromRectAndRadius(const Rect.fromLTRB(6, -122, 38, -72), const Radius.circular(8)));
    final mutlu = s._kilit || s._bas[_loko].v.abs() > .3;
    hayvanBasi(c, s._yolcular[_loko], Offset(22 + (s.az ? 0 : sin(s.bos * 1.3) * 1.5), -84 - s._bas[_loko].x * 4 + (s.az ? 0 : sin(s.bos * 2.6) * .8)), 13.5, goz: gozKirp(s.bos, .5), mutlu: mutlu, sapka: true, sallanma: s.az ? 0 : sin(s.bos * 3) * .1);
    c
      ..restore()
      ..drawRRect(RRect.fromRectAndRadius(const Rect.fromLTRB(-7, -131, 51, -117), const Radius.circular(7)), boya(Renk.murekkep));
    // Far
    final yanik = s._kilit || !s._geldi;
    if (yanik) c.drawCircle(const Offset(77, -60), 13 + (s.az ? 0 : sin(s.t * 9) * 2), boya(const Color(0x66FFF0A8)));
    c
      ..drawCircle(const Offset(76, -60), 7, boya(Renk.murekkep))
      ..drawCircle(const Offset(77, -60), 4.6, boya(yanik ? const Color(0xFFFFF3B0) : Renk.gunes))
      ..restore();
    _teker(c, const Offset(18, -15), 15, donus);
    _teker(c, const Offset(46, -11), 11, donus * 15 / 11);
    _teker(c, const Offset(67, -11), 11, donus * 15 / 11 + .4);
    // Biyel kolu tekerlerle birlikte döner
    final a = donus * 15 / 11, kol = Offset(cos(a), sin(a)) * 5.5;
    c
      ..drawLine(const Offset(46, -11) + kol, const Offset(67, -11) + kol, cizgi(const Color(0xFFD9E6F2), 4))
      ..restore();
  }

  static final _mahmuz = Path()
    ..moveTo(70, -24)
    ..lineTo(80, -24)
    ..lineTo(85, -4)
    ..lineTo(70, -4)
    ..close();
  static final _bacaYol = Path()
    ..moveTo(-7, 0)
    ..lineTo(-12, -38)
    ..lineTo(12, -38)
    ..lineTo(7, 0)
    ..close();
  static final _kazanGolge = Path()
    ..moveTo(40, -44)
    ..lineTo(78, -44)
    ..lineTo(78, -36)
    ..quadraticBezierTo(78, -22, 64, -22)
    ..lineTo(40, -22)
    ..close();

  // ---- Adaylar ----

  void _aday(Canvas c, _Olcu o, _Aday a) {
    final b = a.boyut.clamp(0.0, 1.0), i = s._adaylar.indexOf(a);
    final en = ara(o.en, 63 * o.u, b), tk = ara(o.teker, o.u, b), boy = ara(o.govde, 66 * o.u, b);
    final evde = a.mod == _Mod.evde;
    // Doğru yanıttan sonra kalanlar yavaşça geri yuvarlanır
    final git = s._kilit && !s.az ? pow(oran(s.t, s._dogruAn! + .5 + .1 * i, 1.1), 2) * o.boy.width * .9 : 0.0;
    if (evde) {
      c.drawOval(Rect.fromCenter(center: a.yer.translate(git, 5 * tk), width: en * .92, height: 9 * tk), boya(const Color(0x40703C00)));
    }
    final y = a.yer.translate(git.toDouble(), evde && !s.az ? 0 : 0);
    c
      ..save()
      ..translate(y.dx, y.dy)
      ..translate(0, -boy * .5)
      ..rotate(a.egim)
      ..translate(0, boy * .5);
    if (a.mod == _Mod.gidiyor && a.vinc) {
      // Vinç kancası
      final ust = -22 * tk - boy;
      c
        ..drawLine(Offset(0, ust - 12 * tk), Offset(0, -o.boy.height * 1.2), cizgi(Renk.murekkep, 3))
        ..drawLine(Offset(0, ust - 14 * tk), Offset(-en * .36, ust), cizgi(Renk.murekkep, 3))
        ..drawLine(Offset(0, ust - 14 * tk), Offset(en * .36, ust), cizgi(Renk.murekkep, 3))
        ..drawCircle(Offset(0, ust - 15 * tk), 6 * tk, boya(Renk.nar));
    }
    final nefes = evde && !s.az ? sin(s.bos * 2.4 + i * 1.5) * .012 : 0.0;
    _vagon(c, en: en, boy: boy, tk: tk, renk: _beyazVagon, yaziRenk: Renk.murekkep, sayi: a.deger, donus: (a.gelis.x + git) / (11 * tk), e: a.zip.x * .15 + nefes, yolcu: a.yolcu, cikis: a.bas.x, sira: i + 6);
    c.restore();
  }

  // ---- Yardım: vagondan vagona zıplayan tavşan ----

  void _ipucuCiz(Canvas c, _Olcu o) {
    final bas = s._ipucuAn;
    if (bas == null || s.t < bas || s._kilit || !s._geldi) return;
    final n = s.widget.soru.dizi.length - 1, fark = s.widget.soru.b, metin = fark < 0 ? '−${-fark}' : '+$fark', u = o.u;
    const sure = _TrenSahnesiState._hopSuresi;
    final tur = n * sure + 1.5, d = s.az ? tur : (s.t - bas) % tur;
    Offset tepe(int i) => Offset(o.vagonX(i) + s.trenKayma(i), o.ray - 93 * u);
    final h = 20 * u;
    for (var i = 0; i < n; i++) {
      final k = s.az ? 1.0 : oran(d, i * sure, sure);
      if (k <= 0) break;
      final p1 = tepe(i), p2 = tepe(i + 1), yol = Path()..moveTo(p1.dx, p1.dy);
      for (var j = 1; j <= 14; j++) {
        final q = j / 14 * k;
        yol.lineTo(ara(p1.dx, p2.dx, q), ara(p1.dy, p2.dy, q) - 4 * h * q * (1 - q));
      }
      c
        ..drawPath(yol, cizgi(Colors.white, 7 * u + 1))
        ..drawPath(yol, cizgi(Renk.murekkep, 3.4 * u + .6));
      if (k >= 1) {
        // Ok ucu
        c.drawPath(
            Path()
              ..moveTo(p2.dx + 1 * u, p2.dy + 2 * u)
              ..lineTo(p2.dx - 9 * u, p2.dy - 4 * u)
              ..lineTo(p2.dx + 1 * u, p2.dy - 12 * u)
              ..close(),
            boya(Renk.murekkep));
      }
      final e = s.az ? 1.0 : Curves.easeOutBack.transform(oran(d, i * sure + sure * .35, .35));
      if (e > 0) {
        final boy = max(17.0, 21 * u), g = s.kalem.genislik(metin, boy), m = Offset((p1.dx + p2.dx) / 2, p1.dy - h - boy * .5 - 7 * u);
        final gen = min(g + 12, 66 * u);
        c.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: m, width: gen * e, height: (boy + 5) * e), Radius.circular(boy * .5)), boya(Renk.gunes));
        s.kalem.ciz(c, metin, m, boy, Renk.murekkep, enCok: gen - 8, olcek: max(.01, e));
      }
    }
    if (!s.az) {
      final i = min(n - 1, d ~/ sure), q = oran(d, i * sure, sure), p1 = tepe(i), p2 = tepe(i + 1);
      final bit = d > n * sure, y = bit ? 0.0 : 4 * (h + 24 * u) * q * (1 - q);
      hayvanBasi(c, Hayvan.tavsan, Offset(bit ? p2.dx : ara(p1.dx, p2.dx, q), ara(p1.dy, p2.dy, q) - y - 11 * u), 11 * u, sallanma: bit ? sin(s.t * 6) * .1 : (q - .5) * .9, mutlu: true, goz: gozKirp(s.t, 1));
    }
  }
}
