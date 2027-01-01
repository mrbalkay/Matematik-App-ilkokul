// Pizza sahnesinin çizim parçaları. Ölçüler onaylanan pizza ekranından alındı.

import 'dart:math';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../cekirdek/tema.dart';
import 'pizza_dukkan_ortak.dart';

abstract final class PizzaRenk {
  static const duvar = Color(0xFFFF7D66);
  static const tugla = Color(0xFFFF9C8B);
  static const hamur = Color(0xFFD98B3A);
  static const hamurAcik = Color(0xFFEBA653);
  static const hamurKoyu = Color(0xFFAD6926);
  static const peynir = Color(0xFFFFD45E);
  static const peynirKoyu = Color(0xFFF6BC3C);
  static const ahsap = Color(0xFFA8612F);
  static const ahsapAcik = Color(0xFFF2AE5F);
  static const ahsapKoyu = Color(0xFF8A4C22);
}

Paint _b(Color r) => Paint()..color = r;
Paint _cizgi(Color r, double k, [StrokeCap u = StrokeCap.round]) => Paint()
  ..color = r
  ..style = PaintingStyle.stroke
  ..strokeWidth = k
  ..strokeCap = u
  ..strokeJoin = StrokeJoin.round;

final _golge = _b(Renk.murekkep.withValues(alpha: .2));

/// [b] eşit dilime bölünmüş pizzanın hazır çizimleri. Dilim ekseni yukarı bakar, ucu (0,0) noktasındadır.
class DilimSeti {
  DilimSeti(this.r, this.b, this.cesit) {
    final bosluk = max(3.0, r * .05);
    govde = _dilim(r - r * .02, bosluk / 2 + r * .02);
    _peynir = _dilim(r * .87, bosluk / 2 + r * .02);
    yuva = kesikli(_dilim(r * .97, bosluk / 2 + r * .01), r * .07, r * .065);
    resimler = [for (var i = 0; i < b; i++) _kaydet(i)];
  }

  final double r;
  final int b, cesit;
  late final Path govde, _peynir, yuva;
  late final List<ui.Picture> resimler;

  double get yari => pi / b;

  /// Dilimin görsel ağırlık merkezinin uca uzaklığı
  double get agirlik => b == 2 ? r * .46 : r * .62;

  late final _hamur = Paint()..color = PizzaRenk.hamur;
  late final _hamurCizgi = _cizgi(PizzaRenk.hamur, r * .04);
  late final _kalinlik = Paint()..color = PizzaRenk.hamurKoyu;
  late final _kalinlikCizgi = _cizgi(PizzaRenk.hamurKoyu, r * .04);

  Path _dilim(double yc, double pay) {
    // Kenarlar merkez çizgilerine [pay] kadar içeriden paralel gider: dilimler arasında eşit boşluk kalır
    final uc = pay / sin(yari), kenar = yari - asin(min(1, pay / yc));
    final sol = kutup(-kenar, yc), sag = kutup(kenar, yc);
    return Path()
      ..moveTo(0, -uc)
      ..lineTo(sol.dx, sol.dy)
      ..arcToPoint(sag, radius: Radius.circular(yc), largeArc: kenar > pi / 2)
      ..close();
  }

  void kalinlikCiz(Canvas c) => c
    ..drawPath(govde, _kalinlik)
    ..drawPath(govde, _kalinlikCizgi);

  ui.Picture _kaydet(int i) {
    final kayit = ui.PictureRecorder(), c = Canvas(kayit), rs = Random(i * 31 + cesit * 7 + b);
    c
      ..drawPath(govde, _hamur)
      ..drawPath(govde, _hamurCizgi);
    // Kabarmış kenar: açık şerit ve fırın lekeleri
    final kenar = yari - .1 - .25 / b;
    c.drawArc(Rect.fromCircle(center: Offset.zero, radius: r * .945), -pi / 2 - kenar, 2 * kenar, false, _cizgi(PizzaRenk.hamurAcik, r * .035));
    final leke = max(1, (yari * 2 / .7).round());
    for (var k = 0; k < leke; k++) {
      final a = -kenar + 2 * kenar * (k + .3 + rs.nextDouble() * .4) / leke;
      c.drawArc(Rect.fromCircle(center: Offset.zero, radius: r * .915), -pi / 2 + a - .05, .1, false, _cizgi(PizzaRenk.hamurKoyu, r * .03));
    }
    c
      ..drawPath(_peynir, _b(PizzaRenk.peynirKoyu))
      ..save()
      ..translate(0, r * .0)
      ..scale(.975, .965)
      ..drawPath(_peynir, _b(PizzaRenk.peynir))
      ..restore();
    _malzemeler(c, rs);
    return kayit.endRecording();
  }

  void _malzemeler(Canvas c, Random rs) {
    final misir = cesit == 2;
    for (final (yari2, boy, aralik) in [(.66, .125, misir ? .5 : .78), (.36, .09, misir ? .8 : 1.3)]) {
      final sigan = (yari2 * sin(min(yari, pi / 2)) - .05) * .86;
      if (sigan < .045) {
        c
          ..save()
          ..translate(0, -r * .42);
        _yaprak(c, r * .045);
        c.restore();
        continue;
      }
      final adet = max(1, (2 * yari / aralik).round()), t = min(boy, sigan) * r;
      for (var k = 0; k < adet; k++) {
        final a = -yari + 2 * yari * (k + .5) / adet, d = (yari2 + (k.isOdd ? -.05 : .035)) * r;
        c
          ..save()
          ..translate(kutup(a, d).dx, kutup(a, d).dy)
          ..rotate(rs.nextDouble() * 1.2 - .6);
        _malzeme(c, t);
        c.restore();
      }
      // Aralara küçük yeşillikler
      if (adet > 1 || yari2 < .5) {
        final n = max(1, adet - 1);
        for (var k = 0; k < n; k++) {
          final a = adet == 1 ? yari * .25 : -yari + 2 * yari * (k + 1) / adet, d = (yari2 == .66 ? .56 : .5) * r;
          if (d * sin(yari - a.abs()) < r * .09) continue;
          c
            ..save()
            ..translate(kutup(a, d).dx, kutup(a, d).dy)
            ..rotate(a + .5);
          _yaprak(c, r * .055);
          c.restore();
        }
      }
    }
  }

  void _yaprak(Canvas c, double t) => c.drawPath(
        Path()
          ..moveTo(-t, 0)
          ..quadraticBezierTo(0, -t * .95, t, 0)
          ..quadraticBezierTo(0, t * .95, -t, 0),
        _b(Renk.yaprak),
      );

  void _malzeme(Canvas c, double t) {
    switch (cesit) {
      case 0: // domates
        c
          ..drawCircle(Offset.zero, t, _b(Renk.narKoyu))
          ..drawCircle(Offset(-t * .05, -t * .07), t * .92, _b(Renk.nar))
          ..drawCircle(Offset.zero, t * .66, _b(const Color(0xFFFF7A63)));
        for (var k = 0; k < 3; k++) {
          final p = kutup(k * 2 * pi / 3, t * .34);
          c.drawOval(Rect.fromCenter(center: p, width: t * .24, height: t * .3), _b(const Color(0xFFFFD45E)));
        }
      case 1: // mantar kesiti
        c
          ..drawRRect(RRect.fromRectXY(Rect.fromLTRB(-t * .32, -t * .1, t * .32, t * .95), t * .22, t * .22), _b(const Color(0xFFE6CFAE)))
          ..drawRRect(RRect.fromRectXY(Rect.fromLTRB(-t * .32, -t * .1, t * .14, t * .95), t * .22, t * .22), _b(const Color(0xFFFFF3DF)));
        final sapka = Path()
          ..moveTo(-t * 1.05, t * .12)
          ..cubicTo(-t * 1.1, -t * 1.25, t * 1.1, -t * 1.25, t * 1.05, t * .12)
          ..quadraticBezierTo(0, t * .4, -t * 1.05, t * .12);
        c
          ..drawPath(sapka, _b(const Color(0xFFA9683C)))
          ..save()
          ..translate(0, t * .02)
          ..scale(.74, .68)
          ..drawPath(sapka, _b(const Color(0xFFFFF3DF)))
          ..restore();
      case 2: // mısır taneleri
        for (final (x, y, a) in [(-.5, .1, -.4), (.42, -.28, .5), (.3, .55, .1)]) {
          c
            ..save()
            ..translate(x * t, y * t)
            ..rotate(a)
            ..drawRRect(RRect.fromRectXY(Rect.fromCenter(center: Offset.zero, width: t * .78, height: t * .9), t * .3, t * .36), _b(const Color(0xFFE98A12)))
            ..drawRRect(RRect.fromRectXY(Rect.fromCenter(center: Offset(-t * .04, -t * .07), width: t * .64, height: t * .7), t * .28, t * .3), _b(const Color(0xFFFFB020)))
            ..drawOval(Rect.fromCenter(center: Offset(-t * .12, -t * .2), width: t * .24, height: t * .16), _b(const Color(0xFFFFE9A0)))
            ..restore();
        }
      default: // zeytin halkası
        c
          ..drawCircle(Offset.zero, t * .66, _cizgi(const Color(0xFF2B2250), t * .6))
          ..drawArc(Rect.fromCircle(center: Offset.zero, radius: t * .7), pi * .95, pi * .55, false, _cizgi(const Color(0xFF6A5AB8), t * .17));
    }
  }

  void dispose() {
    for (final p in resimler) {
      p.dispose();
    }
  }
}

/// Duvar, tezgâh ve (taşıma görevinde) ahşap pizza küreği: hiç değişmez
class PizzaZemin extends CustomPainter {
  PizzaZemin({required this.tezgahY, this.kurek, this.kurekR = 0, required this.on});
  final double tezgahY;
  final Offset? kurek;
  final double kurekR;

  /// false: duvar, true: tezgâh ve önündekiler (karakter ikisinin arasında durur)
  final bool on;

  @override
  void paint(Canvas c, Size s) {
    if (!on) {
      final o = (s.width / 390).clamp(1.0, 1.5), g = 70 * o, y = 56 * o, a = 8 * o;
      c.drawRect(Offset.zero & s, _b(PizzaRenk.duvar));
      final boya = _b(PizzaRenk.tugla);
      var i = 0;
      for (var ty = -y * .55; ty < tezgahY; ty += y + a, i++) {
        for (var x = i.isEven ? -g * .56 : 0.0; x < s.width; x += g + a) {
          c.drawRRect(RRect.fromRectXY(Rect.fromLTWH(x, ty, g, y), a, a), boya);
        }
      }
      return;
    }
    c
      ..drawRect(Rect.fromLTRB(0, tezgahY, s.width, s.height), _b(PizzaRenk.ahsap))
      ..drawRect(Rect.fromLTWH(0, tezgahY, s.width, 15), _b(PizzaRenk.ahsapAcik))
      ..drawRect(Rect.fromLTWH(0, tezgahY + 15, s.width, 6), _b(PizzaRenk.ahsapKoyu));
    // Seyrek ahşap damarları
    final damar = _cizgi(PizzaRenk.ahsapKoyu.withValues(alpha: .45), 4);
    final boy = s.height - tezgahY;
    for (final (x, y, l) in [(.04, .45, .16), (.62, .3, .2), (.3, .9, .22), (.78, .72, .15)]) {
      c.drawLine(Offset(s.width * x, tezgahY + boy * y), Offset(s.width * (x + l), tezgahY + boy * y), damar);
    }
    final k = kurek;
    if (k == null) return;
    final r = kurekR;
    c
      ..drawOval(Rect.fromCenter(center: k + Offset(0, r * .1), width: r * 2.05, height: r * 2.02), _golge)
      // Sap sol üstten ekran dışına çıkar
      ..save()
      ..translate(k.dx, k.dy)
      ..rotate(-pi * .25)
      ..drawRRect(RRect.fromRectXY(Rect.fromLTRB(-r * .15, -r * 1.9, r * .15, -r * .8), r * .1, r * .1), _b(const Color(0xFFC98142)))
      ..drawRRect(RRect.fromRectXY(Rect.fromLTRB(-r * .15, -r * 1.9, r * .03, -r * .8), r * .08, r * .08), _b(const Color(0xFFE29A55)))
      ..restore()
      ..drawCircle(k + Offset(0, r * .045), r, _b(const Color(0xFFB8702F)))
      ..drawCircle(k, r, _b(const Color(0xFFE29A55)))
      ..drawCircle(k, r * .94, _b(const Color(0xFFCF8644)));
  }

  @override
  bool shouldRepaint(PizzaZemin o) => o.tezgahY != tezgahY || o.kurek != kurek || o.kurekR != kurekR;
}

void tabakCiz(Canvas c, double r) {
  c
    ..drawCircle(Offset(0, r * .028), r, _b(const Color(0xFFD3DFEA)))
    ..drawCircle(Offset.zero, r, _b(Colors.white))
    ..drawCircle(Offset.zero, r * .885, _b(const Color(0xFFD3DFEA)))
    ..drawCircle(Offset(0, r * .012), r * .872, _b(const Color(0xFFE4EDF5)));
}

/// Kemerli taş fırın. [o] kutu, [t] zaman, [kapak] 0 kapalı 1 açık, [harlı] ateşin coşkusu
void firinCiz(Canvas c, Rect o, double t, double kapak, double harli) {
  final w = o.width, h = o.height;
  c
    ..save()
    ..translate(o.left, o.top);
  Path kemer(double ic) => Path()
    ..moveTo(ic, h)
    ..lineTo(ic, w * .5)
    ..arcToPoint(Offset(w - ic, w * .5), radius: Radius.circular(w * .5 - ic))
    ..lineTo(w - ic, h)
    ..close();
  c
    ..drawPath(kemer(0), _b(const Color(0xFFC93A27)))
    ..drawPath(kemer(w * .035), _b(const Color(0xFFE8604B)));
  // Kemer taşları
  final tas = _b(const Color(0xFFFFC2B3)), m = Offset(w * .5, w * .5);
  for (var i = 0; i < 7; i++) {
    final a = -pi / 2 + pi * (i + .5) / 7;
    c
      ..save()
      ..translate(m.dx + sin(a) * w * .4, m.dy - cos(a) * w * .4)
      ..rotate(a)
      ..drawRRect(RRect.fromRectXY(Rect.fromCenter(center: Offset.zero, width: w * .135, height: w * .13), w * .03, w * .03), tas)
      ..restore();
  }
  for (var y = w * .53; y + w * .12 < h; y += w * .15) {
    for (final x in [w * .1, w * .9]) {
      c.drawRRect(RRect.fromRectXY(Rect.fromLTWH(x - w * .065, y, w * .13, w * .12), w * .03, w * .03), tas);
    }
  }
  final ag = kemer(w * .2);
  c
    ..drawPath(ag, _b(const Color(0xFF5B1B1B)))
    ..save()
    ..clipPath(ag);
  final nefes = 1 + .05 * sin(t * 5);
  c.drawCircle(Offset(w * .5, h * .98), w * .36 * nefes * (1 + harli * .25), _b(const Color(0xFF9E2C1C)));
  // Üç kat alev
  for (final (x, en, boy, f, renk) in [(.35, .2, .36, 0.0, Renk.nar), (.65, .2, .4, 2.1, Renk.nar), (.5, .25, .52, 1.1, Renk.nar), (.42, .15, .3, 3.3, Renk.turuncu), (.58, .16, .36, .6, Renk.turuncu), (.5, .12, .24, 4.4, Renk.gunes)]) {
    _alev(c, Offset(w * x, h), w * en, h * (boy + .12) * (1 + harli * .5), t * 7 + f, renk);
  }
  c
    ..drawLine(Offset(w * .3, h * .97), Offset(w * .7, h * .9), _cizgi(const Color(0xFF7A4322), w * .07))
    ..drawLine(Offset(w * .32, h * .9), Offset(w * .7, h * .98), _cizgi(const Color(0xFF9A5A30), w * .07))
    ..restore();
  // Demir kapak: aşağı doğru açılır
  final kap = h * .25 * (1 - kapak);
  if (kap > 2) {
    final k = RRect.fromRectXY(Rect.fromLTRB(w * .17, h - kap, w * .83, h), w * .05, w * .05);
    c
      ..drawRRect(k, _b(const Color(0xFF2B2250)))
      ..drawRRect(RRect.fromLTRBR(k.left, k.top, k.right, k.bottom - kap * .22, Radius.circular(w * .05)), _b(const Color(0xFF4A3F86)))
      ..drawLine(Offset(w * .4, h - kap * .58), Offset(w * .6, h - kap * .58), _cizgi(Renk.gunes, w * .045));
  }
  if (kapak > .05) {
    c.drawRRect(RRect.fromRectXY(Rect.fromLTRB(w * .14, h - h * .03, w * .86, h + h * .09 * kapak), w * .03, w * .03), _b(const Color(0xFF4A3F86)));
  }
  c
    ..drawRRect(RRect.fromRectXY(Rect.fromLTRB(-w * .03, h, w * 1.03, h * 1.07), w * .03, w * .03), _b(const Color(0xFFC93A27)))
    ..restore();
}

void _alev(Canvas c, Offset alt, double en, double boy, double f, Color renk) {
  final e = en * .5, sal = sin(f) * en * .28, b = boy * (1 + .12 * sin(f * 1.7));
  c.drawPath(
    Path()
      ..moveTo(alt.dx - e, alt.dy)
      ..cubicTo(alt.dx - e * 1.5, alt.dy - b * .45, alt.dx - e * .1 + sal * .3, alt.dy - b * .55, alt.dx + sal, alt.dy - b)
      ..cubicTo(alt.dx + e * .3 + sal * .3, alt.dy - b * .6, alt.dx + e * 1.5, alt.dy - b * .45, alt.dx + e, alt.dy)
      ..close(),
    _b(renk),
  );
}

/// Merdane; [aci] kendi ekseninde yuvarlanma
void merdaneCiz(Canvas c, Offset m, double b, double aci) {
  final h = b * .15;
  c
    ..save()
    ..translate(m.dx, m.dy)
    ..rotate(-.05)
    ..drawRRect(RRect.fromRectXY(Rect.fromCenter(center: Offset(0, h * .42), width: b * .96, height: h * .9), h * .4, h * .4), _golge)
    ..drawRRect(RRect.fromRectXY(Rect.fromCenter(center: Offset.zero, width: b, height: h * .5), h * .25, h * .25), _b(Renk.nar));
  final g = RRect.fromRectXY(Rect.fromCenter(center: Offset.zero, width: b * .7, height: h), h * .3, h * .3);
  c
    ..drawRRect(g, _b(const Color(0xFFD9954F)))
    ..drawRRect(RRect.fromLTRBR(g.left, g.top, g.right, g.bottom - h * .3, Radius.circular(h * .3)), _b(const Color(0xFFFFCB87)));
  // Dönünce kayan damarlar
  for (var i = 0; i < 3; i++) {
    final a = aci + i * 2.1;
    if (cos(a) < 0) continue;
    c.drawLine(Offset(-b * (.24 - i * .1), sin(a) * h * .36), Offset(-b * (.08 - i * .12), sin(a) * h * .36), _cizgi(const Color(0xFFE3A55F), h * .09));
  }
  c.restore();
}

/// Askıda sallanan tava, kepçe ve sarımsak dizisi
void askiCiz(Canvas c, Rect o, double t, double salinim) {
  final w = o.width, h = o.height, s = w / 100;
  c
    ..save()
    ..translate(o.left, o.top)
    ..drawLine(Offset(0, 8 * s), Offset(w, 8 * s), _cizgi(Renk.murekkep, 7 * s))
    ..drawLine(Offset(2, 6.5 * s), Offset(w - 2, 6.5 * s), _cizgi(const Color(0xFF3A4C86), 2.5 * s));
  void as(double x, double f, void Function() ciz) {
    c
      ..save()
      ..translate(x * s, 10 * s)
      ..rotate(sin(t * 1.6 + f) * .05 + salinim * (1 - x / 260))
      ..scale(min(s, h / 96));
    ciz();
    c.restore();
  }

  as(22, 0, () {
    c
      ..drawLine(Offset.zero, const Offset(0, 42), _cizgi(const Color(0xFF8A4C22), 7))
      ..drawCircle(const Offset(0, 60), 22, _b(const Color(0xFF2B2250)))
      ..drawCircle(const Offset(-1.5, 58), 20, _b(const Color(0xFF4A3F86)))
      ..drawCircle(const Offset(0, 60), 15, _b(const Color(0xFF3A3070)))
      ..drawArc(Rect.fromCircle(center: const Offset(0, 60), radius: 10), pi, pi * .5, false, _cizgi(const Color(0xFF7B6EC2), 3));
  });
  as(56, 1.3, () {
    c
      ..drawLine(Offset.zero, const Offset(0, 46), _cizgi(const Color(0xFFE4EDF5), 5))
      ..drawPath(Path()..addArc(Rect.fromCircle(center: const Offset(0, 48), radius: 12), 0, pi), _b(const Color(0xFFFFFFFF)))
      ..drawOval(Rect.fromCenter(center: const Offset(0, 48), width: 24, height: 7), _b(const Color(0xFFB9C9DA)));
  });
  as(84, 2.4, () {
    c.drawLine(Offset.zero, const Offset(0, 50), _cizgi(const Color(0xFFF2AE5F), 3.5));
    for (final (x, y) in [(-7.0, 18.0), (7.0, 26.0), (-6.0, 38.0), (6.0, 47.0), (-3.0, 58.0)]) {
      c
        ..drawPath(Path()..addOval(Rect.fromCenter(center: Offset(x, y), width: 17, height: 15)), _b(const Color(0xFFE9DDEB)))
        ..drawPath(Path()..addOval(Rect.fromCenter(center: Offset(x - 2, y - 1), width: 12, height: 13)), _b(Colors.white))
        ..drawLine(Offset(x, y - 7), Offset(x, y - 11), _cizgi(const Color(0xFFB79AC0), 2.5));
    }
  });
  c.restore();
}

/// Un çuvalı; [ez] ezilme
void cuvalCiz(Canvas c, Offset alt, double b, double ez) {
  c
    ..save()
    ..translate(alt.dx, alt.dy)
    ..scale(b / 60 * (1 + ez), b / 60 * (1 - ez))
    ..drawOval(const Rect.fromLTRB(-28, -7, 30, 5), _golge)
    ..drawPath(Path()
      ..moveTo(-24, 0)
      ..cubicTo(-31, -22, -24, -36, -15, -44)
      ..lineTo(15, -44)
      ..cubicTo(24, -36, 31, -22, 24, 0)
      ..quadraticBezierTo(0, 5, -24, 0), _b(const Color(0xFFE3D2B4)))
    ..drawPath(Path()
      ..moveTo(-24, 0)
      ..cubicTo(-31, -22, -24, -36, -15, -44)
      ..lineTo(7, -44)
      ..cubicTo(15, -30, 17, -14, 11, 1.5)
      ..quadraticBezierTo(-10, 3, -24, 0), _b(const Color(0xFFFFF6E4)))
    ..drawPath(Path()
      ..moveTo(-17, -44)
      ..quadraticBezierTo(-20, -56, -9, -52)
      ..quadraticBezierTo(0, -60, 9, -52)
      ..quadraticBezierTo(20, -56, 17, -44)
      ..close(), _b(const Color(0xFFFFF6E4)))
    ..drawLine(const Offset(-15, -44), const Offset(15, -44), _cizgi(Renk.nar, 5))
    // Buğday başağı
    ..drawLine(const Offset(-2, -6), const Offset(-2, -31), _cizgi(Renk.turuncu, 2.5));
  for (var i = 0; i < 3; i++) {
    for (final y in [-1.0, 1.0]) {
      c
        ..save()
        ..translate(-2 + y * 4.5, -17.0 - i * 6)
        ..rotate(y * .6)
        ..drawOval(const Rect.fromLTRB(-2.4, -4.5, 2.4, 4.5), _b(Renk.turuncu))
        ..restore();
    }
  }
  c.restore();
}

/// Yaramaz fare; ayakları (0,0) üzerinde. [kirinti] ağzında peynir taşır. [f] kuyruk ve burun zamanı
void fareCiz(Canvas c, Offset alt, double b, {required double t, required double ez, required bool kirinti, required bool sola}) {
  c
    ..save()
    ..translate(alt.dx, alt.dy)
    ..scale((sola ? -1 : 1) * b / 60 * (1 + ez), b / 60 * (1 - ez));
  final k = sin(t * 3.1) * 7;
  c
    ..drawOval(const Rect.fromLTRB(-22, -4, 24, 5), _golge)
    ..drawPath(Path()
      ..moveTo(-15, -6)
      ..cubicTo(-34, -2, -36, -20 + k, -25, -24 + k)
      ..quadraticBezierTo(-17, -27 + k, -20, -36 + k), _cizgi(const Color(0xFFFF9C8B), 4))
    ..drawPath(Path()
      ..moveTo(-19, 0)
      ..cubicTo(-22, -24, -8, -34, 4, -32)
      ..cubicTo(18, -30, 19, -10, 17, 0)
      ..close(), _b(const Color(0xFF8C86B8)))
    ..drawPath(Path()
      ..moveTo(-3, 0)
      ..cubicTo(-5, -18, 2, -24, 8, -24)
      ..cubicTo(17, -22, 17, -10, 15, 0)
      ..close(), _b(const Color(0xFFD9D5F0)));
  final titre = sin(t * 9) * .7;
  for (final (x, r) in [(-7.0, 11.0), (17.0, 10.0)]) {
    c
      ..drawCircle(Offset(x, -49 + titre * .5), r, _b(const Color(0xFF8C86B8)))
      ..drawCircle(Offset(x + .5, -48 + titre * .5), r * .62, _b(const Color(0xFFFFB8A8)));
  }
  c
    ..drawPath(Path()
      ..moveTo(-12, -36)
      ..cubicTo(-12, -54, 16, -56, 24, -40)
      ..quadraticBezierTo(33, -30, 27, -26)
      ..cubicTo(14, -16, -12, -18, -12, -36), _b(const Color(0xFFAFA9D6)))
    ..drawOval(const Rect.fromLTRB(1, -43, 8, -34), _b(Renk.murekkep))
    ..drawOval(const Rect.fromLTRB(14, -43, 20.5, -34.5), _b(Renk.murekkep))
    ..drawCircle(const Offset(5.6, -40.5), 1.7, _b(Colors.white))
    ..drawCircle(const Offset(18.4, -40.5), 1.6, _b(Colors.white))
    ..drawOval(const Rect.fromLTRB(-5, -33, 3, -28), _b(const Color(0xFFFFB8A8)))
    ..drawCircle(Offset(29 + titre, -30), 3.6, _b(Renk.nar));
  final biyik = _cizgi(const Color(0xFF6D679B), 1.5);
  c
    ..drawLine(const Offset(18, -26), Offset(7, -23 + titre), biyik)
    ..drawLine(const Offset(19, -24), Offset(10, -19 + titre), biyik)
    ..drawOval(const Rect.fromLTRB(-14, -4, 0, 2), _b(const Color(0xFFFFB8A8)))
    ..drawOval(const Rect.fromLTRB(6, -4, 20, 2), _b(const Color(0xFFFFB8A8)));
  if (kirinti) {
    c
      ..drawPath(Path()
        ..moveTo(16, -12)
        ..lineTo(36, -24)
        ..lineTo(38, -9)
        ..close(), _b(PizzaRenk.peynir))
      ..drawPath(Path()
        ..moveTo(16, -12)
        ..lineTo(38, -9)
        ..lineTo(37, -3)
        ..lineTo(18, -6)
        ..close(), _b(PizzaRenk.peynirKoyu))
      ..drawCircle(const Offset(31, -15), 2.4, _b(PizzaRenk.peynirKoyu));
  } else {
    c.drawOval(const Rect.fromLTRB(8, -19, 17, -12), _b(const Color(0xFFAFA9D6)));
  }
  c.restore();
}

/// Aşçının tabağın kenarını tutan fırın eldiveni
void eldivenCiz(Canvas c, double b, {required bool sol}) {
  c
    ..save()
    ..scale((sol ? 1 : -1) * b / 40, b / 40)
    ..drawRRect(RRect.fromRectXY(const Rect.fromLTRB(-14, -30, 14, -12), 6, 6), _b(Colors.white))
    ..drawRRect(RRect.fromRectXY(const Rect.fromLTRB(3, -30, 14, -12), 6, 6), _b(const Color(0xFFD9E6F2)))
    ..drawRRect(RRect.fromRectXY(const Rect.fromLTRB(-15, -16, 15, 20), 14, 14), _b(const Color(0xFF2A8FD0)))
    ..drawRRect(RRect.fromRectXY(const Rect.fromLTRB(-15, -16, 9, 18), 12, 13), _b(const Color(0xFF3DA9EC)))
    ..save()
    ..translate(13, -2)
    ..rotate(-.7)
    ..drawRRect(RRect.fromRectXY(const Rect.fromLTRB(-6, -6, 7, 15), 7, 7), _b(const Color(0xFF2A8FD0)))
    ..restore()
    ..drawLine(const Offset(-4, 8), const Offset(-4, 14), _cizgi(const Color(0xFF1F78B4), 2.5))
    ..drawLine(const Offset(4, 8), const Offset(4, 14), _cizgi(const Color(0xFF1F78B4), 2.5))
    ..restore();
}

final _ip = _b(const Color(0xFFFFDF85));

/// Uzadıkça incelen peynir ipi
void peynirIpi(Canvas c, Offset a, Offset b, double r, double gerilim) {
  final d = b - a, l = d.distance;
  if (l < 1) return;
  final n = Offset(-d.dy, d.dx) / l, w = r * .055 * (1 - gerilim * .35), orta = r * .035 * (1 - gerilim) + .8, m = (a + b) / 2 + Offset(0, r * .12 * (1 - gerilim));
  c.drawPath(
    Path()
      ..moveTo(a.dx + n.dx * w, a.dy + n.dy * w)
      ..quadraticBezierTo(m.dx + n.dx * orta, m.dy + n.dy * orta, b.dx + n.dx * w, b.dy + n.dy * w)
      ..lineTo(b.dx - n.dx * w, b.dy - n.dy * w)
      ..quadraticBezierTo(m.dx - n.dx * orta, m.dy - n.dy * orta, a.dx - n.dx * w, a.dy - n.dy * w)
      ..close(),
    _ip,
  );
}

final _buharBoya = Paint()
  ..style = PaintingStyle.stroke
  ..strokeCap = StrokeCap.round;

/// Sıcak dilimlerden ([m]) yükselip dağılan buhar kıvrımları
void buharCiz(Canvas c, List<Offset> m, double r, double t) {
  for (var i = 0; i < m.length; i++) {
    final o = (t * .32 + i / 3) % 1, x = m[i].dx, y = m[i].dy - o * r * .6, b = r * .2;
    _buharBoya
      ..strokeWidth = r * .055
      ..color = Colors.white.withValues(alpha: .55 * sin(o * pi));
    final k = sin(t * 2 + i) * r * .06;
    c.drawPath(
      Path()
        ..moveTo(x, y)
        ..cubicTo(x + b * .7 + k, y - b * .5, x - b * .7 + k, y - b, x + k, y - b * 1.6),
      _buharBoya,
    );
  }
}
