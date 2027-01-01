// Dolap ekranının çizimleri: ayna, perdeler, askılar ve kıyafetler.

import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../cekirdek/tema.dart';
import '../karakterler/cikartma_cizim.dart';
import '../karakterler/karakter.dart';
import 'odul_cizim.dart';

final _dolu = Paint();
final _ince = Paint()
  ..style = PaintingStyle.stroke
  ..strokeCap = StrokeCap.round
  ..strokeJoin = StrokeJoin.round;

/// Durağan sahne: duvar, ışık huzmesi, ahşap zemin ve aynanın çerçevesi. [zemin]: karakterin bastığı yükseklik.
class SahneCizer extends CustomPainter {
  const SahneCizer({required this.ayna, required this.zemin});
  final Rect ayna;
  final double zemin;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    canvas.drawRect(Offset.zero & size, _dolu..color = const Color(0xFF6C5BD6));
    // Duvar kâğıdı
    _dolu.color = const Color(0xFF7766DF);
    for (var x = 0.0; x < w; x += 52) {
      canvas.drawRect(Rect.fromLTWH(x, 0, 26, h), _dolu);
    }
    canvas
      ..drawRect(Rect.fromLTRB(0, zemin - 16, w, h), _dolu..color = const Color(0xFFD98B3A))
      ..drawRect(Rect.fromLTRB(0, zemin - 16, w, zemin - 9), _dolu..color = const Color(0xFFF2AE5F))
      ..drawPath(
          Path()
            ..moveTo(w / 2 - 36, 0)
            ..lineTo(w / 2 + 36, 0)
            ..lineTo(w / 2 + ayna.width * .95, zemin + 4)
            ..lineTo(w / 2 - ayna.width * .95, zemin + 4)
            ..close(),
          _dolu..color = const Color(0x24FFF3CF));
    // Yuvarlak kaide
    final g = ayna.width * 1.28, m = Offset(w / 2, zemin);
    canvas
      ..drawOval(Rect.fromCenter(center: m.translate(0, 11), width: g, height: g * .17), _dolu..color = Renk.gunesKoyu)
      ..drawOval(Rect.fromCenter(center: m, width: g, height: g * .17), _dolu..color = Renk.gunes)
      ..drawOval(Rect.fromCenter(center: m.translate(0, -1), width: g * .84, height: g * .125), _dolu..color = const Color(0xFFFFDD6E));
    // Ayna
    canvas
      ..drawOval(ayna.inflate(11).translate(0, 4), _dolu..color = Renk.gunesKoyu)
      ..drawOval(ayna.inflate(11), _dolu..color = Renk.gunes)
      ..drawOval(ayna, _dolu..color = const Color(0xFFA9E7F3));
    parlakYildiz(canvas, ayna.topCenter.translate(0, -12), 15, renk: const Color(0xFFFFE9A8), isik: false);
  }

  @override
  bool shouldRepaint(SahneCizer o) => o.ayna != ayna || o.zemin != zemin;
}

/// Aynada gezinen ışık ve üstteki göz kırpan ampuller
class SahneIsikCizer extends CustomPainter {
  SahneIsikCizer(this.bos, this.ayna) : super(repaint: bos);
  final Animation<double> bos;
  final Rect ayna;
  late final _kirp = Path()..addOval(ayna);

  @override
  void paint(Canvas canvas, Size size) {
    final x = ayna.left - ayna.width * .3 + ayna.width * 1.9 * ((bos.value * 2) % 1);
    canvas
      ..save()
      ..clipPath(_kirp);
    for (final (a, b) in const [(0.0, .16), (.23, .29)]) {
      canvas.drawPath(
          Path()
            ..moveTo(x + a * ayna.width, ayna.top)
            ..lineTo(x + b * ayna.width, ayna.top)
            ..lineTo(x + (b - .5) * ayna.width, ayna.bottom)
            ..lineTo(x + (a - .5) * ayna.width, ayna.bottom)
            ..close(),
          _dolu..color = const Color(0x80FFFFFF));
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(SahneIsikCizer o) => o.ayna != ayna;
}

/// Kırmızı perdeler. [kapali] 0: kenarda toplu, 1: sahneyi örter.
class PerdeCizer extends CustomPainter {
  PerdeCizer({required this.kapali, required this.bos, required this.ust, required this.alt}) : super(repaint: Listenable.merge([kapali, bos]));
  final Animation<double> kapali, bos;

  /// Üst saçağın ve perde eteğinin yüksekliği
  final double ust, alt;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, u = bos.value * 2 * pi, t = kapali.value, k = t < .5 ? yum(t, 0, .44) : 1 - yum(t, .56, 1);
    final en = w * (.1 + .42 * k);
    for (final yon in const [1.0, -1.0]) {
      canvas
        ..save()
        ..translate(yon > 0 ? 0 : w, 0)
        ..scale(yon, 1);
      const n = 5;
      // Kıvrımlar: her biri kendi hızında hafifçe salınır
      for (var i = n - 1; i >= 0; i--) {
        final d = en / n, s = 3 * sin(u * 4 + i * .9 + yon) + 10 * k * (1 - k) * sin(i * 2 + t * 20), x = d * i;
        final p = Path()
          ..moveTo(x - 1, 0)
          ..lineTo(x + d * 1.15, 0)
          ..quadraticBezierTo(x + d * 1.1, alt * .5, x + d * 1.15 + s, alt - 6)
          ..quadraticBezierTo(x + d * .55 + s, alt + 8, x - 1 + s * .6, alt - 4)
          ..close();
        canvas.drawPath(p, _dolu..color = i.isEven ? Renk.nar : Renk.narKoyu);
      }
      canvas.restore();
    }
    // Saçak
    final n = (w / 64).round(), d = w / n;
    canvas.drawRect(Rect.fromLTWH(0, 0, w, ust), _dolu..color = Renk.nar);
    for (var i = 0; i < n; i++) {
      final r = Rect.fromLTRB(i * d, ust - d * .36 + 1.6 * sin(u * 4 + i), (i + 1) * d, ust + d * .36 + 1.6 * sin(u * 4 + i));
      canvas
        ..drawArc(r.inflate(2).translate(0, 3), 0, pi, true, _dolu..color = Renk.gunes)
        ..drawArc(r, 0, pi, true, _dolu..color = i.isEven ? Renk.nar : Renk.narKoyu);
    }
    canvas.drawRect(Rect.fromLTWH(0, ust - 7, w, 7), _dolu..color = Renk.gunes);
    for (var i = 0; i < n; i++) {
      final y = sin(u * 8 + i * pi) > 0;
      canvas.drawCircle(Offset((i + .5) * d, ust - 3.5), 6, _dolu..color = y ? const Color(0xFFFFF6D8) : const Color(0xFFFFB84D));
    }
  }

  @override
  bool shouldRepaint(PerdeCizer o) => o.ust != ust || o.alt != alt;
}

/// Askı ve üstündeki kıyafet: 100x100 birim, kanca üst ortada
class AskiCizer extends CustomPainter {
  const AskiCizer(this.k);
  final Kiyafet k;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 100);
    void d(String s, Color r, [double x = 0, double y = 0, double o = 1]) => canvas.drawPath(yol(s, x, y, o), _dolu..color = r);
    void c(String s, Color r, double w, [double x = 0, double y = 0, double o = 1]) => canvas.drawPath(
        yol(s, x, y, o),
        _ince
          ..color = r
          ..strokeWidth = w);
    c('M50 24v-6c0-5 7-5 7-11a7 7 0 0 0-14 0', const Color(0xFF8FA3BF), 4);
    c('M50 25L15 45q-4 4 2 4h66q6 0 2-4z', const Color(0xFFA8612F), 6);
    c('M50 24L16 43', const Color(0xFFD98B3A), 3);
    switch (k) {
      case Kiyafet.yok:
        break;
      case Kiyafet.atki:
        d('M52 31q13 0 14 12l3 36H51l-2-40z', Renk.narKoyu);
        d('M31 36q16-12 32-4-10 4-12 13l-4 47H29z', Renk.nar);
        d('M30 62h19l-1 8H29.500zM29 78h19l-1 8H29z', const Color(0xFFFFE9A8));
        d('M52 58h15l1 8H51z', Renk.gunes);
        c('M32 92v5M38 92v5M44 92v5M55 79v5M61 79v5M66 79v5', Renk.nar, 3);
      case Kiyafet.kasif:
        const x = -22.0, y = 39.0, o = .72;
        d('M62 44q4-34 38-34 34 0 38 34z', Renk.yaprak, x, y, o);
        d('M112 12q22 6 26 32H120q2-18-8-32z', const Color(0xFF2A9950), x, y, o);
        d('M44 46q56-20 112 0 6 10-4 10-52-16-104 0-10 0-4-10z', Renk.yaprakKoyu, x, y, o);
      case Kiyafet.konduktor:
        const x = -24.0, y = 42.0, o = .74;
        d('M58 40q42-44 84 0v8q-42-14-84 0z', Renk.murekkep, x, y, o);
        d('M52 50q48-20 96 0-8 10-20 8-28-7-56 0-12 2-20-8z', const Color(0xFF0F1A3D), x, y, o);
        d('M58 38q42-15 84 0v6q-42-14-84 0z', Renk.gunes, x, y, o);
        canvas.drawCircle(const Offset(50, 61), 5, _dolu..color = Renk.gunes);
      case Kiyafet.asci:
        const x = -24.0, y = 41.0, o = .74;
        d('M66 46q-24-10-12-30 10-14 26-6 8-16 24-14 18-2 22 14 20-4 22 12 2 16-14 24z', Colors.white, x, y, o);
        d('M128 11q18-3 20 11 2 16-14 24h-18q20-12 12-35z', const Color(0xFFDCE8F3), x, y, o);
        d('M66 46q34-12 68 0v12q-34-12-68 0z', const Color(0xFFC4D6E7), x, y, o);
      case Kiyafet.astronot:
        // Giysi, yakasındaki cam başlıkla birlikte asılır
        canvas
          ..save()
          ..translate(13, 30)
          ..scale(.74);
        d('M37 32h26l22 11-6 19-12-5 1 38H52V78h-4v17H32l1-38-12 5-6-19z', const Color(0xFFFF9A3D));
        d('M60 32h3l22 11-6 19-12-5 1 38H56q10-30 4-63z', const Color(0xFFE2761B));
        c('M21 59l-4-13M79 59l4-13M33 92h14M53 92h14', Colors.white, 4);
        d('M38 29q12 9 24 0l3 7q-15 11-30 0z', Colors.white);
        d('M40 50h20v15H40z', const Color(0xFFF1F6FB));
        canvas
          ..drawCircle(const Offset(45.5, 57.5), 3, _dolu..color = Renk.nar)
          ..drawCircle(const Offset(54, 57.5), 3, _dolu..color = Renk.deniz)
          ..restore()
          ..drawCircle(const Offset(50, 36), 19, _dolu..color = const Color(0x66BFF0FF));
        canvas.drawCircle(
            const Offset(50, 36),
            19,
            _ince
              ..color = Colors.white
              ..strokeWidth = 4);
        c('M37.500 32q3-7 9-8.500', Colors.white, 3);
      case Kiyafet.kral:
        const x = -42.0, y = 46.0, o = .92;
        d('M66 44l-6-36 22 16 18-24 18 24 22-16-6 36q-34-10-68 0z', Renk.gunes, x, y, o);
        d('M118 24l22-16-6 36q-8-3-17-4 4-8 1-16z', const Color(0xFFF2B000), x, y, o);
        d('M64 34q36-11 72 0l-2 10q-34-10-68 0z', const Color(0xFFE8A400), x, y, o);
        for (final (a, b, r, rr) in const [(100.0, 21.0, 5.5, Renk.nar), (78.0, 35.0, 3.5, Colors.white), (122.0, 35.0, 3.5, Colors.white)]) {
          canvas.drawCircle(Offset(x + a * o, y + b * o), r * o, _dolu..color = rr);
        }
    }
  }

  @override
  bool shouldRepaint(AskiCizer o) => o.k != k;
}

/// Ray ve iki ucundaki tutucular (durağan)
class RayCizer extends CustomPainter {
  const RayCizer(this.y);
  final double y;

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..drawRect(Rect.fromLTRB(0, y - 4, size.width, y + 6), _dolu..color = const Color(0xFF84481F))
      ..drawRect(Rect.fromLTRB(0, y - 4, size.width, y + 2), _dolu..color = const Color(0xFFB5743C));
  }

  @override
  bool shouldRepaint(RayCizer o) => o.y != y;
}

/// Satın alınca rozetten karaktere uçan yıldızlar
class OdemeCizer extends CustomPainter {
  OdemeCizer(this.t, this.bas, this.son) : super(repaint: t);
  final Animation<double> t;
  final Offset bas, son;

  @override
  void paint(Canvas canvas, Size size) {
    if (t.value <= 0 || t.value >= 1) return;
    for (var i = 0; i < 9; i++) {
      final v = (t.value - i * .045) / .6;
      if (v <= 0 || v >= 1) continue;
      final e = yum(v, 0, 1), yan = Offset((i % 3 - 1) * 44, (i % 2) * 30 - 40) * sin(pi * v);
      parlakYildiz(canvas, Offset.lerp(bas, son, e)! + yan, 9 + 7 * sin(pi * v), aci: v * 7 + i, renk: i.isEven ? Renk.gunes : const Color(0xFFFFE07A), isik: false);
    }
  }

  @override
  bool shouldRepaint(OdemeCizer o) => o.bas != bas || o.son != son;
}
