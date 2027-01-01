// Ödül ekranının çizimleri: güneş ışınları, kazanılan yıldızlar ve hediye kutusu.

import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../cekirdek/tema.dart';
import '../karakterler/cikartma_cizim.dart';
import '../karakterler/efektler.dart';

final _birimYildiz = yildizYolu(Offset.zero, 1);
final _dolu = Paint();
final _ince = Paint()..style = PaintingStyle.stroke;

/// Onaylanan tasarımdaki yuvarlak köşeli, parlak yıldız
void parlakYildiz(Canvas c, Offset m, double r, {double aci = 0, double sx = 1, double sy = 1, Color renk = Renk.gunes, bool isik = true}) {
  if (r <= 0) return;
  c
    ..save()
    ..translate(m.dx, m.dy)
    ..rotate(aci)
    ..scale(r * sx, r * sy)
    ..drawPath(
        _birimYildiz,
        _ince
          ..color = renk
          ..strokeWidth = .22
          ..strokeJoin = StrokeJoin.round)
    ..drawPath(_birimYildiz, _dolu..color = renk);
  if (isik) {
    c
      ..translate(-.24, -.22)
      ..rotate(-.66)
      ..drawOval(const Rect.fromLTRB(-.2, -.11, .2, .11), _dolu..color = const Color(0xBFFFFFFF));
  }
  c.restore();
}

/// Dönen ışınlar. [bos] bir tur attığında desen kendine denk gelir.
class IsinCizer extends CustomPainter {
  IsinCizer(this.bos, this.merkez) : super(repaint: bos);
  final Animation<double> bos;
  final Offset merkez;

  static final _yol = () {
    final p = Path();
    for (var i = 0; i < 16; i++) {
      final a = i * pi / 8;
      p
        ..moveTo(0, 0)
        ..lineTo(cos(a), sin(a))
        ..lineTo(cos(a + .19), sin(a + .19))
        ..close();
    }
    return p;
  }();

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..clipRect(Offset.zero & size)
      ..drawColor(Renk.gece, BlendMode.src)
      ..translate(merkez.dx, merkez.dy)
      ..rotate(bos.value * pi / 4)
      ..scale(size.longestSide * 1.2)
      ..drawPath(_yol, _dolu..color = const Color(0xFF6C5BD6));
  }

  @override
  bool shouldRepaint(IsinCizer o) => o.merkez != merkez;
}

/// Yıldızların akıştaki yeri (0..1): i. yıldız [yildizBasi] anında kalkar, [yildizVaris] anında konar.
double yildizBasi(int i) => .14 + i * .17;
double yildizVaris(int i) => yildizBasi(i) + .17;

/// Üç yıldız: aşağıdan dönerek uçar, yerine çarpar, halka ve kıvılcım saçar. Sonra küçük yıldızlar sayaca gider.
class YildizlarCizer extends CustomPainter {
  YildizlarCizer({required this.akis, required this.bos, required this.dokunus, required this.sayi, required this.yerler, required this.yaricap, required this.cikis, required this.sayac, required this.az})
      : super(repaint: Listenable.merge([akis, bos, ...dokunus]));
  final Animation<double> akis, bos;
  final List<Animation<double>> dokunus;
  final int sayi;
  final List<Offset> yerler;
  final List<double> yaricap;
  final Offset cikis, sayac;

  /// Hareketi azalt: uçuş yok, yıldızlar yerinde belirir
  final bool az;

  /// Sayaca giden küçük yıldız sayısı
  int get kucuk => sayi * 5;

  /// i. küçük yıldızın sayaca vardığı an
  static double kucukVaris(int i) => .80 + i * .0125;

  @override
  void paint(Canvas canvas, Size size) {
    final t = akis.value, u = bos.value;
    for (var i = 0; i < 3; i++) {
      final m = yerler[i], r = yaricap[i], d = dokunus[i].value, sal = yay(d, 0, 1, 3);
      if (i >= sayi) {
        // Boş yer: yumuşak, davetkâr bir yuva
        final b = yum(t, .05 + i * .04, .14 + i * .04);
        parlakYildiz(canvas, m + Offset(6 * sal, 0), r * b * .96, aci: .12 * sal, renk: const Color(0xFF4A39B4), isik: false);
        parlakYildiz(canvas, m + Offset(6 * sal, 0), r * b * .74, aci: .12 * sal, renk: const Color(0xFF8577E2), isik: false);
        continue;
      }
      final v = ((t - yildizBasi(i)) / .17).clamp(0.0, 1.0);
      if (v <= 0) {
        final b = yum(t, .05 + i * .04, .14 + i * .04);
        parlakYildiz(canvas, m, r * b * .96, renk: const Color(0xFF4A39B4), isik: false);
        continue;
      }
      if (v < 1) {
        if (az) {
          parlakYildiz(canvas, m, r * Curves.easeOut.transform(v));
          continue;
        }
        parlakYildiz(canvas, m, r * .96, renk: const Color(0xFF4A39B4), isik: false);
        // Kuyruk: gecikmeli küçük yıldızlar
        for (var k = 4; k >= 1; k--) {
          final g = v - k * .07;
          if (g > 0) parlakYildiz(canvas, _yol(g, m), r * (.34 - k * .06), aci: g * 7 + k, renk: k.isEven ? const Color(0xFFFFE9A8) : Renk.turuncu, isik: false);
        }
        parlakYildiz(canvas, _yol(v, m), r * (.3 + 1.05 * v), aci: 4 * pi * (1 - Curves.easeOut.transform(v)) * (i == 2 ? -1 : 1));
        continue;
      }
      // Çarpma: ezilir, yaylanır, halka açılır
      final s = ((t - yildizVaris(i)) / .2).clamp(0.0, 1.0);
      if (s < 1 && !az) {
        final h = Curves.easeOutCubic.transform(s);
        for (final (kat, renk) in const [(1.0, Colors.white), (.78, Color(0xFFFFE9A8))]) {
          canvas.drawCircle(
              m,
              r * (1 + 1.15 * h) * kat,
              _ince
                ..color = renk.withValues(alpha: 1 - s)
                ..strokeWidth = r * .22 * (1 - h) + .5
                ..strokeJoin = StrokeJoin.round);
        }
        for (var k = 0; k < 10; k++) {
          final a = k * pi / 5 + .3, y = r * (1.15 + 1.25 * h);
          canvas.drawCircle(m + Offset(cos(a), sin(a)) * y, r * .13 * (1 - s), _dolu..color = const [Renk.gunes, Color(0xFFFF9C8B), Renk.denizAcik][k % 3]);
        }
      }
      // Koyu yuva altta kalır: sarı konfeti yıldıza yapışık görünmesin
      parlakYildiz(canvas, m, r * 1.1, renk: const Color(0xFF4A39B4), isik: false);
      final e = az ? 0.0 : 1.35 * (1 - s) * (1 - s) * cos(s * 15) * .34, n = sin(2 * pi * (u * 4 + i * .3));
      parlakYildiz(canvas, m + Offset(0, n * r * .03), r * (1 + .03 * n), aci: .05 * sin(2 * pi * (u * 4 + i * .2)) + (az ? 0 : 2 * pi * Curves.easeInOutBack.transform(d == 1 ? 0 : d)), sx: 1 + e + .2 * sal, sy: 1 - e * .6 - .2 * sal);
      // Arada bir parıltı
      final p = tumsek((u * 4 + i * .33) % 1, .1, .32);
      if (p > 0 && s >= 1) _parilti(canvas, m + Offset(r * .55, -r * .5), r * .3 * p);
    }
    if (az) return;
    for (var i = 0; i < kucuk; i++) {
      final v = (t - kucukVaris(i) + .13) / .13;
      if (v <= 0 || v >= 1) continue;
      final m = yerler[i % sayi], e = v * v * (3 - 2 * v), yan = Offset(((i * 37) % 60) - 30.0, 46 + (i * 23) % 40.0) * sin(pi * v);
      parlakYildiz(canvas, Offset.lerp(m, sayac, e)! + yan, 11 * (.5 + .5 * sin(pi * v)) + 2, aci: v * 8 + i, isik: false, renk: i.isEven ? const Color(0xFFFFF3CF) : const Color(0xFFFFE07A));
    }
  }

  Offset _yol(double v, Offset m) {
    final e = Curves.easeOutQuad.transform(v), k = Offset(m.dx + (m.dx - cikis.dx) * .9, m.dy - yaricap[1] * 1.2);
    return cikis * ((1 - e) * (1 - e)) + k * (2 * e * (1 - e)) + m * (e * e);
  }

  @override
  bool shouldRepaint(YildizlarCizer o) => o.yerler[0] != yerler[0] || o.sayac != sayac || o.sayi != sayi;
}

void _parilti(Canvas c, Offset m, double b) {
  final p = Path()..moveTo(m.dx, m.dy - b);
  for (final o in [Offset(b, 0), Offset(0, b), Offset(-b, 0), Offset(0, -b)]) {
    p.quadraticBezierTo(m.dx, m.dy, m.dx + o.dx, m.dy + o.dy);
  }
  c.drawPath(p, _dolu..color = Colors.white);
}

/// Hediye kutusu ve içinden çıkan çıkartma. [ac] 0: kapalı, 1: çıkartma yerinde.
class HediyeCizer extends CustomPainter {
  HediyeCizer({required this.id, required this.ac, required this.bos, required this.az}) : super(repaint: Listenable.merge([ac, bos]));
  final String id;
  final Animation<double> ac, bos;
  final bool az;

  @override
  void paint(Canvas canvas, Size size) {
    final b = size.shortestSide, t = ac.value, u = bos.value;
    canvas
      ..save()
      ..scale(b / 100);
    // Kapalıyken: döngüde altı kez telaşla sallanır
    final v = t > 0 ? 0.0 : (u * 6) % 1, salla = v > .5 && v < .9 ? sin((v - .5) * 2.5 * pi * 7) * sin((v - .5) * 2.5 * pi) : 0.0;
    final hop = tumsek(v, .5, .7) * 9 + tumsek(v, .7, .9) * 6;
    final gomul = az ? 0.0 : tumsek(t, 0, .14), kapak = yum(t, .1, .42), kucul = 1 - yum(t, .4, .58);
    // Kaide: çıkartma gelince arkasında belirir
    final kaide = yum(t, .5, .72);
    if (kaide > 0) canvas.drawCircle(const Offset(50, 50), 49 * kaide, _dolu..color = const Color(0xFFFFE9A8));
    if (kucul > 0) {
      canvas
        ..save()
        ..translate(50 + 2.5 * salla, 94 - hop)
        ..rotate(.07 * salla)
        ..scale((1 + .14 * gomul) * kucul, (1 - .2 * gomul + .03 * sin(2 * pi * u * 12)) * kucul)
        ..translate(-50, -94);
      if (kapak > 0) {
        // İçeriden taşan ışık
        final g = tumsek(t, .1, .55);
        for (var i = 0; i < 7; i++) {
          final a = -pi / 2 + (i - 3) * .36;
          canvas.drawPath(
              Path()
                ..moveTo(50, 50)
                ..lineTo(50 + cos(a - .09) * 78 * g, 50 + sin(a - .09) * 78 * g)
                ..lineTo(50 + cos(a + .09) * 78 * g, 50 + sin(a + .09) * 78 * g)
                ..close(),
              _dolu..color = Renk.gunes);
        }
      }
      _kutu(canvas);
      canvas
        ..save()
        ..translate(50 + 46 * kapak, 46 - (az ? 0 : 74) * sin(pi * min(1, kapak * .9)) - 5 * gomul)
        ..rotate(2.4 * kapak)
        ..scale(1 - kapak * .85)
        ..translate(-50, -46);
      if (kapak < 1) _kapak(canvas, sin(2 * pi * u * 12) * .05 + .25 * salla);
      canvas
        ..restore()
        ..restore();
    }
    if (t > .16) {
      final cik = Curves.easeOutBack.transform(((t - .16) / .26).clamp(0, 1)), yerles = yum(t, .62, .8);
      final buyuk = az ? .9 : (1.5 - .62 * yerles) * cik, y = az ? 0.0 : -34 * cik * (1 - yerles);
      final e = az ? 0.0 : tumsek(t, .76, .88) * .12 - tumsek(t, .88, 1) * .05;
      canvas
        ..save()
        ..translate(50, 50 + y)
        ..rotate(az ? 0 : .2 * yay(t, .2, .8, 2))
        ..scale(max(.001, buyuk * (1 + e)), max(.001, buyuk * (1 - e)))
        ..translate(-50, -50);
      cikartmaCiz(canvas, 100, id, soyma: az ? 1 : .76 + .24 * yum(t, .5, .74), parlama: ((t - .72) / .28).clamp(0, 1), u: t >= 1 ? u : 0);
      canvas.restore();
    }
    canvas.restore();
  }

  void _kutu(Canvas c) {
    c
      ..drawOval(const Rect.fromLTRB(12, 88, 88, 98), _dolu..color = const Color(0x1F1C2B5A))
      ..drawRRect(RRect.fromLTRBR(18, 44, 82, 94, const Radius.circular(7)), _dolu..color = Renk.nar)
      ..drawPath(yol('M62 44h20v43q0 7-7 7H58q8-22 4-50z'), _dolu..color = Renk.narKoyu)
      ..drawRect(const Rect.fromLTRB(43, 44, 57, 94), _dolu..color = Renk.gunes)
      ..drawRect(const Rect.fromLTRB(18, 48, 82, 53), _dolu..color = const Color(0x331C2B5A));
    for (final (x, y) in const [(28.0, 64.0), (33.0, 80.0), (70.0, 66.0), (74.0, 82.0)]) {
      c.drawCircle(Offset(x, y), 3.2, _dolu..color = const Color(0xFFFF8A78));
    }
  }

  void _kapak(Canvas c, double kurdele) {
    for (final y in const [-1.0, 1.0]) {
      c
        ..save()
        ..translate(50, 31)
        ..scale(y, 1)
        ..rotate(kurdele * y)
        ..drawPath(yol('M0 2C8-18 28-22 32-10 35 0 16 6 0 3z'), _dolu..color = y < 0 ? Renk.gunes : const Color(0xFFF2B000))
        ..drawPath(yol('M6-1C12-11 22-14 25-8 26-3 16 1 6 0z'), _dolu..color = Renk.gunesKoyu)
        ..restore();
    }
    c
      ..drawRRect(RRect.fromLTRBR(12, 32, 88, 49, const Radius.circular(6)), _dolu..color = const Color(0xFFFF6A55))
      ..drawPath(yol('M68 32h14q6 0 6 6v5q0 6-6 6H64q6-8 4-17z'), _dolu..color = Renk.narKoyu)
      ..drawRect(const Rect.fromLTRB(42, 32, 58, 49), _dolu..color = const Color(0xFFFFDD6E))
      ..drawRRect(RRect.fromLTRBR(42, 23, 58, 36, const Radius.circular(6)), _dolu..color = Renk.gunes);
  }

  @override
  bool shouldRepaint(HediyeCizer o) => o.id != id || o.az != az;
}

/// Açılan adayı gösteren küçük resim; bayrağı dalgalanır
class AdaciktaBayrak extends CustomPainter {
  AdaciktaBayrak(this.bos) : super(repaint: bos);
  final Animation<double> bos;

  @override
  void paint(Canvas canvas, Size size) {
    final e = 2.5 * sin(2 * pi * bos.value * 12);
    canvas
      ..scale(size.width / 60)
      ..drawOval(const Rect.fromLTRB(2, 34, 58, 56), _dolu..color = Renk.denizAcik)
      ..drawOval(const Rect.fromLTRB(7, 32, 53, 52), _dolu..color = const Color(0xFFE5AE5C))
      ..drawOval(const Rect.fromLTRB(7, 28, 53, 47), _dolu..color = const Color(0xFFFFE2A0))
      ..drawOval(const Rect.fromLTRB(12, 29, 48, 43), _dolu..color = Renk.yaprak)
      ..drawLine(
          const Offset(28, 37),
          const Offset(28, 8),
          _ince
            ..color = const Color(0xFF7A4420)
            ..strokeCap = StrokeCap.round
            ..strokeWidth = 3.4)
      ..drawPath(
          Path()
            ..moveTo(29, 7)
            ..quadraticBezierTo(38, 5 + e, 48, 13 + e)
            ..quadraticBezierTo(38, 17 - e, 29, 21)
            ..close(),
          _dolu..color = Renk.nar);
  }

  @override
  bool shouldRepaint(AdaciktaBayrak o) => false;
}
