// Durakların çizimi: dört dünyanın zemini (ada, istasyon, gezegen, bina) ve oyun türüne özgü süsler.

import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../cekirdek/mufredat.dart';
import '../cekirdek/tema.dart';
import 'harita_cizim.dart';

const _ustRenk = [
  [(Renk.yaprak, Renk.yaprakKoyu), (Color(0xFFF7B733), Color(0xFFE59A15)), (Color(0xFF6CCB7B), Color(0xFF45A95A)), (Color(0xFFFF9C8B), Color(0xFFE87B69)), (Color(0xFFF7B733), Color(0xFFE59A15)), (Renk.yaprak, Renk.yaprakKoyu)],
  [(Color(0xFFFFE2A0), Color(0xFFF2CC7C)), (Color(0xFFBFF0FF), Color(0xFF9ADCF0)), (Color(0xFFFFD0C7), Color(0xFFF3B3A7)), (Color(0xFFFFE2A0), Color(0xFFF2CC7C)), (Color(0xFFD9D2FF), Color(0xFFBFB5F5)), (Color(0xFFFFD0C7), Color(0xFFF3B3A7))],
  [(Color(0xFF2A9FE8), Color(0xFF1579B8)), (Color(0xFFFF9A3D), Color(0xFFD96F17)), (Color(0xFF35B05A), Color(0xFF268645)), (Color(0xFFF2503B), Color(0xFFC93A27)), (Color(0xFFFFC928), Color(0xFFD99A00)), (Color(0xFF17A9C4), Color(0xFF0F7F95))],
  [(Renk.yaprak, Renk.yaprakKoyu), (Color(0xFFFFC928), Color(0xFFE59A15)), (Color(0xFF7FDCEB), Color(0xFF4CC6DA)), (Color(0xFFA99CF0), Color(0xFF8577DB)), (Renk.yaprak, Renk.yaprakKoyu), (Color(0xFFFFC928), Color(0xFFE59A15))],
];

/// [acilma] 0: kilitli, 1: açık. Merkez durağın zemin ortasıdır.
void durakCiz(Canvas c, {required Ada ada, required int sira, required double t, required double tepki, required double acilma}) {
  var (ust, koyu) = _ustRenk[ada.sinif - 1][sira % 6];
  if (acilma < 1) {
    final solgun = switch (ada.sinif) {
      1 => const Color(0xFFA5D8BE),
      2 => const Color(0xFFE3E9DC),
      3 => const Color(0xFF7C70D4),
      _ => const Color(0xFFF0CFC5),
    };
    final pay = ada.sinif == 3 ? .68 : .84;
    ust = Color.lerp(Color.lerp(ust, solgun, pay), ust, acilma)!;
    koyu = Color.lerp(Color.lerp(koyu, Color.lerp(solgun, Renk.murekkep, .16), pay), koyu, acilma)!;
  }
  final k = .07 * sal(tepki);
  c.esnek(k, () {
    switch (ada.sinif) {
      case 1:
        _adaZemin(c, ust, koyu, t + sira);
        _sus(c, ada, t + sira * 1.3, tepki);
      case 2:
        _istasyon(c, ust, koyu);
        _sus(c, ada, t + sira * 1.3, tepki);
      case 3:
        _gezegen(c, ust, koyu, sira, t + 10 * yumusak(oran(tepki, 1.6)));
        // Süs gezegenin eğimine uyar
        c.grup(() => c.grup(() => _sus(c, ada, t + sira * 1.3, tepki), y: -42 - 12, x: 38), y: 12, a: -.5);
        if (sira.isOdd) _halkaOn(c);
      default:
        _bina(c, ust, koyu, sira, t, tepki);
        _sus(c, ada, t + sira * 1.3, tepki);
    }
  }, dip: 20);
}

void _adaZemin(Canvas c, Color ust, Color koyu, double t) {
  const r = 88.0;
  final h = 1 + .03 * sin(t * 1.5);
  c
    ..ov(0, r * .192, r * 1.2 * h, r * .52 * h, const Color(0x59FFFFFF))
    ..y('M-88 0v16a88 32.700 0 0 0 176 0v-16z', const Color(0xFFE3A95A))
    ..ov(0, 0, r, r * .372, const Color(0xFFFFE2A0))
    ..ov(0, -r * .06, r * .84, r * .288, ust)
    ..y('M17.600-30.100a73.900 25.300 0 0 1-17.600 50.200 88 26.400 0 0 0 17.600-50.200z', koyu);
}

void _istasyon(Canvas c, Color ust, Color koyu) {
  c
    ..ov(0, 22, 102, 27, const Color(0x381C2B5A))
    ..kutu(-90, -14, 180, 50, 25, const Color(0xFFB9503F))
    ..kutu(-90, -18, 180, 42, 21, const Color(0xFFE77A6B));
  for (var i = 0; i < 6; i++) {
    c.kutu(-70 + i * 26, 25, 15, 6, 3, const Color(0xFFD9695A));
  }
  c
    ..kutu(-90, -24, 180, 42, 21, Colors.white)
    ..kutu(-84, -20, 168, 33, 16.5, ust)
    ..y('M62-20h5.500a16.500 16.500 0 0 1 0 33h-40q34-10 34.500-33z', koyu);
}

void _gezegen(Canvas c, Color ust, Color koyu, int i, double t) {
  const r = 54.0;
  if (i.isOdd) c.grup(() => c.drawPath(yol('M-82 0a82 15 0 0 1 164 0'), kalem(const Color(0xFFFFE08A), 7)), y: 14, a: -.16);
  c
    ..da(0, 12, r + 7, const Color(0x1FFFFFFF))
    ..da(0, 12, r, ust)
    ..save()
    ..clipPath(yol('M-54 12a54 54 0 1 0 108 0a54 54 0 1 0-108 0z'));
  // Kraterler yüzeyde dönerek kayar
  for (var k = 0; k < 5; k++) {
    final a = ((t * .22 + k * .41) % 2) - 1, x = a * 66, y = 12 + const <double>[-22.0, 10, 30, -4, 20][k];
    final kk = sqrt(max(0.0, 1 - a * a));
    c.ov(x, y, const <double>[9.0, 12, 8, 7, 10][k] * kk, const <double>[7.0, 9, 6, 6, 7][k], koyu);
  }
  c
    ..restore()
    ..y('M22-37.300a54 54 0 0 1-49 96 62 62 0 0 0 49-96z', koyu.withValues(alpha: .55));
}

void _halkaOn(Canvas c) => c.grup(() => c.drawPath(yol('M-82 0a82 15 0 0 0 164 0'), kalem(const Color(0xFFFFC928), 8)), y: 14, a: -.16);

void _bina(Canvas c, Color ust, Color koyu, int i, double t, double tepki) {
  final boy = const <double>[100.0, 106, 100, 108, 102, 106][i % 6];
  c
    ..kutu(-86, boy - 3, 172, 13, 6.5, const Color(0xFFE59A15))
    ..kutu(-86, boy - 6, 172, 11, 5.5, Renk.gunes)
    ..da(-74, boy - 10, 9, Renk.yaprak)
    ..da(74, boy - 9, 8, Renk.yaprakKoyu)
    ..kutu(-66, 0, 132, boy, 6, Renk.murekkep)
    ..kutu(28, 0, 38, boy, 6, const Color(0xFF141F45));
  for (var y = 0; y < 3; y++) {
    for (var x = 0; x < 4; x++) {
      final no = y * 4 + x;
      final yanik = tepki >= 0 ? ((tepki * 9).floor() + no).isEven : sin(t * .7 + no * 2.3 + i) > -.55;
      c.kutu(-53 + x * 30, 20 + y * 27, 16, 17, 4, yanik ? Renk.gunes : const Color(0xFF3A4A80));
    }
  }
  // Çatı bahçesi
  c
    ..kutu(-80, -12, 160, 22, 10, Colors.white)
    ..kutu(-80, -2, 160, 12, 8, Renk.golge)
    ..kutu(-74, -20, 148, 20, 10, ust)
    ..y('M50-20h14a10 10 0 0 1 0 20h-34q18-6 20-20z', koyu);
}

// --- Oyun türü süsleri: durağın sol yanında durur (karaktere sağda yer kalır), zemin y=0

void _sus(Canvas c, Ada a, double t, double y) {
  final s = .05 * sin(t * 1.6) + .22 * sal(y);
  switch (a.oyun) {
    case OyunTuru.meyve:
      c.grup(() => agac(c, s, elma: true), x: -50, y: 2, sx: 1.05);
      c.grup(() => agac(c, -s * .8), x: 64, y: -6, sx: .62);
      c.grup(() => elmaCiz(c), x: -20, y: -2 + zipla(y, 16), sx: .55, a: s);
      c.grup(() => elmaCiz(c), x: -38, y: 6 + zipla(y - .12, 22), sx: .46, a: -s);
    case OyunTuru.balon:
      if (a.konu == Konu.cikarma) {
        _balon(c, -56, -50, -40, 4, const Color(0xFF2A9FE8), s);
        _balon(c, -26, -46, -38, 4, Renk.gunes, -s);
        // Biri uçup gider, yenisi gelir
        final u = (t * .16) % 1;
        if (u < .8) _balon(c, -42 + 7 * sin(t * 2), -62 - 66 * u, null, 0, Renk.nar, s, sol: u < .1 ? u * 10 : (u > .68 ? (.8 - u) / .12 : 1));
      } else {
        _balon(c, -60, -48, -42, 4, Renk.nar, s);
        _balon(c, -24, -46, -40, 4, const Color(0xFF2A9FE8), -s * .9);
        _balon(c, -42, -68, -41, 4, Renk.gece, s * .7);
      }
      c.kutu(-52, -2, 22, 9, 4, const Color(0xFFA8612F));
    case OyunTuru.tren:
      final x = 7 * sin(t * .9) + 16 * tepe(y, 1.2);
      c
        ..cizgi(-80, 5, 6, 5, const Color(0xFF7A4420), 4)
        ..grup(
          () {
            for (var i = 0; i < 3; i++) {
              final u = (t * .5 + i / 3) % 1;
              c.da(12 - u * 16, -66 - u * 26, 3 + u * 6, Colors.white.withValues(alpha: .9 * (1 - u)));
            }
            lokomotif(c, x * .16);
          },
          x: -40 + x,
          y: 4 - (sin(t * 11) > .6 ? .8 : 0),
          sx: .84,
        );
    case OyunTuru.pizza:
      c
        ..kutu(-46, -16, 8, 20, 3, const Color(0xFFA8612F))
        ..grup(
          () {
            c
              ..da(0, 0, 31, Colors.white)
              ..da(0, 0, 27, const Color(0xFFD98B3A))
              ..da(0, 0, 23, const Color(0xFFFFD45E));
            for (final p in const [Offset(-11, -8), Offset(-9, 11), Offset(11, 9)]) {
              c.da(p.dx, p.dy, 4.6, Renk.nar);
            }
            c
              ..y('M-2-15q5-2 7 4-5 2-7-4zM1 5q5-1 6 3-5 2-6-3z', Renk.yaprak)
              // Ayrılan dilim
              ..y('M0 0V-28A28 28 0 0 1 28 0z', Colors.white)
              ..grup(
                () {
                  c
                    ..y('M0 0V-27A27 27 0 0 1 27 0z', const Color(0xFFD98B3A))
                    ..y('M0 0V-22A22 22 0 0 1 22 0z', const Color(0xFFFFD45E))
                    ..da(9, -10, 4.6, Renk.nar);
                },
                x: 3 + 2 * sin(t * 2) + 9 * tepe(y, .9),
                y: -3 - 2 * sin(t * 2) - 9 * tepe(y, .9),
              );
          },
          x: -42,
          y: -40,
          a: s * .7,
        );
    case OyunTuru.dukkan:
      c
        ..kutu(-72, -52, 5, 54, 2, const Color(0xFFA8612F))
        ..kutu(-21, -52, 5, 54, 2, const Color(0xFFA8612F))
        ..kutu(-74, -22, 60, 26, 6, const Color(0xFFF2AE5F))
        ..kutu(-74, -24, 60, 8, 4, const Color(0xFFA8612F));
      for (var i = 0; i < 2; i++) {
        c.grup(
          () {
            c
              ..drawCircle(Offset.zero, 7, kalem(const Color(0xFFC4741F), 6))
              ..drawCircle(Offset.zero, 7, kalem(const Color(0xFFFFE2A0), 1.2));
          },
          x: -57 + i * 24,
          y: -33 + zipla(y - i * .1, 14),
          a: s * 2,
        );
      }
      for (var i = 0; i < 4; i++) {
        c.grup(() => c.y('M0 0h16.500v16a8.200 7 0 0 1-16.500 0z', i.isEven ? Renk.nar : Colors.white), x: -77 + i * 16.5, y: -66, sy: 1 + .07 * sin(t * 2 + i) + .2 * sal(y - i * .05));
      }
      c.kutu(-80, -71, 72, 8, 4, Renk.murekkep);
    case OyunTuru.tahterevalli:
      final e = .16 * sin(t * 1.1) + .3 * sal(y);
      c
        ..y('M-45-22h6l9 26h-24z', Renk.nar)
        ..grup(
          () {
            c
              ..kutu(-40, -4, 80, 7, 3.5, const Color(0xFFF2AE5F))
              ..kutu(-38, -27, 24, 22, 7, Renk.gunes)
              ..kutu(13, -24, 20, 19, 6, const Color(0xFF7FDCEB));
            yaziCiz(c, '9', 17, Renk.murekkep, const Offset(-26, -16));
            yaziCiz(c, '4', 15, Renk.murekkep, const Offset(23, -14.5));
          },
          x: -42,
          y: -22,
          a: e,
        );
    case OyunTuru.sekil:
      void yuz(double b) => c
        ..da(-5 * b, -2 * b, 2 * b, Renk.murekkep)
        ..da(5 * b, -2 * b, 2 * b, Renk.murekkep)
        ..hat('M-3 3q3 3 6 0', Renk.murekkep, 1.6);
      c
        ..grup(() {
          c.y('M0-22L22 14H-22z', Renk.nar);
          c.grup(() => yuz(1), y: 2);
        }, x: -62, y: -14 + zipla(y, 18), a: s)
        ..grup(() {
          c.kutu(-15, -15, 30, 30, 5, const Color(0xFF2A9FE8));
          yuz(1);
        }, x: -24, y: -13 + zipla(y - .12, 22), a: -s)
        ..grup(() {
          c.da(0, 0, 15, Renk.gunes);
          yuz(1);
        }, x: -42, y: -48 + 2 * sin(t * 2) + zipla(y - .24, 26), a: s);
    case OyunTuru.saat:
      c
        ..kutu(-60, -46, 36, 50, 4, const Color(0xFF8A6AD6))
        ..y('M-66-62L-42-86L-18-62z', const Color(0xFF4A3696))
        ..grup(
          () {
            c
              ..da(0, 0, 24, Renk.gunesKoyu)
              ..da(0, -1.5, 23, Renk.gunes)
              ..da(0, -1.5, 18.5, const Color(0xFFFFFDF4));
            for (var i = 0; i < 4; i++) {
              c.grup(() => c.da(0, -15, 1.5, Renk.murekkep), y: -1.5, a: i * pi / 2);
            }
            c
              ..grup(() => c.kutu(-1.7, -9, 3.4, 10, 1.7, Renk.nar), y: -1.5, a: t * .12)
              ..grup(() => c.kutu(-1.3, -14, 2.6, 15, 1.3, const Color(0xFF2A7FD6)), y: -1.5, a: t * 1.1 + 6 * tepe(y, 1.4))
              ..da(0, -1.5, 2.2, Renk.murekkep);
          },
          x: -42,
          y: -44,
          a: s * .5,
        );
    case OyunTuru.roket:
      final iki = a.konu == Konu.bolme;
      final k = 3 * sin(t * 1.9), h = 34 * tepe(y, 1.5);
      if (iki) {
        c
          ..grup(() => roketCiz(c, t, alev: .28 + h * .014), x: -62, y: -12 + k * .6 - h, sx: .58, a: -.06)
          ..grup(() => roketCiz(c, t + .4, alev: .28 + h * .014), x: -24, y: -12 - k * .6 - h * .8, sx: .58, a: .06);
      } else {
        c.grup(() => roketCiz(c, t, alev: .3 + h * .012), x: -42, y: -14 + k * .5 - h, sx: .8, a: -.04);
      }
      c
        ..kutu(-74, -4, 64, 9, 4, Renk.golge)
        ..da(-68, 0, 2, sin(t * 5) > 0 ? Renk.nar : const Color(0xFF8C97B5))
        ..da(-16, 0, 2, sin(t * 5) < 0 ? Renk.nar : const Color(0xFF8C97B5));
  }
}

void _balon(Canvas c, double x, double y, double? ipX, double ipY, Color renk, double s, {double sol = 1}) {
  final bx = x + s * 40;
  if (ipX != null) {
    c.drawPath(
      Path()
        ..moveTo(bx, y + 17)
        ..quadraticBezierTo(x - s * 20, (y + ipY) / 2, ipX, ipY),
      kalem(Renk.murekkep, 1.8),
    );
  }
  c.grup(
    () {
      c
        ..ov(0, 0, 13.5, 17, renk)
        ..y('M5-15.800q8.500 4 8.500 15.800 0 17-13.500 17-2 0-4-.8 15-8 9-32z', const Color(0x22000000))
        ..y('M-3 16l3-2 3 2v4h-6z', renk)
        ..ov(-5, -6, 2.6, 5, const Color(0x80FFFFFF));
      if (ipX == null) c.hat('M0 20q4 7 0 13t0 9', Renk.murekkep, 1.8);
    },
    x: bx,
    y: y,
    a: s * .8,
    sx: max(.01, sol),
  );
}
