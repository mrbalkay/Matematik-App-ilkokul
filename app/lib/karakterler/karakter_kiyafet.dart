// Kıyafetler: onaylanan çizimlerdeki ölçülerle. Şapkalar başla, atkı ve giysi gövdeyle birlikte döner.

import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../cekirdek/tema.dart';
import 'karakter.dart';
import 'karakter_cizim.dart';

final _kasifTepe = Path()
  ..moveTo(62, 46)
  ..relativeQuadraticBezierTo(4, -36, 38, -36)
  ..relativeQuadraticBezierTo(34, 0, 38, 36)
  ..close();
final _kasifGolge = Path.combine(PathOperation.difference, _kasifTepe, _kasifTepe.shift(const Offset(-15, -2)));
final _kasifKenar = Path()
  ..moveTo(44, 46)
  ..relativeQuadraticBezierTo(56, -20, 112, 0)
  ..relativeQuadraticBezierTo(6, 10, -4, 10)
  ..relativeQuadraticBezierTo(-52, -16, -104, 0)
  ..relativeQuadraticBezierTo(-10, 0, -4, -10)
  ..close();

final _kondTepe = Path()
  ..moveTo(58, 40)
  ..relativeQuadraticBezierTo(42, -44, 84, 0)
  ..relativeLineTo(0, 8)
  ..relativeQuadraticBezierTo(-42, -14, -84, 0)
  ..close();
final _kondSiper = Path()
  ..moveTo(52, 50)
  ..relativeQuadraticBezierTo(48, -20, 96, 0)
  ..relativeQuadraticBezierTo(-8, 10, -20, 8)
  ..relativeQuadraticBezierTo(-28, -7, -56, 0)
  ..relativeQuadraticBezierTo(-12, 2, -20, -8)
  ..close();
final _kondSerit = Path()
  ..moveTo(58, 38)
  ..relativeQuadraticBezierTo(42, -15, 84, 0)
  ..relativeLineTo(0, 6)
  ..relativeQuadraticBezierTo(-42, -14, -84, 0)
  ..close();

final _asciTepe = Path()
  ..moveTo(66, 46)
  ..relativeQuadraticBezierTo(-24, -10, -12, -30)
  ..relativeQuadraticBezierTo(10, -14, 26, -6)
  ..relativeQuadraticBezierTo(8, -16, 24, -14)
  ..relativeQuadraticBezierTo(18, -2, 22, 14)
  ..relativeQuadraticBezierTo(20, -4, 22, 12)
  ..relativeQuadraticBezierTo(2, 16, -14, 24)
  ..close();
final _asciGolge = Path.combine(PathOperation.difference, _asciTepe, _asciTepe.shift(const Offset(-13, -4)));
final _asciBant = Path()
  ..moveTo(66, 44)
  ..relativeQuadraticBezierTo(34, -12, 68, 0)
  ..relativeLineTo(0, 10)
  ..relativeQuadraticBezierTo(-34, -12, -68, 0)
  ..close();

final _tac = Path()
  ..moveTo(66, 44)
  ..relativeLineTo(-6, -36)
  ..relativeLineTo(22, 16)
  ..relativeLineTo(18, -24)
  ..relativeLineTo(18, 24)
  ..relativeLineTo(22, -16)
  ..relativeLineTo(-6, 36)
  ..relativeQuadraticBezierTo(-34, -10, -68, 0)
  ..close();
final _tacBant = Path()
  ..moveTo(64, 34)
  ..relativeQuadraticBezierTo(36, -11, 72, 0)
  ..relativeLineTo(-2, 10)
  ..relativeQuadraticBezierTo(-34, -10, -68, 0)
  ..close();

void sapkaCiz(Canvas c, Kiyafet k, {required bool ayrinti}) {
  switch (k) {
    case Kiyafet.kasif:
      c
        ..drawPath(_kasifTepe, dolgu(Renk.yaprak))
        ..drawPath(_kasifGolge, dolgu(const Color(0xFF2C9C4E)))
        ..drawPath(_kasifKenar, dolgu(Renk.yaprakKoyu));
    case Kiyafet.konduktor:
      c
        ..drawPath(_kondTepe, dolgu(Renk.murekkep))
        ..drawPath(_kondSiper, dolgu(const Color(0xFF0F1A3D)))
        ..drawPath(_kondSerit, dolgu(Renk.gunes))
        ..drawCircle(const Offset(100, 26), 6, dolgu(Renk.gunes));
    case Kiyafet.asci:
      c
        ..drawPath(_asciTepe, dolgu(Colors.white))
        ..drawPath(_asciGolge, dolgu(const Color(0xFFE6EFF7)))
        ..drawPath(_asciBant, dolgu(const Color(0xFFD4E3F0)));
    case Kiyafet.kral:
      c
        ..drawPath(_tac, cizgi(Renk.gunes, 4))
        ..drawPath(_tac, dolgu(Renk.gunes))
        ..drawPath(_tacBant, dolgu(const Color(0xFFE8A400)))
        ..drawCircle(const Offset(100, 20), 5, dolgu(Renk.nar));
      if (ayrinti) {
        c
          ..drawCircle(const Offset(78, 35), 2.8, dolgu(Colors.white))
          ..drawCircle(const Offset(122, 35), 2.8, dolgu(Colors.white));
      }
    case _:
      break;
  }
}

final _atkiUc = Path()
  ..moveTo(0, 0)
  ..lineTo(20, -5)
  ..lineTo(28, 35)
  ..lineTo(8, 39)
  ..close();
final _atkiBoyun = Path()
  ..moveTo(58, 142)
  ..relativeQuadraticBezierTo(42, 24, 84, 0)
  ..relativeQuadraticBezierTo(6, 7, 4, 15)
  ..relativeQuadraticBezierTo(-46, 25, -92, 0)
  ..relativeQuadraticBezierTo(-2, -8, 4, -15)
  ..close();

/// [sal]: ucun sallanma açısı
void atkiCiz(Canvas c, double sal, {required double genis, required bool ayrinti}) {
  c.save();
  c.translate(100, 0);
  c.scale(genis, 1);
  c.translate(-100, 0);
  c.save();
  c.translate(122, 156);
  c.rotate(sal.clamp(-.9, .9));
  c.drawPath(_atkiUc, dolgu(const Color(0xFFCF3A27)));
  if (ayrinti) {
    final b = cizgi(const Color(0xFFFFC9BD), 3.4);
    c
      ..drawLine(const Offset(7.5, 22), const Offset(23, 19), b)
      ..drawLine(const Offset(8.8, 29), const Offset(24.4, 26), b);
  }
  c.restore();
  c.drawPath(_atkiBoyun, dolgu(Renk.nar));
  c.restore();
}

/// Kaskın oturduğu halka
void uzayYakasi(Canvas c) => c.drawOval(const Rect.fromLTRB(60, 138, 140, 166), dolgu(const Color(0xFFE6EFF7)));

void uzayGogsu(Canvas c, {required bool ayrinti}) {
  if (!ayrinti) return;
  c
    ..drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(84, 172, 30, 18), const Radius.circular(6)), dolgu(const Color(0xFFF4F7FB)))
    ..drawCircle(const Offset(92, 181), 3.4, dolgu(Renk.nar))
    ..drawCircle(const Offset(101, 181), 3.4, dolgu(Renk.gunes))
    ..drawCircle(const Offset(109, 181), 2.4, dolgu(Renk.yaprak));
}

/// Kask camının ortası ve yarıçapı
const camM = Offset(100, 86), camR = 82.0;

void camBaslik(Canvas c) {
  c
    ..drawCircle(camM, camR, dolgu(const Color(0x33BFF0FF)))
    ..drawCircle(camM, camR, cizgi(Colors.white, 8))
    ..drawArc(Rect.fromCircle(center: camM, radius: 69), pi * 1.14, pi * .2, false, cizgi(Colors.white, 8))
    ..drawArc(Rect.fromCircle(center: camM, radius: 69), pi * 1.4, .01, false, cizgi(Colors.white, 8));
}
