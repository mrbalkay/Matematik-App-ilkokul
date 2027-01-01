// Simit dükkânının çizim parçaları. Paralar gerçek para taklidi değildir: oyun parası, yazı ve şekillerle.

import 'dart:math';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../cekirdek/tema.dart';
import 'pizza_dukkan_ortak.dart';

Paint _b(Color r) => Paint()..color = r;
Paint _cizgi(Color r, double k) => Paint()
  ..color = r
  ..style = PaintingStyle.stroke
  ..strokeWidth = k
  ..strokeCap = StrokeCap.round
  ..strokeJoin = StrokeJoin.round;

final _golge = _b(Renk.murekkep.withValues(alpha: .18));

// ---- Paralar ----

/// Değeri büyüdükçe boyu da büyür: renk tek ipucu değildir
Size paraBoy(int d) => switch (d) {
      1 => const Size(46, 46),
      5 => const Size(56, 56),
      10 => const Size(80, 48),
      20 => const Size(86, 50),
      50 => const Size(92, 52),
      100 => const Size(98, 54),
      _ => const Size(104, 56),
    };

bool madeni(int d) => d < 10;

({Color ana, Color koyu, Color acik}) _paraRenk(int d) => switch (d) {
      1 => (ana: const Color(0xFFC9D6E4), koyu: const Color(0xFF8FA3BC), acik: const Color(0xFFEDF3F9)),
      5 => (ana: Renk.gunes, koyu: Renk.gunesKoyu, acik: const Color(0xFFFFE48A)),
      10 => (ana: const Color(0xFFFF8F7E), koyu: Renk.narKoyu, acik: const Color(0xFFFFD9D1)),
      20 => (ana: const Color(0xFF6CCF88), koyu: Renk.yaprakKoyu, acik: const Color(0xFFD6F5DE)),
      50 => (ana: const Color(0xFFFFB05C), koyu: const Color(0xFFBF6210), acik: const Color(0xFFFFE8CC)),
      100 => (ana: const Color(0xFF62CDE2), koyu: const Color(0xFF0E7F96), acik: const Color(0xFFD5F4FA)),
      _ => (ana: const Color(0xFFA99BF0), koyu: Renk.gece, acik: const Color(0xFFE7E2FF)),
    };

/// Merkezi (0,0) olan hazır para çizimi
ui.Picture paraResmi(int d, YaziDeposu y) {
  final kayit = ui.PictureRecorder(), c = Canvas(kayit), b = paraBoy(d), r = _paraRenk(d);
  if (madeni(d)) {
    final t = b.width / 2;
    c
      ..drawCircle(Offset(0, t * .12), t, _b(r.koyu))
      ..drawCircle(Offset.zero, t, _b(r.ana));
    if (d == 5) {
      // Çentikli kenar
      for (var i = 0; i < 16; i++) {
        c.drawCircle(kutup(i * pi / 8, t * .88), t * .055, _b(r.koyu));
      }
    } else {
      c.drawCircle(Offset.zero, t * .86, _cizgi(r.koyu.withValues(alpha: .6), t * .05));
    }
    c
      ..drawCircle(Offset.zero, t * .74, _b(r.acik))
      ..drawArc(Rect.fromCircle(center: Offset.zero, radius: t * .66), pi * 1.05, pi * .4, false, _cizgi(Colors.white, t * .07));
    y.ciz(c, '$d', Offset(0, -t * .17), t * .98);
    y.ciz(c, 'lira', Offset(0, t * .42), t * .42);
  } else {
    final k = Rect.fromCenter(center: Offset.zero, width: b.width, height: b.height);
    c
      ..drawRRect(RRect.fromRectXY(k.shift(const Offset(0, 3)), 9, 9), _b(r.koyu))
      ..drawRRect(RRect.fromRectXY(k, 9, 9), _b(r.ana))
      ..drawRRect(RRect.fromRectXY(k.deflate(5), 6, 6), _b(r.acik))
      ..save()
      ..clipRRect(RRect.fromRectXY(k.deflate(5), 6, 6));
    // Her değerin kendi deseni
    final desen = _b(r.ana.withValues(alpha: .55)), x = b.width / 2;
    for (final s in const [-1.0, 1.0]) {
      final m = Offset(s * x * .74, 0);
      switch (d) {
        case 10:
          for (final o in const [-13.0, 0.0, 13.0]) {
            c.drawCircle(m + Offset(0, o), 4.6, desen);
          }
        case 20:
          for (final o in const [-9.0, 9.0]) {
            c
              ..save()
              ..translate(m.dx, o)
              ..rotate(s * .7)
              ..drawOval(const Rect.fromLTRB(-9, -4.5, 9, 4.5), desen)
              ..restore();
          }
        case 50:
          c.drawPath(Path()..addPolygon([for (var i = 0; i < 4; i++) m + kutup(i * pi / 2, i.isEven ? 19 : 11)], true), desen);
        case 100:
          for (final q in const [8.0, 15.0]) {
            c.drawCircle(m, q, _cizgi(r.ana.withValues(alpha: .6), 3.4));
          }
        default:
          final yildiz = Path();
          for (var i = 0; i < 10; i++) {
            final p = m + kutup(i * pi / 5, i.isEven ? 14 : 7);
            i == 0 ? yildiz.moveTo(p.dx, p.dy) : yildiz.lineTo(p.dx, p.dy);
          }
          c.drawPath(yildiz..close(), desen);
      }
    }
    c.restore();
    y.ciz(c, '$d', const Offset(0, -5), 29);
    y.ciz(c, 'lira', const Offset(0, 14), 13.5);
  }
  return kayit.endRecording();
}

// ---- Dükkân: değişmeyen parçalar ----

class DukkanYer {
  DukkanYer(this.b, int cesit) {
    final w = b.width, h = b.height;
    satir = cesit > 3 && w < 600 ? 2 : 1;
    tente = (h * .09).clamp(38.0, 84.0);
    final cuzdanH = satir == 2 ? (h * .27).clamp(122.0, 166.0) : (h * .215).clamp(98.0, 190.0);
    final matH = min((h * .27).clamp(112.0, 260.0), w * .46);
    cuzdan = Rect.fromLTRB(6, h - cuzdanH, w - 6, h - 15);
    final sag = (w * .27).clamp(92.0, 190.0);
    mat = Rect.fromLTRB(10, cuzdan.top - 8 - matH, w - sag - 18, cuzdan.top - 10);
    tamam = Rect.fromCenter(center: Offset(w - 9 - sag / 2, mat.center.dy), width: sag, height: min(mat.height - 14, sag * .92));
    tezgahY = mat.top - 24;
    final dukkan = tezgahY - tente;
    musteriG = min(w * .3, dukkan * .84 / 1.15);
    musteri = Rect.fromLTWH(w * .165 - musteriG / 2, tezgahY - musteriG * 1.15 * .93, musteriG, musteriG * 1.15);
    final kh = min(dukkan * .66, w * .34), kw = min(w * .31, kh * 1.18);
    kasa = Rect.fromLTWH(w * .835 - kw / 2, tezgahY + 6 - kh, kw, kh);
    urunB = min(w * .215, dukkan * .47);
    urun = Offset(w * .505, tezgahY + 7);
    final bosluk = musteri.top - tente;
    // Uzun ekranlarda duvarda pencere ve raf için yer vardır
    if (bosluk > 62) pencere = Rect.fromLTRB(w * .05, tente + min(18, bosluk * .1), w * .245, musteri.top + min(8, musteriG * .1) - 4);
    final etB = (w * .063).clamp(21.0, 40.0);
    etiketX = w * .55;
    etiketYazi = etB;
    final rafY = tezgahY - urunB * 1.02 - 20;
    final rafH = min(w * .12, rafY - tente - 16 - etB * 2.3);
    if (rafH > 32) raf = Rect.fromCenter(center: Offset(w * .52, rafY - rafH / 2), width: min(w * .285, rafH * 2.6), height: rafH);
    final saatBos = kasa.top - tente - 6;
    saatR = min(saatBos * (saatBos > 84 ? .3 : .46), w * .1);
    saat = Offset(w * (saatBos > w * .25 ? .835 : .9), tente + 6 + saatR);
    zil = Offset(w * .305, tente - 4);
    guvercinB = min(w * .115, 62.0);
    final p = pencere;
    guvercinler = p != null ? [Offset(p.left + p.width * .3, p.bottom), Offset(p.left + p.width * .74, p.bottom)] : [Offset(kasa.left + kasa.width * .26, kasa.top + 2)];
    kedi = Offset(w * .655, tezgahY + 4);
  }

  final Size b;
  late final int satir;
  late final double tente, tezgahY, musteriG, urunB, saatR, guvercinB, etiketYazi, etiketX;
  late final Rect cuzdan, mat, tamam, musteri, kasa;
  late final Offset urun, saat, zil, kedi;
  late final List<Offset> guvercinler;
  Rect? pencere, raf;
}

/// Duvar, pencere çerçevesi ve raf ([on] false); tezgâh, örtü ve cüzdan ([on] true)
class DukkanZemin extends CustomPainter {
  DukkanZemin(this.d, {required this.on});
  final DukkanYer d;
  final bool on;

  @override
  void paint(Canvas c, Size s) {
    final w = s.width;
    if (!on) {
      c.drawRect(Offset.zero & s, _b(const Color(0xFF9BDCC8)));
      // Duvar kâğıdı şeritleri
      final serit = _b(const Color(0xFFA9E3D1)), g = (w / 12).clamp(30.0, 60.0);
      for (var x = g / 2; x < w; x += g * 2) {
        c.drawRect(Rect.fromLTWH(x, 0, g, d.tezgahY), serit);
      }
      final r = d.raf;
      if (r != null) _raf(c, r);
      return;
    }
    c
      ..drawRect(Rect.fromLTRB(0, d.tezgahY, w, s.height), _b(const Color(0xFFD98B3A)))
      ..drawRect(Rect.fromLTWH(0, d.tezgahY, w, 13), _b(const Color(0xFFF2AE5F)))
      ..drawRect(Rect.fromLTWH(0, d.tezgahY + 13, w, 6), _b(const Color(0xFFA8612F)));
    final damar = _cizgi(const Color(0xFFC57A2E), 4);
    for (final (x, y, l) in [(.74, .1, .2), (.02, .5, .1), (.84, .46, .12)]) {
      final yy = d.tezgahY + 24 + (s.height - d.tezgahY) * y;
      c.drawLine(Offset(w * x, yy), Offset(w * (x + l), yy), damar);
    }
    // Para örtüsü: dikişli kumaş
    final m = RRect.fromRectXY(d.mat, 18, 18);
    c
      ..drawRRect(m.shift(const Offset(0, 5)), _b(const Color(0xFFA8612F)))
      ..drawRRect(m, _b(const Color(0xFFFFF3DA)))
      ..drawPath(kesikli(Path()..addRRect(m.deflate(7)), 9, 7), _cizgi(const Color(0xFFEBC98D), 2.6));
    // Cüzdan
    final k = d.cuzdan, kr = RRect.fromRectXY(k, 24, 24);
    c
      ..drawRRect(kr.shift(const Offset(0, 5)), _b(const Color(0xFF6B351A)))
      ..drawRRect(kr, _b(const Color(0xFF8E4A2A)))
      ..drawRRect(RRect.fromRectXY(Rect.fromLTRB(k.left + 5, k.top + 5, k.right - 5, k.bottom - 6), 19, 19), _b(const Color(0xFFA65A35)))
      ..drawPath(kesikli(Path()..addRRect(kr.deflate(10)), 9, 7), _cizgi(const Color(0xFFD08A5B), 2.4));
  }

  void _raf(Canvas c, Rect r) {
    final h = r.height;
    c
      ..drawRRect(RRect.fromRectXY(Rect.fromLTRB(r.left + 6, r.bottom + 6, r.right, r.bottom + 12), 3, 3), _b(const Color(0xFF7FC4AF)))
      ..drawRRect(RRect.fromRectXY(Rect.fromLTRB(r.left, r.bottom, r.right, r.bottom + 8), 3, 3), _b(const Color(0xFFA8612F)))
      ..drawRRect(RRect.fromRectXY(Rect.fromLTRB(r.left, r.bottom, r.right, r.bottom + 4), 3, 3), _b(const Color(0xFFC98142)));
    for (final (x, o, renk, koyu) in [(.16, 1.0, const Color(0xFFFF9A3D), const Color(0xFFE07C1F)), (.5, .78, Renk.nar, Renk.narKoyu), (.84, .9, const Color(0xFF8BE0A0), Renk.yaprak)]) {
      final m = r.left + r.width * x, g = r.width * .24, y = h * .74 * o;
      c
        ..drawRRect(RRect.fromRectXY(Rect.fromLTRB(m - g / 2, r.bottom - y, m + g / 2, r.bottom), g * .22, g * .22), _b(koyu))
        ..drawRRect(RRect.fromRectXY(Rect.fromLTRB(m - g / 2, r.bottom - y, m + g * .26, r.bottom), g * .22, g * .22), _b(renk))
        ..drawRect(Rect.fromLTRB(m - g * .46, r.bottom - y * .68, m + g * .46, r.bottom - y * .28), _b(Colors.white))
        ..drawRRect(RRect.fromRectXY(Rect.fromLTRB(m - g * .42, r.bottom - y - h * .15, m + g * .42, r.bottom - y + 2), 3, 3), _b(Renk.murekkep));
    }
  }

  @override
  bool shouldRepaint(DukkanZemin o) => o.d != d;
}

// ---- Canlı nesneler ----

/// Rüzgârda dalgalanan tente
void tenteCiz(Canvas c, double w, double h, double t, double dalga) {
  final bar = h * .2, n = max(6, (w / 65).round()), g = w / n;
  c.drawRect(Rect.fromLTWH(0, 0, w, h * .62), _golge);
  for (var i = 0; i < n; i++) {
    final x = i * g, y0 = h * .64 + sin(t * 1.7 + i * .7) * h * .03 + sin(t * 11 - i * 1.1) * dalga * h * .14, y1 = h * .64 + sin(t * 1.7 + (i + 1) * .7) * h * .03 + sin(t * 11 - (i + 1) * 1.1) * dalga * h * .14;
    final orta = max(y0, y1) + h * .47;
    final beyaz = i.isOdd;
    final yol = Path()
      ..moveTo(x, bar * .5)
      ..lineTo(x + g, bar * .5)
      ..lineTo(x + g, y1)
      ..cubicTo(x + g, orta, x, orta, x, y0)
      ..close();
    c
      ..drawPath(yol.shift(Offset(0, h * .045)), _b(beyaz ? const Color(0xFFD3DFEA) : Renk.narKoyu))
      ..drawPath(yol, _b(beyaz ? Colors.white : Renk.nar));
  }
  c.drawRect(Rect.fromLTWH(0, 0, w, bar), _b(Renk.murekkep));
}

/// Kapı zili; (0,0) asıldığı yer
void zilCiz(Canvas c, Offset m, double b, double aci) {
  c
    ..save()
    ..translate(m.dx, m.dy)
    ..rotate(aci)
    ..scale(b / 40)
    ..drawLine(Offset.zero, const Offset(0, 14), _cizgi(Renk.murekkep, 3))
    ..save()
    ..translate(0, 38)
    ..rotate(-aci * 1.6)
    ..drawCircle(const Offset(0, 4), 5, _b(Renk.narKoyu))
    ..restore();
  final can = Path()
    ..moveTo(-16, 38)
    ..cubicTo(-11, 32, -13, 13, 0, 13)
    ..cubicTo(13, 13, 11, 32, 16, 38)
    ..close();
  c
    ..drawPath(can, _b(Renk.gunesKoyu))
    ..save()
    ..translate(-2, 0)
    ..scale(.84, .97)
    ..drawPath(can, _b(Renk.gunes))
    ..restore()
    ..drawLine(const Offset(-6, 21), const Offset(-8, 30), _cizgi(const Color(0xFFFFEFB0), 3))
    ..drawRRect(RRect.fromRectXY(const Rect.fromLTRB(-18, 35, 18, 40), 2.5, 2.5), _b(Renk.gunesKoyu))
    ..restore();
}

/// Askıda sallanan fiyat etiketi (onaylanan ok biçimli etiket)
void etiketCiz(Canvas c, Offset m, double boy, double ip, double aci, String metin, YaziDeposu y) {
  final yz = y.al(metin, boy), g = yz.width + boy * 1.5, h = boy * 1.55;
  c
    ..save()
    ..translate(m.dx, m.dy)
    ..rotate(aci)
    ..drawLine(Offset(-g * .3, -4), Offset(-g * .3, ip + 4), _cizgi(Renk.murekkep, 2.5))
    ..drawLine(Offset(g * .3, -4), Offset(g * .3, ip + 4), _cizgi(Renk.murekkep, 2.5))
    ..translate(-g / 2, ip);
  final yol = Path()
    ..moveTo(h * .2, 0)
    ..lineTo(g - h * .22, 0)
    ..quadraticBezierTo(g - h * .1, 0, g, h / 2)
    ..quadraticBezierTo(g - h * .1, h, g - h * .22, h)
    ..lineTo(h * .2, h)
    ..quadraticBezierTo(0, h, 0, h * .8)
    ..lineTo(0, h * .2)
    ..quadraticBezierTo(0, 0, h * .2, 0)
    ..close();
  c
    ..drawPath(yol.shift(const Offset(0, 4)), _b(const Color(0xFF6FB6A1)))
    ..drawPath(yol, _b(Colors.white))
    ..drawCircle(Offset(g - h * .32, h / 2), h * .09, _b(Renk.murekkep));
  y.ciz(c, metin, Offset(boy * .45 + yz.width / 2, h / 2), boy);
  c.restore();
}

/// Duvar saati; [tik] saniye kolunun açısı, [cevir] dokununca dönen fazladan açı
void saatCiz(Canvas c, Offset m, double r, {required double tik, required double cevir, required double sarkac, required bool sarkacli}) {
  c
    ..save()
    ..translate(m.dx, m.dy);
  if (sarkacli) {
    c
      ..save()
      ..rotate(sarkac)
      ..drawLine(Offset(0, r * .8), Offset(0, r * 1.62), _cizgi(Renk.murekkep, r * .07))
      ..drawCircle(Offset(0, r * 1.68), r * .2, _b(Renk.gunesKoyu))
      ..drawCircle(Offset(-r * .02, r * 1.65), r * .17, _b(Renk.gunes))
      ..restore();
  }
  c
    ..drawCircle(Offset(r * .05, r * .07), r, _b(const Color(0xFF7FC4AF)))
    ..drawCircle(Offset.zero, r, _b(Renk.murekkep))
    ..drawCircle(Offset.zero, r * .83, _b(Colors.white));
  for (var i = 0; i < 12; i++) {
    c.drawCircle(kutup(i * pi / 6, r * .69), i % 3 == 0 ? r * .065 : r * .034, _b(Renk.murekkep));
  }
  c
    ..drawLine(Offset.zero, kutup(pi / 2 + cevir / 12, r * .36), _cizgi(Renk.nar, r * .11))
    ..drawLine(Offset.zero, kutup(cevir, r * .54), _cizgi(Renk.nar, r * .1))
    ..drawLine(kutup(tik + pi, r * .14), kutup(tik, r * .58), _cizgi(Renk.murekkep, r * .045))
    ..drawCircle(Offset.zero, r * .08, _b(Renk.murekkep))
    ..restore();
}

/// Pencere: gökyüzü ve geçen bulut
void pencereCiz(Canvas c, Rect r, double t) {
  c
    ..drawRRect(RRect.fromRectXY(r.inflate(6), 12, 12), _b(Colors.white))
    ..save()
    ..clipRRect(RRect.fromRectXY(r, 7, 7))
    ..drawRect(r, _b(const Color(0xFFA9E4F7)));
  for (final (y, o, f) in [(.3, 1.0, 0.0), (.58, .7, .55)]) {
    final x = r.left + ((t * .035 * o + f) % 1.5 - .25) * r.width, q = r.width * .13 * o, yy = r.top + r.height * y, b = _b(Colors.white);
    c
      ..drawCircle(Offset(x, yy), q, b)
      ..drawCircle(Offset(x + q * 1.1, yy - q * .4), q * 1.2, b)
      ..drawCircle(Offset(x + q * 2.3, yy), q * .9, b)
      ..drawRect(Rect.fromLTRB(x, yy, x + q * 2.3, yy + q * .88), b);
  }
  c
    ..drawOval(Rect.fromLTRB(r.left - r.width * .2, r.bottom - r.height * .22, r.left + r.width * .7, r.bottom + r.height * .3), _b(const Color(0xFF8BE0A0)))
    ..drawOval(Rect.fromLTRB(r.left + r.width * .4, r.bottom - r.height * .16, r.right + r.width * .3, r.bottom + r.height * .3), _b(const Color(0xFF6CCF88)))
    ..restore()
    ..drawRRect(RRect.fromRectXY(Rect.fromLTRB(r.left - 11, r.bottom - 1, r.right + 11, r.bottom + 10), 4, 4), _b(const Color(0xFFD3DFEA)))
    ..drawRRect(RRect.fromRectXY(Rect.fromLTRB(r.left - 11, r.bottom - 1, r.right + 11, r.bottom + 6), 4, 4), _b(Colors.white));
}

/// Güvercin, ayakları (0,0). [kanat] 0 kapalı; uçarken [ucuyor]. [gaga] 1: yere eğilmiş.
void guvercinCiz(Canvas c, Offset m, double b, {required double gaga, required bool ucuyor, required double kanat, required double bas, required bool sola}) {
  const govde = Color(0xFF9DB2D6), koyu = Color(0xFF6F84AB);
  c
    ..save()
    ..translate(m.dx, m.dy)
    ..scale((sola ? -1 : 1) * b / 46, b / 46);
  if (!ucuyor) {
    final ayak = _cizgi(Renk.turuncu, 2.6);
    c
      ..drawLine(const Offset(-3, -9), const Offset(-3, -1), ayak)
      ..drawLine(const Offset(5, -9), const Offset(5, -1), ayak);
  }
  c
    ..save()
    ..translate(0, -9)
    ..rotate(gaga * .6)
    ..drawPath(Path()
      ..moveTo(-12, -8)
      ..lineTo(-29, 0)
      ..lineTo(-26, 5)
      ..lineTo(-8, 1)
      ..close(), _b(koyu))
    ..drawPath(Path()
      ..moveTo(-17, -6)
      ..cubicTo(-12, -23, 4, -21, 10, -26)
      ..cubicTo(20, -20, 20, 2, 2, 3)
      ..cubicTo(-8, 3, -15, 1, -17, -6), _b(govde))
    ..translate(11 + bas * 3, -25)
    ..rotate(gaga * .5)
    ..drawPath(Path()
      ..moveTo(-8, 12)
      ..lineTo(-7, 0)
      ..lineTo(8, 0)
      ..lineTo(7, 14)
      ..close(), _b(const Color(0xFF5FBFA5)))
    ..drawCircle(const Offset(0, -3), 9, _b(koyu))
    ..drawPath(Path()
      ..moveTo(8, -6)
      ..lineTo(16, -1)
      ..lineTo(7, 1)
      ..close(), _b(Renk.turuncu))
    ..drawCircle(const Offset(3, -4.5), 3, _b(Colors.white))
    ..drawCircle(const Offset(3.6, -4.5), 1.7, _b(Renk.murekkep))
    ..restore();
  if (ucuyor) {
    for (final (renk, x) in [(koyu, 3.0), (const Color(0xFFB9C9E6), -3.0)]) {
      c
        ..save()
        ..translate(x, -26)
        ..scale(1, kanat)
        ..drawPath(Path()
          ..moveTo(9, 0)
          ..cubicTo(4, -18, -12, -30, -22, -28)
          ..cubicTo(-18, -18, -16, -6, -10, 1)
          ..close(), _b(renk))
        ..restore();
    }
  } else {
    c.drawPath(
      Path()
        ..moveTo(6, -25)
        ..cubicTo(8, -12, -4, -7, -19, -11)
        ..cubicTo(-16, -22, -6, -28, 6, -25),
      _b(const Color(0xFF7F95BD)),
    );
  }
  c.restore();
}

/// Tezgâhın arkasına saklanan tekir: kuyruğu sallanır, dürtülünce başını çıkarır
void sakliKediCiz(Canvas c, Offset m, double b, double t, double bak) {
  c
    ..save()
    ..translate(m.dx, m.dy)
    ..scale(b / 60);
  final k = sin(t * 1.9) * 9, u = sin(t * 1.9 - .9) * 7, y = bak * 18;
  final kuyruk = Path()
    ..moveTo(20, 8)
    ..cubicTo(30, -18 + y, 8 + k * .5, -32 + y, 18 + k, -50 + y)
    ..quadraticBezierTo(21 + k, -58 + y, 14 + k + u, -62 + y);
  c.drawPath(kuyruk, _cizgi(const Color(0xFFF08A2C), 11));
  // Kuyruk ucu beyaz
  c.drawLine(Offset(16.5 + k + u * .7, -60.5 + y), Offset(14 + k + u, -62 + y), _cizgi(Colors.white, 11));
  if (bak > .02) {
    c.translate(-8, 52 * (1 - bak));
    for (final s in const [-1.0, 1.0]) {
      c
        ..drawPath(Path()..addPolygon([Offset(s * 22, -22), Offset(s * 21, -50), Offset(s * 4, -36)], true), _b(const Color(0xFFF08A2C)))
        ..drawPath(Path()..addPolygon([Offset(s * 18, -30), Offset(s * 18, -43), Offset(s * 9, -36)], true), _b(const Color(0xFFFFB8A8)));
    }
    c
      ..drawOval(const Rect.fromLTRB(-26, -42, 26, 4), _b(const Color(0xFFF08A2C)))
      ..drawOval(const Rect.fromLTRB(-14, -18, 14, 2), _b(const Color(0xFFFFF3DF)));
    final cz = _cizgi(const Color(0xFFC96815), 4);
    for (final x in const [-7.0, 0.0, 7.0]) {
      c.drawLine(Offset(x, -39), Offset(x * .9, -32), cz);
    }
    for (final s in const [-1.0, 1.0]) {
      c
        ..drawOval(Rect.fromCenter(center: Offset(s * 11, -22), width: 9, height: 12), _b(Renk.murekkep))
        ..drawCircle(Offset(s * 11 + 1.6, -24.5), 2, _b(Colors.white));
    }
    c
      ..drawPath(Path()..addPolygon([const Offset(-3.5, -14), const Offset(3.5, -14), const Offset(0, -10)], true), _b(Renk.nar))
      ..drawPath(Path()
        ..moveTo(-6, -8)
        ..quadraticBezierTo(-3, -4, 0, -8)
        ..quadraticBezierTo(3, -4, 6, -8), _cizgi(Renk.murekkep, 2));
  }
  c.restore();
}

/// Eski usul yazar kasa, 120x110 birimlik kutuda. [cekmece] 0..1, [tus] basılan tuş anı
void kasaCiz(Canvas c, Rect r, {required double cekmece, required double tus, required void Function(Canvas c) ekran}) {
  const g = Color(0xFF5A48C8), k = Color(0xFF43349E), a = Color(0xFF7B6AE0);
  c
    ..save()
    ..translate(r.left, r.top)
    ..scale(r.width / 120, r.height / 110)
    // Yan kol
    ..save()
    ..translate(112, 62)
    ..rotate(-.25 + cekmece * 1.1)
    ..drawLine(Offset.zero, const Offset(9, -22), _cizgi(Renk.golge, 5))
    ..drawCircle(const Offset(9, -24), 6, _b(Renk.nar))
    ..restore()
    // Gövde
    ..drawPath(Path()
      ..moveTo(14, 44)
      ..lineTo(106, 44)
      ..lineTo(116, 86)
      ..lineTo(4, 86)
      ..close(), _b(k))
    ..drawPath(Path()
      ..moveTo(14, 44)
      ..lineTo(90, 44)
      ..lineTo(98, 86)
      ..lineTo(4, 86)
      ..close(), _b(g));
  for (var s = 0; s < 2; s++) {
    for (var i = 0; i < 5; i++) {
      final basik = tus > 0 && (i + s * 5) == (tus * 10).floor() % 10 ? 1.5 : 0.0, m = Offset(26 + i * 15.5 - s * 1.5, 58.0 + s * 15 + basik);
      c
        ..drawOval(Rect.fromCenter(center: m + const Offset(0, 2), width: 11.5, height: 9), _b(k))
        ..drawOval(Rect.fromCenter(center: m, width: 11.5, height: 9), _b(i == 4 ? Renk.gunes : (s == 0 ? Colors.white : const Color(0xFFCFC7F7))));
    }
  }
  // Çekmece
  c.drawRRect(RRect.fromRectXY(const Rect.fromLTRB(0, 84, 120, 110), 7, 7), _b(k));
  if (cekmece > .02) {
    final y = cekmece * 26;
    c
      ..drawRect(Rect.fromLTRB(7, 90, 113, 90 + y), _b(const Color(0xFF2D2380)))
      ..save()
      ..clipRect(Rect.fromLTRB(7, 86, 113, 90 + y));
    for (var i = 0; i < 6; i++) {
      c
        ..drawCircle(Offset(18 + i * 17, 95 + y * .55), 7.5, _b(i.isEven ? Renk.gunesKoyu : const Color(0xFF8FA3BC)))
        ..drawCircle(Offset(18 + i * 17, 93.5 + y * .55), 7.5, _b(i.isEven ? Renk.gunes : const Color(0xFFDCE6F0)));
    }
    c
      ..restore()
      ..translate(0, y);
  }
  c
    ..drawRRect(RRect.fromRectXY(const Rect.fromLTRB(3, 89, 117, 109), 5, 5), _b(g))
    ..drawRRect(RRect.fromRectXY(const Rect.fromLTRB(3, 89, 117, 94), 4, 4), _b(a))
    ..drawLine(const Offset(48, 101), const Offset(72, 101), _cizgi(Renk.gunes, 5));
  if (cekmece > .02) c.translate(0, -cekmece * 26);
  // Ekran
  c
    ..drawRect(const Rect.fromLTRB(50, 38, 70, 48), _b(k))
    ..drawRRect(RRect.fromRectXY(const Rect.fromLTRB(2, 0, 118, 46), 9, 9), _b(k))
    ..drawRRect(RRect.fromRectXY(const Rect.fromLTRB(2, 0, 118, 43), 9, 9), _b(a))
    ..drawRRect(RRect.fromRectXY(const Rect.fromLTRB(7, 4, 113, 39), 6, 6), _b(const Color(0xFF1B1550)));
  ekran(c);
  c.restore();
}

final _topGolge = Path.combine(PathOperation.difference, Path()..addOval(Rect.fromCircle(center: Offset.zero, radius: 42)), Path()..addOval(Rect.fromCircle(center: const Offset(-9, -9), radius: 46)));

Path _isirik(double y) {
  final d = Path();
  for (final (x, dy) in const [(2.0, 2.0), (18.0, -3.0), (33.0, 5.0)]) {
    d.addOval(Rect.fromCircle(center: Offset(x, y + dy), radius: 12));
  }
  return Path.combine(PathOperation.difference, Path()..addRect(const Rect.fromLTRB(-80, -130, 80, 20)), d);
}

final _simitIsirik = _isirik(-98), _pogacaIsirik = _isirik(-66);

/// Ürün, tabanı (0,0); [b] genişlik. 0 simit, 1 poğaça, 2 ayran, 3 kitap, 4 top
void urunCiz(Canvas c, int tur, double b, {double donus = 0, bool isirik = false}) {
  c
    ..save()
    ..scale(b / 100);
  if (isirik) c.clipPath(tur == 0 ? _simitIsirik : _pogacaIsirik);
  switch (tur) {
    case 0:
      c.translate(0, -52);
      c
        ..drawCircle(Offset.zero, 38, _cizgi(const Color(0xFFB5651D), 27))
        ..drawArc(Rect.fromCircle(center: Offset.zero, radius: 38), -pi * .78, pi * .8, false, _cizgi(const Color(0xFFD98B3A), 17));
      for (var i = 0; i < 24; i++) {
        final a = i * 2.4, q = 38 + sin(i * 2.2) * 8;
        c
          ..save()
          ..translate(cos(a) * q, sin(a) * q)
          ..rotate(a * 1.7)
          ..drawOval(const Rect.fromLTRB(-3.6, -2.1, 3.6, 2.1), _b(const Color(0xFFFFF0C2)))
          ..restore();
      }
    case 1:
      final g = Path()
        ..moveTo(-47, -12)
        ..cubicTo(-50, -52, -22, -66, 0, -66)
        ..cubicTo(22, -66, 50, -52, 47, -12)
        ..quadraticBezierTo(44, -2, 30, -2)
        ..lineTo(-30, -2)
        ..quadraticBezierTo(-44, -2, -47, -12);
      c
        ..drawPath(g, _b(const Color(0xFFC57726)))
        ..save()
        ..translate(-3, -5)
        ..scale(.9, .9)
        ..drawPath(g, _b(const Color(0xFFEDA546)))
        ..restore()
        ..drawArc(const Rect.fromLTRB(-34, -58, 26, -8), pi * 1.1, pi * .3, false, _cizgi(const Color(0xFFFFCF85), 7));
      for (final (x, y, a) in [(-8.0, -46.0, .3), (8.0, -52.0, -.4), (20.0, -40.0, .8), (-22.0, -36.0, -.7), (4.0, -35.0, .1), (-6.0, -58.0, .9), (30.0, -28.0, .4)]) {
        c
          ..save()
          ..translate(x, y)
          ..rotate(a)
          ..drawOval(const Rect.fromLTRB(-3.6, -2.2, 3.6, 2.2), _b(const Color(0xFF3B2414)))
          ..restore();
      }
    case 2:
      final bardak = Path()
        ..moveTo(-28, -72)
        ..lineTo(28, -72)
        ..lineTo(21, -6)
        ..quadraticBezierTo(20, 0, 13, 0)
        ..lineTo(-13, 0)
        ..quadraticBezierTo(-20, 0, -21, -6)
        ..close();
      c
        ..drawLine(const Offset(6, -66), const Offset(17, -106), _cizgi(Renk.nar, 7))
        ..drawPath(bardak, _b(const Color(0xFFD3DFEA)))
        ..save()
        ..clipPath(bardak)
        ..drawRect(const Rect.fromLTRB(-30, -74, 12, 0), _b(Colors.white))
        ..drawPath(Path()
          ..moveTo(-30, -48)
          ..quadraticBezierTo(-14, -58, 0, -48)
          ..quadraticBezierTo(14, -38, 30, -48)
          ..lineTo(30, -20)
          ..quadraticBezierTo(14, -10, 0, -20)
          ..quadraticBezierTo(-14, -30, -30, -20)
          ..close(), _b(const Color(0xFF2A9FE8)))
        ..restore();
      for (final (x, y, q) in [(-18.0, -76.0, 11.0), (-3.0, -80.0, 13.0), (14.0, -76.0, 12.0)]) {
        c.drawCircle(Offset(x, y), q, _b(const Color(0xFFF7FBFF)));
      }
      c.drawRRect(RRect.fromRectXY(const Rect.fromLTRB(-32, -76, 32, -67), 4, 4), _b(const Color(0xFFE4EDF5)));
    case 3:
      c
        ..rotate(-.06)
        ..drawRRect(RRect.fromRectXY(const Rect.fromLTRB(-34, -92, 40, 0), 7, 7), _b(const Color(0xFF0E7F96)))
        ..drawRRect(RRect.fromRectXY(const Rect.fromLTRB(-28, -88, 37, -5), 4, 4), _b(const Color(0xFFFFF6E4)))
        ..drawRRect(RRect.fromRectXY(const Rect.fromLTRB(-38, -94, 32, -3), 7, 7), _b(Renk.deniz))
        ..drawRect(const Rect.fromLTRB(-30, -94, -22, -3), _b(const Color(0xFF0E7F96)));
      final y = Path();
      for (var i = 0; i < 10; i++) {
        final p = const Offset(6, -56) + kutup(i * pi / 5, i.isEven ? 19 : 10);
        i == 0 ? y.moveTo(p.dx, p.dy) : y.lineTo(p.dx, p.dy);
      }
      c
        ..drawPath(y..close(), _b(Renk.gunes))
        ..drawLine(const Offset(-10, -24), const Offset(22, -24), _cizgi(Colors.white, 5))
        ..drawLine(const Offset(-4, -14), const Offset(16, -14), _cizgi(Renk.denizAcik, 4));
    default:
      c
        ..translate(0, -42)
        ..rotate(donus)
        ..save()
        ..clipPath(Path()..addOval(Rect.fromCircle(center: Offset.zero, radius: 42)));
      for (var i = 0; i < 6; i++) {
        c.drawPath(
          Path()
            ..moveTo(0, 0)
            ..arcTo(Rect.fromCircle(center: Offset.zero, radius: 44), i * pi / 3, pi / 3, false)
            ..close(),
          _b(const [Renk.nar, Colors.white, Renk.gunes, Colors.white, Renk.deniz, Colors.white][i]),
        );
      }
      c
        ..restore()
        ..drawCircle(Offset.zero, 9, _b(Colors.white))
        ..rotate(-donus)
        ..drawPath(_topGolge, _golge)
        ..drawArc(Rect.fromCircle(center: Offset.zero, radius: 32), pi * 1.1, pi * .25, false, _cizgi(Colors.white.withValues(alpha: .8), 6));
  }
  c.restore();
}

/// Kese kâğıdının önü; ürün bunun arkasından görünür
void keseCiz(Canvas c, double b, {required bool on}) {
  c
    ..save()
    ..scale(b / 100);
  if (!on) {
    c.drawRect(const Rect.fromLTRB(-38, -74, 38, -40), _b(const Color(0xFFB98A55)));
  } else {
    final k = Path()..moveTo(-40, -66);
    for (var i = 0; i < 8; i++) {
      k.lineTo(-35.0 + i * 10, i.isEven ? -72 : -66);
    }
    k
      ..lineTo(40, -68)
      ..lineTo(36, 0)
      ..lineTo(-36, 0)
      ..close();
    c
      ..drawPath(k, _b(const Color(0xFFE9C08A)))
      ..drawPath(Path()
        ..moveTo(22, -69)
        ..lineTo(40, -68)
        ..lineTo(36, 0)
        ..lineTo(18, 0)
        ..close(), _b(const Color(0xFFD3A368)))
      ..drawCircle(const Offset(-5, -34), 12, _cizgi(const Color(0xFFA65A1C), 8));
    for (var i = 0; i < 7; i++) {
      c.drawCircle(const Offset(-5, -34) + kutup(i * .9, 12), 1.5, _b(const Color(0xFFFFF0C2)));
    }
  }
  c.restore();
}
