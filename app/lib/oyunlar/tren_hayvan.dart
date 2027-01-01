// Küçük yardımcı hayvanlar: vagon ve roket yolcuları (baş), çayırdaki koyun, inek ve koşan köpek.

import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../cekirdek/tema.dart';
import '../karakterler/karakter.dart';
import '../karakterler/kopek_renk.dart';
import 'tren_ortak.dart';

enum Hayvan { kedi, kopek, tavsan, penguen, ayi, civciv }

Hayvan hayvanOlarak(KarakterTuru t) => switch (t) {
      KarakterTuru.kedi => Hayvan.kedi,
      KarakterTuru.kopek => Hayvan.kopek,
      KarakterTuru.tavsan => Hayvan.tavsan,
      KarakterTuru.penguen => Hayvan.penguen,
    };

const _pembe = Color(0xFFFFA58F);

/// Yarıçapı yaklaşık [r] olan baş; merkezi [m]. [goz] 0 kapalı, 1 açık. [sallanma] kulak açısı.
/// [el] null değilse o açıda sallanan bir pati çizilir. [mutlu] ağzı açar.
void hayvanBasi(Canvas c, Hayvan h, Offset m, double r, {double goz = 1, double sallanma = 0, double? el, bool mutlu = false, bool sapka = false, double egim = 0}) {
  c
    ..save()
    ..translate(m.dx, m.dy)
    ..rotate(egim)
    ..scale(r);
  final (govde, koyu, kulak) = switch (h) {
    Hayvan.kedi => (const Color(0xFFFFFFFF), Renk.golge, Renk.turuncu),
    Hayvan.kopek => (KopekRenk.kurk, KopekRenk.golge, KopekRenk.kulakAcik),
    Hayvan.tavsan => (const Color(0xFFF4ECFF), const Color(0xFFD9CCEE), const Color(0xFFF4ECFF)),
    Hayvan.penguen => (const Color(0xFF33457F), const Color(0xFF1F2E61), const Color(0xFF33457F)),
    Hayvan.ayi => (const Color(0xFFB97443), const Color(0xFF955729), const Color(0xFFB97443)),
    Hayvan.civciv => (const Color(0xFFFFD84A), const Color(0xFFEDB41C), const Color(0xFFFFD84A)),
  };
  if (el != null) {
    for (final y in const [-1.0, 1.0]) {
      c
        ..save()
        ..translate(y * .72, .72)
        ..rotate(y * (.55 + (y > 0 ? el : el * .6)));
      c
        ..drawRRect(RRect.fromRectAndRadius(const Rect.fromLTRB(-.19, -.98, .19, .2), const Radius.circular(.19)), boya(y > 0 ? koyu : govde))
        ..drawCircle(const Offset(0, -.92), .24, boya(y > 0 ? koyu : govde))
        ..restore();
    }
  }
  // Kulaklar
  for (final y in const [-1.0, 1.0]) {
    c
      ..save()
      ..scale(y, 1);
    switch (h) {
      case Hayvan.kedi:
        c
          ..translate(.52, -.6)
          ..rotate(.28 + sallanma * .6)
          ..drawPath(_kediKulak, boya(y > 0 ? const Color(0xFFC96815) : kulak))
          ..drawPath(_kediKulakIc, boya(_pembe));
      case Hayvan.kopek:
        c
          ..translate(.66, -.58)
          ..rotate(-.32 - sallanma)
          ..drawRRect(RRect.fromRectAndRadius(const Rect.fromLTRB(-.1, -.14, .46, .98), const Radius.circular(.28)), boya(y > 0 ? KopekRenk.kulak : kulak));
      case Hayvan.tavsan:
        c
          // Şapka takınca kulaklar iki yanından çıkar
          ..translate(sapka ? .62 : .34, sapka ? -.5 : -.68)
          ..rotate((sapka ? .42 : .16) + sallanma * (sapka ? .5 : 1.2))
          ..drawRRect(RRect.fromRectAndRadius(const Rect.fromLTRB(-.22, -1.05, .22, .3), const Radius.circular(.22)), boya(y > 0 ? koyu : kulak))
          ..drawRRect(RRect.fromRectAndRadius(const Rect.fromLTRB(-.1, -.88, .1, .1), const Radius.circular(.1)), boya(_pembe));
      case Hayvan.ayi:
        c
          ..drawCircle(const Offset(.64, -.66), .32, boya(y > 0 ? koyu : kulak))
          ..drawCircle(const Offset(.64, -.66), .16, boya(const Color(0xFFF0C79B)));
      case Hayvan.penguen || Hayvan.civciv:
        break;
    }
    c.restore();
  }
  if (h == Hayvan.civciv) c.drawPath(_tepelik, cizgi(const Color(0xFFEDB41C), .14));
  const yuz = Rect.fromLTRB(-1, -.9, 1, .9);
  c
    ..drawOval(yuz, boya(govde))
    ..drawPath(_yuzGolge, boya(koyu));
  switch (h) {
    case Hayvan.kedi:
      c
        ..drawPath(_kediLeke, boya(Renk.turuncu))
        ..drawPath(_kediLekeKoyu, boya(const Color(0xFFC96815)));
    case Hayvan.kopek:
      c.drawPath(_kopekMaske, boya(KopekRenk.maske));
    case Hayvan.ayi:
      c.drawOval(const Rect.fromLTRB(-.46, .04, .46, .74), boya(const Color(0xFFFFF1DC)));
    case Hayvan.penguen:
      c
        ..drawOval(const Rect.fromLTRB(-.74, -.5, .04, .72), boya(Colors.white))
        ..drawOval(const Rect.fromLTRB(-.04, -.5, .74, .72), boya(Colors.white));
    default:
      break;
  }
  // Gözler
  final gr = goz.clamp(.0, 1.0);
  for (final (i, x) in const [-.38, .38].indexed) {
    if (gr < .25) {
      c.drawArc(Rect.fromCircle(center: Offset(x, -.06), radius: .15), pi * .1, pi * .8, false, cizgi(Renk.murekkep, .09));
      continue;
    }
    final renk = h == Hayvan.kedi ? (i == 0 ? const Color(0xFF2F9BE8) : const Color(0xFFE8A11F)) : (h == Hayvan.kopek ? KopekRenk.goz : Renk.murekkep);
    c
      ..save()
      ..translate(x, -.08)
      ..scale(1, gr);
    if (h == Hayvan.kedi || h == Hayvan.kopek) c.drawOval(const Rect.fromLTRB(-.24, -.27, .24, .27), boya(renk));
    c
      ..drawOval(h == Hayvan.kedi || h == Hayvan.kopek ? const Rect.fromLTRB(-.13, -.19, .13, .19) : const Rect.fromLTRB(-.16, -.21, .16, .21), boya(Renk.murekkep))
      ..drawCircle(const Offset(-.05, -.09), .07, boya(Colors.white))
      ..restore();
  }
  // Yanaklar, burun, ağız
  c
    ..drawCircle(const Offset(-.66, .28), .15, boya(_pembe))
    ..drawCircle(const Offset(.66, .28), .15, boya(_pembe));
  if (h == Hayvan.penguen || h == Hayvan.civciv) {
    if (mutlu) c.drawPath(_gagaAlt, boya(const Color(0xFFC96815)));
    c.drawPath(_gaga, boya(Renk.turuncu));
  } else {
    if (mutlu) {
      c.drawPath(_agizAcik, boya(const Color(0xFF8C2B2B)));
    } else {
      c.drawPath(_agiz, cizgi(h == Hayvan.kopek ? KopekRenk.agiz : Renk.murekkep, .08));
    }
    c.drawOval(const Rect.fromLTRB(-.14, .08, .14, .27), boya(h == Hayvan.kedi || h == Hayvan.tavsan ? Renk.nar : (h == Hayvan.kopek ? KopekRenk.burun : Renk.murekkep)));
  }
  if (sapka) {
    // Kulakların arasına sığar: karakter tanınsın
    c
      ..translate(0, -.62)
      ..scale(h == Hayvan.kedi || h == Hayvan.tavsan ? .56 : .74, .8)
      ..translate(0, .62)
      ..drawPath(_sapka, boya(Renk.murekkep))
      ..drawRRect(RRect.fromRectAndRadius(const Rect.fromLTRB(-.78, -.82, .78, -.6), const Radius.circular(.1)), boya(Renk.gunes))
      ..drawRRect(RRect.fromRectAndRadius(const Rect.fromLTRB(-.9, -.66, .9, -.48), const Radius.circular(.09)), boya(const Color(0xFF111B3F)));
  }
  c.restore();
}

final _kediKulak = Path()
  ..moveTo(-.34, .2)
  ..quadraticBezierTo(-.2, -.62, .1, -.66)
  ..quadraticBezierTo(.42, -.3, .44, .34)
  ..close();
final _kediKulakIc = Path()
  ..moveTo(-.12, .1)
  ..quadraticBezierTo(-.04, -.34, .1, -.38)
  ..quadraticBezierTo(.24, -.14, .26, .16)
  ..close();
final _kediLeke = Path()
  ..moveTo(-.86, -.46)
  ..quadraticBezierTo(-.52, -.94, -.14, -.89)
  ..quadraticBezierTo(-.2, -.42, -.56, -.36)
  ..quadraticBezierTo(-.74, -.34, -.86, -.46)
  ..close();
final _kediLekeKoyu = Path()
  ..moveTo(.86, -.46)
  ..quadraticBezierTo(.52, -.94, .14, -.89)
  ..quadraticBezierTo(.2, -.42, .56, -.36)
  ..quadraticBezierTo(.74, -.34, .86, -.46)
  ..close();
final _yuzGolge = Path()
  ..moveTo(.62, -.7)
  ..cubicTo(1.2, -.3, 1.2, .5, .5, .78)
  ..cubicTo(.2, .9, -.2, .9, -.4, .82)
  ..cubicTo(.5, .72, .98, .1, .62, -.7)
  ..close();
final _tepelik = Path()
  ..moveTo(0, -.85)
  ..quadraticBezierTo(-.02, -1.1, -.2, -1.18)
  ..moveTo(0, -.85)
  ..quadraticBezierTo(.06, -1.12, .24, -1.14);
/// Burnun üstünden başlayıp çeneye yayılan koyu maske
final _kopekMaske = Path()
  ..moveTo(0, -.16)
  ..cubicTo(.26, -.16, .58, .18, .58, .46)
  ..cubicTo(.58, .74, .3, .86, 0, .86)
  ..cubicTo(-.3, .86, -.58, .74, -.58, .46)
  ..cubicTo(-.58, .18, -.26, -.16, 0, -.16)
  ..close();
final _gaga = Path()
  ..moveTo(-.22, .1)
  ..quadraticBezierTo(0, -.02, .22, .1)
  ..quadraticBezierTo(.06, .36, 0, .36)
  ..quadraticBezierTo(-.06, .36, -.22, .1)
  ..close();
final _gagaAlt = Path()
  ..moveTo(-.16, .18)
  ..lineTo(.16, .18)
  ..quadraticBezierTo(.1, .56, 0, .56)
  ..quadraticBezierTo(-.1, .56, -.16, .18)
  ..close();
final _agiz = Path()
  ..moveTo(-.22, .36)
  ..quadraticBezierTo(-.12, .5, 0, .36)
  ..quadraticBezierTo(.12, .5, .22, .36);
final _agizAcik = Path()
  ..moveTo(-.25, .34)
  ..quadraticBezierTo(0, .42, .25, .34)
  ..quadraticBezierTo(.2, .74, 0, .74)
  ..quadraticBezierTo(-.2, .74, -.25, .34)
  ..close();
final _sapka = Path()
  ..moveTo(-.78, -.66)
  ..quadraticBezierTo(-1.02, -1.18, -.6, -1.24)
  ..quadraticBezierTo(0, -1.42, .6, -1.24)
  ..quadraticBezierTo(1.02, -1.18, .78, -.66)
  ..close();

/// Yandan görünen koyun; [m] ayakların bastığı nokta, yükseklik yaklaşık [b]
void koyunCiz(Canvas c, Offset m, double b, {double faz = 0, double adim = 0, double goz = 1, bool otlar = false}) {
  c
    ..save()
    ..translate(m.dx, m.dy)
    ..scale(b / 60);
  _bacaklar(c, const [-15, -7, 9, 17], 20, 5, const Color(0xFF3B3350), faz, adim);
  final n = sin(faz * .5) * .8;
  for (final (x, y, r) in const [(-16.0, -30.0, 12.0), (-4.0, -40.0, 13.0), (11.0, -38.0, 12.5), (19.0, -27.0, 11.0), (4.0, -24.0, 14.0), (-10.0, -22.0, 12.0)]) {
    c.drawCircle(Offset(x, y - n), r, boya(Colors.white));
  }
  c
    ..drawPath(_yunGolge, boya(const Color(0xFFDDE7F2)))
    ..translate(25, otlar ? -18 : -36)
    ..rotate(otlar ? .5 : sin(faz * .5) * .06);
  c
    ..drawOval(const Rect.fromLTRB(-15, -7, -4, 1), boya(const Color(0xFF3B3350)))
    ..drawRRect(RRect.fromRectAndRadius(const Rect.fromLTRB(-8, -11, 11, 11), const Radius.circular(9)), boya(const Color(0xFF524868)))
    ..drawCircle(const Offset(-4, -10), 6.5, boya(Colors.white))
    ..drawCircle(const Offset(4, -11), 6, boya(Colors.white));
  _kucukGoz(c, const Offset(3, -1), goz);
  c.restore();
}

final _yunGolge = Path()
  ..moveTo(-25, -24)
  ..quadraticBezierTo(0, -12, 28, -30)
  ..quadraticBezierTo(32, -14, 16, -14)
  ..quadraticBezierTo(4, -7, -8, -10)
  ..quadraticBezierTo(-24, -10, -25, -24)
  ..close();

void inekCiz(Canvas c, Offset m, double b, {double faz = 0, double adim = 0, double goz = 1, bool otlar = false}) {
  c
    ..save()
    ..translate(m.dx, m.dy)
    ..scale(-b / 66, b / 66);
  _bacaklar(c, const [-20, -11, 11, 20], 24, 6.5, const Color(0xFFE9DFD2), faz, adim, toynak: true);
  // Kuyruk
  c
    ..save()
    ..translate(-25, -42)
    ..rotate(.35 + sin(faz * .9) * .35)
    ..drawLine(Offset.zero, const Offset(-4, 20), cizgi(const Color(0xFFF7EFE6), 3.5))
    ..drawCircle(const Offset(-4, 22), 4, boya(const Color(0xFF5B3A2A)))
    ..restore();
  c
    ..drawOval(const Rect.fromLTRB(4, -22, 18, -12), boya(const Color(0xFFFFB3A6)))
    ..drawRRect(RRect.fromRectAndRadius(const Rect.fromLTRB(-28, -48, 27, -17), const Radius.circular(14)), boya(const Color(0xFFFFFAF2)))
    ..drawPath(_inekGolge, boya(const Color(0xFFE9DFD2)))
    ..drawOval(const Rect.fromLTRB(-20, -47, -3, -30), boya(const Color(0xFF6E4630)))
    ..drawOval(const Rect.fromLTRB(4, -36, 17, -24), boya(const Color(0xFF6E4630)))
    ..translate(30, otlar ? -26 : -48)
    ..rotate(otlar ? .55 : sin(faz * .5) * .05);
  c
    ..drawPath(_boynuz, cizgi(const Color(0xFFF2D9A0), 4))
    ..drawOval(const Rect.fromLTRB(-20, -9, -7, -1), boya(const Color(0xFF6E4630)))
    ..drawRRect(RRect.fromRectAndRadius(const Rect.fromLTRB(-10, -13, 13, 12), const Radius.circular(10)), boya(const Color(0xFFFFFAF2)))
    ..drawRRect(RRect.fromRectAndRadius(const Rect.fromLTRB(-3, 2, 17, 15), const Radius.circular(6.5)), boya(const Color(0xFFFFB3A6)))
    ..drawCircle(const Offset(11, 8), 1.6, boya(const Color(0xFFC96F62)));
  _kucukGoz(c, const Offset(3, -4), goz);
  c.restore();
}

final _boynuz = Path()
  ..moveTo(-5, -11)
  ..quadraticBezierTo(-10, -17, -5, -21)
  ..moveTo(6, -12)
  ..quadraticBezierTo(11, -17, 7, -21);
final _inekGolge = Path()
  ..moveTo(-28, -32)
  ..quadraticBezierTo(0, -22, 27, -32)
  ..lineTo(27, -30)
  ..quadraticBezierTo(27, -17, 13, -17)
  ..lineTo(-14, -17)
  ..quadraticBezierTo(-28, -17, -28, -32)
  ..close();

/// Sağa bakan köpek. [kosu] 0 oturur, 1 koşar
void kopekCiz(Canvas c, Offset m, double b, {double faz = 0, double kosu = 0, double goz = 1, double kuyruk = 0, bool dil = true}) {
  const ana = KopekRenk.kurk, koyu = KopekRenk.golge, kulak = KopekRenk.kulak;
  c
    ..save()
    ..translate(m.dx, m.dy)
    ..scale(b / 62);
  if (kosu > .5) {
    final z = sin(faz);
    c
      ..translate(0, -3 - 3 * z.abs())
      ..rotate(-.05 + .07 * z);
    for (final (x, k) in const [(-15.0, 0.0), (15.0, .5), (-11.0, 1.0), (19.0, 1.5)]) {
      final a = sin(faz + k) * .95;
      c
        ..save()
        ..translate(x, -18)
        ..rotate(a)
        ..drawLine(Offset.zero, const Offset(0, 15), cizgi(k < .8 ? koyu : ana, 7))
        ..restore();
    }
    c
      ..save()
      ..translate(-22, -28)
      ..rotate(-.9 + sin(faz * 1.3) * .35)
      ..drawLine(Offset.zero, const Offset(-15, 0), cizgi(koyu, 6))
      ..restore();
    c
      ..drawRRect(RRect.fromRectAndRadius(const Rect.fromLTRB(-25, -35, 25, -13), const Radius.circular(11)), boya(ana))
      ..drawRRect(RRect.fromRectAndCorners(const Rect.fromLTRB(-25, -23, 25, -13), bottomLeft: const Radius.circular(10), bottomRight: const Radius.circular(10)), boya(koyu))
      ..translate(25, -40);
  } else {
    c
      ..save()
      ..translate(-13, -7)
      ..rotate(.45 + sin(kuyruk) * .5)
      ..drawLine(Offset.zero, const Offset(-15, -5), cizgi(koyu, 6.5))
      ..restore();
    c
      ..drawPath(_oturan, boya(ana))
      ..drawPath(_oturanGolge, boya(koyu))
      ..drawLine(const Offset(9, -18), const Offset(10, -4), cizgi(ana, 7.5))
      ..drawLine(const Offset(10, -3.5), const Offset(14, -3.5), cizgi(ana, 7))
      ..translate(7, -40 - sin(faz * .5) * .7);
  }
  c
    ..drawRRect(RRect.fromRectAndRadius(const Rect.fromLTRB(-13, 9, 9, 15), const Radius.circular(3)), boya(Renk.nar))
    ..drawOval(const Rect.fromLTRB(-16, -14, 15, 13), boya(ana))
    ..drawRRect(RRect.fromRectAndRadius(const Rect.fromLTRB(2, -3, 23, 11), const Radius.circular(7)), boya(KopekRenk.maske));
  if (dil) c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTRB(9, 8, 16, 17 + sin(faz * 1.6) * 1.5), const Radius.circular(3.5)), boya(Renk.nar));
  c.drawOval(const Rect.fromLTRB(17, -5, 25, 2), boya(KopekRenk.burun));
  _kucukGoz(c, const Offset(4, -5), goz);
  c
    ..translate(-9, -9)
    ..rotate(kosu > .5 ? .7 + sin(faz) * .35 : .12 + sin(faz * .5) * .05)
    ..drawRRect(RRect.fromRectAndRadius(const Rect.fromLTRB(-6, -3, 5, 21), const Radius.circular(5.5)), boya(kulak))
    ..restore();
}

final _oturan = Path()
  ..moveTo(-3, -36)
  ..cubicTo(-24, -24, -24, 0, -12, 0)
  ..lineTo(10, 0)
  ..quadraticBezierTo(18, -18, 12, -36)
  ..close();
final _oturanGolge = Path()
  ..moveTo(-18, -12)
  ..quadraticBezierTo(-21, 0, -12, 0)
  ..lineTo(5, 0)
  ..quadraticBezierTo(5, -14, -6, -14)
  ..quadraticBezierTo(-14, -14, -18, -12)
  ..close();

void _bacaklar(Canvas c, List<double> x, double boy, double kalin, Color renk, double faz, double adim, {bool toynak = false}) {
  for (final (i, b) in x.indexed) {
    final a = adim == 0 ? 0.0 : sin(faz + i * pi * .9) * .5 * adim;
    c
      ..save()
      ..translate(b, -boy)
      ..rotate(a)
      ..drawLine(Offset.zero, Offset(0, boy - kalin / 2), cizgi(renk, kalin));
    if (toynak) c.drawLine(Offset(0, boy - 4), Offset(0, boy - kalin / 2), cizgi(const Color(0xFF5B3A2A), kalin));
    c.restore();
  }
}

void _kucukGoz(Canvas c, Offset m, double acik) {
  if (acik < .3) {
    c.drawLine(m + const Offset(-3, 1), m + const Offset(3, 1), cizgi(Renk.murekkep, 1.8));
    return;
  }
  c
    ..drawOval(Rect.fromCenter(center: m, width: 7, height: 8 * acik), boya(Colors.white))
    ..drawOval(Rect.fromCenter(center: m + const Offset(.8, .2), width: 4.4, height: 5.4 * acik), boya(Renk.murekkep));
}

/// Göz kırpma: [tohum] her hayvana ayrı ritim verir
double gozKirp(double t, double tohum) {
  final d = (t + tohum * 1.7) % (3.1 + tohum % 1.3);
  return d < .16 ? (d / .08 - 1).abs() : 1;
}

/// İşaret eden beyaz eldiven: "buraya dokun". [m] parmak ucu
void elCiz(Canvas c, Offset m, double b, double basis) {
  c
    ..save()
    ..translate(m.dx, m.dy)
    ..rotate(-.35)
    ..scale(b / 40 * (1 - .1 * basis))
    ..translate(0, 6 * (1 - basis));
  if (basis > .6) c.drawCircle(Offset.zero, 13 * basis, cizgi(const Color(0xB3FFFFFF), 3));
  c
    ..drawPath(_el, cizgi(Renk.murekkep, 5))
    ..drawPath(_el, boya(Colors.white))
    ..drawPath(_elGolge, boya(Renk.golge))
    ..drawRRect(RRect.fromRectAndRadius(const Rect.fromLTRB(-9, 40, 17, 49), const Radius.circular(4)), boya(Renk.nar))
    ..restore();
}

final _el = Path()
  ..addRRect(RRect.fromRectAndCorners(const Rect.fromLTRB(-5, 0, 5, 26), topLeft: const Radius.circular(5), topRight: const Radius.circular(5)))
  ..addRRect(RRect.fromRectAndRadius(const Rect.fromLTRB(-8, 16, 18, 42), const Radius.circular(10)))
  ..addRRect(RRect.fromRectAndRadius(const Rect.fromLTRB(-15, 19, -4, 33), const Radius.circular(5.5)));
final _elGolge = Path()
  ..moveTo(18, 24)
  ..lineTo(18, 34)
  ..quadraticBezierTo(18, 42, 10, 42)
  ..lineTo(0, 42)
  ..quadraticBezierTo(13, 38, 13, 24)
  ..close();
