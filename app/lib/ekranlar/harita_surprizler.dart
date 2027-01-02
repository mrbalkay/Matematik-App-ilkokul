// Haritada yaşayan ve dokununca tepki veren canlılar ile nesneler. Her çizim (0,0) çevresinde, ~90 birimdir.
// t: ortam saati (donmuş hâli t=10), y: dokunmadan beri geçen süre ya da -1.

import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../cekirdek/ses.dart';
import '../cekirdek/tema.dart';
import '../karakterler/kopek_renk.dart';
import 'harita_cizim.dart';
import 'harita_motor.dart';

List<Surpriz> surprizlerKur(Yerlesim y) => switch (y.sinif) {
  1 => _deniz(y),
  2 => _vadi(y),
  3 => _uzay(y),
  _ => _sehir(y),
};

/// Ön plandaki şeritte soldan sağa sürekli geçen araç
Offset Function(double) _gecen(Yerlesim y, double boy, double hiz, double yAlt) =>
    (t) => Offset(((t - 10) * hiz + y.w * .5 + boy) % (y.w + boy * 2) - boy, y.h - yAlt);

// ---------------------------------------------------------------- 1: deniz

List<Surpriz> _deniz(Yerlesim y) => [
  Surpriz('Kaptan köpeğin teknesi', y.bosYer(0), _tekne, r: 48, ses: Efekt.hav, sure: 2, konum: (t) => y.bosYer(0) + Offset(6 * sin((t - 10) * .5) - 4, 0)),
  Surpriz('Yunus', y.bosYer(1), _yunus, r: 46, ses: Efekt.hop, sure: 1.5),
  Surpriz('Balina', y.bosYer(2), _balina, r: 50, ses: Efekt.dus, sure: 2.2, konum: (t) => y.bosYer(2) + Offset(5 * sin((t - 10) * .4) - 8, 2 * sin(t * 1.2))),
  Surpriz('Zıplayan balıklar', y.bosYer(3), baliklar, r: 46, ses: Efekt.hop, sure: 1.5),
  Surpriz('Ahtapot', y.bosYer(4), _ahtapot, r: 44, ses: Efekt.pat, sure: 1.8),
  Surpriz('Martılar', y.bosYer(5) + const Offset(0, -4), _martilar, r: 46, ses: Efekt.cikcik, sure: 2),
  Surpriz('Balık sürüsü', y.bosYer(6), baliklar, r: 46, ses: Efekt.hop, sure: 1.5),
  Surpriz('Yavru yunus', y.bosYer(7), _yunus, r: 46, ses: Efekt.hop, sure: 1.5),
  Surpriz('Martı ailesi', y.bosYer(8), _martilar, r: 46, ses: Efekt.cikcik, sure: 2),
  Surpriz('Kaplumbağa', Offset(y.w * .5, y.h - 34), _kaplumbaga, r: 40, ses: Efekt.pat, sure: 2, konum: _gecen(y, 50, 13, 34)),
];

void _halka(Canvas c, double x, double yy, double v, [double boy = 20]) {
  if (v <= 0 || v >= 1) return;
  c.drawOval(Rect.fromCenter(center: Offset(x, yy), width: boy * (.6 + 1.6 * v), height: boy * .36 * (.6 + 1.6 * v)), kalem(Colors.white.withValues(alpha: .8 * (1 - v)), 3));
}

void _tekne(Canvas c, double t, double y) {
  final b = 2.5 * sin(t * 1.7);
  c
    ..ov(0, 30, 54 + 2 * sin(t * 2), 10, const Color(0x59FFFFFF))
    ..grup(
      () {
        // Bacadan duman: düdükte çoğalır
        final cok = y >= 0;
        for (var i = 0; i < 3; i++) {
          final u = (t * (cok ? 1.4 : .5) + i / 3) % 1;
          c.da(20 + u * 16, -34 - u * 26, (cok ? 5 : 3) + u * (cok ? 9 : 5), Colors.white.withValues(alpha: .85 * (1 - u)));
        }
        c
          ..kutu(14, -34, 11, 26, 3, Renk.murekkep)
          ..kutu(14, -30, 11, 6, 0, Renk.gunes)
          ..kutu(2, -16, 32, 24, 5, Colors.white)
          ..kutu(23, -16, 11, 24, 5, Renk.golge)
          ..da(12, -4, 5.5, Renk.murekkep)
          ..da(12, -4, 3.6, Renk.denizAcik);
        // Kaptan
        final sel = y >= 0 ? .5 * sin(y * 16) * (1 - oran(y, 2)) : 0.0;
        c
          ..kutu(-30, -12, 20, 22, 8, Renk.murekkep)
          ..da(-20, -3, 1.6, Renk.gunes)
          ..grup(() => c.hat('M0 0q-12-4-12-${y >= 0 ? 18 : 4}', KopekRenk.kurk, 6.5), x: -27, y: -5, a: sel)
          ..grup(
            () {
              kopekBasi(c, t, agiz: y >= 0 ? .6 + .4 * sin(y * 20).abs() : 0, kulak: .3 * sal(y));
              c
                ..y('M-10-9q-3-10 10-10t10 10q-10-4-20 0z', Colors.white)
                ..y('M-10-10q10-5 20 0v4q-10-4.500-20 0z', Renk.murekkep)
                ..da(0, -14, 2, Renk.gunes);
            },
            x: -20,
            y: -23 + .8 * sin(t * 3),
            a: .05 * sin(t * 1.3) + .2 * sal(y),
          );
        c
          ..y('M-46 4H46q-5 26-22 26h-44q-20 0-26-26z', Renk.nar)
          ..y('M46 4q-5 26-22 26h-20q22-4 28-26z', Renk.narKoyu)
          ..y('M-46 4h92l-1.800 7h-88z', Colors.white);
        // Bayrak
        c
          ..cizgi(38, 4, 38, -26, const Color(0xFF7A4420), 3)
          ..drawPath(
            Path()
              ..moveTo(38, -26)
              ..quadraticBezierTo(46, -28 + 4 * sin(t * 6), 55, -22 + 2 * sin(t * 6 + 1))
              ..quadraticBezierTo(46, -16 + 4 * sin(t * 6 + .6), 38, -14)
              ..close(),
            boya(Renk.gunes),
          );
      },
      y: b + zipla(y, 7),
      a: .045 * sin(t * 1.3) + .12 * sal(y, hiz: 9, son: 2),
    )
    ..hat('M-50 31q8-6 16 0t16 0 16 0 16 0 16 0 16 0', const Color(0xB3FFFFFF), 3.5);
}

void _yunusGovde(Canvas c, double kivrim) => c
  ..grup(() => c.y('M2 0q-8-12-20-12 1 9 8 13-5 5-4 12 12-2 18-10z', const Color(0xFF2F6FD0)), x: -28, y: 5, a: kivrim)
  ..y('M-34 6q8-24 38-22 18 2 27 14 5 1 11 5-3 5-12 5-10 9-30 9-22 0-34-11z', const Color(0xFF4C8CEB))
  ..y('M-26 9q20 3 34-2 10-3 20 1-9 9-28 9-15 0-26-8z', const Color(0xFFE5F3FF))
  ..y('M-6-14q-3-11-14-14 2 9 1 17z', const Color(0xFF2F6FD0))
  ..y('M4 6q-4 9-13 12-1-7 3-13z', const Color(0xFF2F6FD0))
  ..da(21, -3, 2.6, Renk.murekkep)
  ..da(21.8, -3.9, .9, Colors.white)
  ..hat('M26 4q5 1 8-1', Renk.murekkep, 1.6);

void _yunus(Canvas c, double t, double y) {
  final buyuk = y >= 0;
  final v = buyuk ? y / 1.3 : ((t - 10 + .75) % 4.2) / 1.5;
  c.ov(0, 26, 46, 8, const Color(0x40FFFFFF));
  if (v < 1) {
    final yon = buyuk ? 74.0 : 52.0;
    final x = -40 + 80 * v, yy = 26 - yon * sin(pi * v);
    c
      ..save()
      ..clipRect(const Rect.fromLTRB(-90, -120, 90, 27))
      ..grup(() => _yunusGovde(c, .4 * sin(t * 9)), x: x, y: yy, a: (v - .5) * 2.1 + (buyuk ? 2 * pi * yumusak(v) : 0), sx: .95)
      ..restore();
  }
  _halka(c, -38, 27, v * 2, 26);
  _halka(c, 40, 27, (v - .86) * 2, 30);
  if (v > .9 && v < 1.35) {
    final d = (v - .9) / .45;
    for (var i = -2; i <= 2; i++) {
      c.da(40 + i * 9 * d, 26 - 30 * sin(pi * d) * (1 - i.abs() * .2), 3.4 * (1 - d) + .4, Colors.white);
    }
  }
  if (v >= 1) {
    // Atlayışlar arasında başını çıkarıp çevreye bakar
    final d = ((v - 1) / 1.8).clamp(0.0, 1.0), cik = (sin(pi * d) * 2.2).clamp(0.0, 1.0);
    c
      ..save()
      ..clipRect(const Rect.fromLTRB(-90, -120, 90, 27))
      ..grup(() => _yunusGovde(c, 0), x: 34 - 60 * d, y: 27 + 34 * (1 - cik) + 1.5 * sin(t * 3), a: -1.05 + .12 * sin(t * 2), sx: .95)
      ..restore();
    _halka(c, 40 - 60 * d, 27, (t * .8) % 1, 24);
  }
}

void _balina(Canvas c, double t, double y) {
  // Fıskiye: ara sıra küçük, dokununca büyük
  final f = y >= 0 ? y / 2.0 : ((t - 10 + .5) % 4.5) / 1.4;
  c.ov(0, 24, 56, 11, const Color(0x59FFFFFF));
  c.grup(
    () {
      c
        ..grup(() => c.y('M-3 6q-2-16-12-20-6-3-10 0 2 9 10 11-9-1-12 6 7 8 17 2z', const Color(0xFF2F549E)), x: 54, y: 8, a: .12 * sin(t * 2) + .5 * sal(y))
        ..y('M-46 22C-52-10-30-30-4-30 26-30 34-2 46 4q6 2 12 0-2 14-14 18z', const Color(0xFF4673CC))
        ..y('M14-26C32-18 36 0 46 4q6 2 12 0-2 14-14 18H8q20-16 6-48z', const Color(0xFF3960B3))
        ..y('M-47 10q20 8 46 6 4 2 2 6h-47q-1-5-1-12z', const Color(0xFFDDEBFF))
        ..hat('M-36 16v5M-26 17.500v4M-16 18v4', const Color(0xFFB3CBEF), 2)
        ..grup(() => c.y('M0 0q12 2 14 14-10 2-18-6z', const Color(0xFF2F549E)), x: 2, y: 8, a: .2 * sin(t * 2.4) + .6 * sal(y));
      goz(c, -30, -3, 3.6, y >= 0 && y < 1 ? .25 : kirp(t, faz: 2));
      c
        ..ov(-22, 5, 4.5, 3, const Color(0x80FF9C8B))
        ..hat('M-44 6q5 4 10 1', Renk.murekkep, 2);
    },
    y: -2 * tepe(y, 1.2),
    a: .03 * sin(t * 1.1),
  );
  if (f < 1) {
    final g = y >= 0 ? 1.0 : .5, n = y >= 0 ? 12 : 7;
    for (var i = 0; i < n; i++) {
      final u = (f * 2.2 - i * .035) % 1.0, k = ((i * 7) % n) / (n - 1) * 2 - 1;
      final sonuyor = f > .6 ? (1 - f) / .4 : 1.0;
      c.da(-6 + k * 30 * g * u, -32 - 92 * g * u * (1 - u) * 1.3 - 14 * g * u, 4.2 * (1 - u * .5) * sonuyor, i.isEven ? Colors.white : const Color(0xFFBFF0FF));
    }
  }
  c.hat('M-56 25q9-6 18 0t18 0 18 0 18 0 18 0', const Color(0xB3FFFFFF), 3.5);
}

void baliklar(Canvas c, double t, double y) {
  c.ov(0, 24, 46, 8, const Color(0x40FFFFFF));
  const renk = [(Renk.turuncu, Color(0xFFC96815)), (Renk.gunes, Color(0xFFD99A00)), (Color(0xFFFF9C8B), Renk.nar)];
  for (var i = 0; i < 3; i++) {
    final v = y >= 0 ? (y - i * .1) / 1.1 : ((t - 10 + .55 + i * .9) % 3.3) / 1.1;
    final bx = -30.0 + i * 20, yon = i.isEven ? 1.0 : -1.0;
    if (v < 0 || v > 1) continue;
    _halka(c, bx, 25, v * 1.6, 16);
    _halka(c, bx + 26 * yon, 25, (v - .8) * 4, 16);
    c
      ..save()
      ..clipRect(const Rect.fromLTRB(-90, -110, 90, 26))
      ..grup(
        () {
          c
            ..y('M-9 0q-7-8-12-7 3 7 0 14 6 1 12-7z', renk[i].$2)
            ..y('M-12 0Q0-12 14 0 0 12-12 0z', renk[i].$1)
            ..y('M-1-6q7 6 0 12-4-1-6-2 5-4 1-9z', renk[i].$2)
            ..da(8, -1.5, 1.9, Renk.murekkep);
        },
        x: bx + 26 * yon * v,
        y: 28 - (y >= 0 ? 78 : 56) * sin(pi * v),
        a: (v - .5) * 2.3 * yon,
        sx: 1.1 * yon,
        sy: 1.1,
      )
      ..restore();
  }
}

void _ahtapot(Canvas c, double t, double y) {
  // Dokununca utanıp suya saklanır, sonra başını çıkarır
  final dal = y < 0 ? 0.0 : (y < 1.1 ? yumusak(y / .25) : 1 - Curves.easeOutBack.transform(((y - 1.1) / .5).clamp(0.0, 1.0)));
  const a = Color(0xFF8B6FE8), k = Color(0xFF6A50C8);
  c
    ..ov(0, 26, 46, 9, const Color(0x59FFFFFF))
    ..save()
    ..clipRect(const Rect.fromLTRB(-90, -80, 90, 30))
    ..grup(() {
      for (var i = 0; i < 4; i++) {
        final x = -33.0 + i * 22, s = sin(t * 2.2 + i * 1.4), d = i < 2 ? -1.0 : 1.0;
        c.drawPath(
          Path()
            ..moveTo(x * .5, 14)
            ..cubicTo(x * .9, 30, x + d * 4, 16 + s * 4, x + d * (8 + 3 * s), -2 - 5 * s),
          kalem(i.isEven ? a : k, 9),
        );
      }
      c.esnek(.035 * sin(t * 2.4), () {
        c
          ..y('M-25 6q-6-44 25-44t25 44q0 14-12 18h-26q-12-4-12-18z', a)
          ..y('M10-36q20 8 15 42 0 14-12 18h-16q24-22 13-60z', k);
        goz(c, -9, -4, 4.2, kirp(t, faz: .4));
        goz(c, 9, -4, 4.2, kirp(t, faz: .4));
        c
          ..ov(-16, 5, 4, 2.6, const Color(0xFFFFB8D0))
          ..ov(16, 5, 4, 2.6, const Color(0xFFFFB8D0));
        dal > .02 ? c.ov(0, 7, 3, 4, Renk.murekkep) : c.hat('M-5 5q5 5 10 0', Renk.murekkep, 2.4);
      }, dip: 24);
    }, y: 2 * sin(t * 1.3) + 66 * dal)
    ..restore();
  if (dal > .5) {
    for (var i = 0; i < 3; i++) {
      final u = (t * 1.3 + i / 3) % 1;
      c.drawCircle(Offset(-12.0 + i * 12, 22 - u * 16), 2 + u * 3, kalem(Colors.white.withValues(alpha: 1 - u), 2));
    }
  }
  c.hat('M-46 28q8-6 15.300 0t15.300 0 15.300 0 15.300 0 15.300 0 15.300 0', const Color(0xB3FFFFFF), 3.5);
}

void _martilar(Canvas c, double t, double y) {
  for (var i = 0; i < 2; i++) {
    final a = (t - 10) * (i == 0 ? .7 : -.55) + i * 2.6, kac = 30 * tepe(y - i * .12, 1.7);
    final x = cos(a) * 24 + (i == 0 ? 8 : -14), yy = sin(a * 2) * 9 + i * 26 - 14 - kac * 1.2;
    final k = sin(t * (y >= 0 ? 16 : 5) + i * 2) * 11, yon = (i == 0 ? -sin(a) : sin(a)) >= 0 ? 1.0 : -1.0;
    c.grup(
      () {
        c
          ..drawPath(
            Path()
              ..moveTo(-2, 0)
              ..quadraticBezierTo(-14, -12 - k, -27, -4 - k * .8)
              ..quadraticBezierTo(-14, -2 - k * .4, 2, 5)
              ..close(),
            boya(Renk.golge),
          )
          ..ov(0, 0, 13, 7, Colors.white)
          ..y('M-10 0q-9-1-13 4 7 3 14 1z', Renk.murekkep)
          ..drawPath(
            Path()
              ..moveTo(-5, -1)
              ..quadraticBezierTo(4, -16 - k, 21, -9 - k)
              ..quadraticBezierTo(10, -2 - k * .3, 5, 3)
              ..close(),
            boya(Colors.white),
          )
          ..da(12, -4, 6, Colors.white)
          ..y('M17-5l8 2.500-8 2.500z', Renk.gunes)
          ..da(13.5, -5, 1.5, Renk.murekkep);
      },
      x: x,
      y: yy,
      sx: yon,
      sy: 1,
      a: .1 * sin(a),
    );
  }
}

void _kaplumbaga(Canvas c, double t, double y) {
  final sak = y < 0 ? 0.0 : (y < 1.3 ? yumusak(y / .2) : 1 - yumusak((y - 1.3) / .5)), p = sin(t * 2.6) * (1 - sak);
  const ten = Color(0xFF9BE07A), tk = Color(0xFF6DBF52);
  c.grup(
    () {
      c
        ..ov(0, 15, 40, 7, const Color(0x40FFFFFF))
        ..grup(() => c.ov(0, 7, 6, 12 * (1 - sak * .7), tk), x: -15, y: 6, a: .7 + .5 * p)
        ..grup(
          () {
            c.ov(0, 0, 10, 9, ten);
            goz(c, 3, -2, 2, kirp(t));
            c.hat('M3 3.500q3 2 5-.5', Renk.murekkep, 1.6);
          },
          x: 30 - 20 * sak,
          y: -2 + 2 * sin(t * 1.6),
        )
        ..y('M-28 8q0-28 27-28t27 28q-27 9-54 0z', Renk.yaprak)
        ..y('M6-19.500q20 4 20 27.500-8 3-18 4 10-14-2-31.500z', Renk.yaprakKoyu)
        ..y('M-9-13h12l6 9-6 9h-12l-6-9z', const Color(0xFF6CCB7B))
        ..kutu(-30, 5, 58, 7, 3.5, const Color(0xFFFFE2A0))
        ..grup(() => c.ov(0, 9, 6.5, 14 * (1 - sak * .7), ten), x: 12, y: 8, a: .5 - .7 * p);
    },
    y: 2 * sin(t * 1.4) + zipla(y, 10),
    a: .04 * sin(t * 1.4) + .18 * sal(y),
  );
}

// ---------------------------------------------------------------- 2: tren vadisi

List<Surpriz> _vadi(Yerlesim y) => [
  Surpriz('İnek', y.bosYer(0), _inek, r: 46, ses: Efekt.yut, sure: 1.6),
  Surpriz('Koyun', y.bosYer(1), koyun, r: 44, ses: Efekt.hop, sure: 1.3),
  Surpriz('Yel değirmeni', y.bosYer(2) + const Offset(0, 8), _degirmen, r: 50, ses: Efekt.hop, sure: 2.4),
  Surpriz('Ördek göleti', y.bosYer(3), _ordek, r: 46, ses: Efekt.cikcik, sure: 1.9),
  Surpriz('Çoban köpeği', y.bosYer(4), _coban, r: 44, ses: Efekt.hav, sure: 1.5),
  Surpriz('Çiçekler ve kelebekler', y.bosYer(5), cicekler, r: 44, ses: Efekt.cikcik, sure: 2),
  Surpriz('Kuzu', y.bosYer(6), koyun, r: 44, ses: Efekt.hop, sure: 1.3),
  Surpriz('Ördek ailesi', y.bosYer(7), _ordek, r: 46, ses: Efekt.cikcik, sure: 1.9),
  Surpriz('Kelebekli çayır', y.bosYer(8), cicekler, r: 44, ses: Efekt.cikcik, sure: 2),
  Surpriz('Buharlı tren', Offset(y.w * .5, y.h - 76), _tren, r: 62, ses: Efekt.tren, sure: 1.8, konum: _gecen(y, 130, 34, 74)),
];

void _inek(Canvas c, double t, double y) {
  final otluyor = y >= 0 ? 0.0 : (.5 + .5 * sin((t - 10) * .8 - 1)).clamp(0.0, 1.0);
  c.ov(0, 30, 40, 7, const Color(0x301C2B5A));
  c.grup(() {
    for (final x in const <double>[-22.0, -12, 10, 20]) {
      c
        ..kutu(x, 10, 8, 20, 3, x == -12 || x == 10 ? Renk.golge : Colors.white)
        ..kutu(x, 25, 8, 6, 2.5, Renk.murekkep);
    }
    c
      ..grup(() => c.hat('M0 0q-10 6-7 20', Colors.white, 4), x: -26, y: -8, a: .3 * sin(t * 2.3) + sal(y))
      ..kutu(-29, -16, 58, 32, 15, Colors.white)
      ..y('M-29 2v-2q10 8 58 0v1q0 15-15 15h-28q-15 0-15-14z', Renk.golge)
      ..y('M-20-15q10-3 14 4 0 11-10 10-13-2-4-14zM4-16h10q7 8-2 13-10 0-8-13z', Renk.murekkep)
      ..ov(-4, 16, 7, 4, const Color(0xFFFFB8A8))
      ..grup(
        () {
          c
            ..y('M-9-10q-5-6-2-11 5 2 6 9zM9-10q5-6 2-11-5 2-6 9z', const Color(0xFFF2CC7C))
            ..grup(() => c.ov(-6, 0, 7, 4, Renk.murekkep), x: -9, y: -5, a: .2 * sin(t * 3) + .4 * sal(y))
            ..grup(() => c.ov(6, 0, 7, 4, Renk.murekkep), x: 9, y: -5, a: -.2 * sin(t * 3) - .4 * sal(y))
            ..kutu(-11, -12, 22, 26, 10, Colors.white)
            ..y('M2-12q9 0 9 10v4q-8-2-9-14z', Renk.murekkep)
            ..kutu(-13, 3, 26, 16, 8, const Color(0xFFFFB8A8));
          goz(c, -5, -3, 2.3, kirp(t));
          goz(c, 6, -3, 2.3, kirp(t), renk: const Color(0xFF8C97D0));
          c
            ..ov(-5, 9, 1.6, 2.2, const Color(0xFFC96F60))
            ..ov(5, 9, 1.6, 2.2, const Color(0xFFC96F60));
          if (y >= 0) c.ov(0, 15, 4.5, 3.4 * tepe(y, 1.2), const Color(0xFF8E2130));
          // Zil
          c.grup(() => c.y('M-4 0h8l2 8h-12z', Renk.gunes), y: 19, a: .3 * sin(t * 2.5) + .8 * sal(y));
        },
        x: 30,
        y: -14 + 22 * otluyor + 1.5 * sin(t * 5) * otluyor,
        a: .12 * otluyor - .2 * tepe(y, 1.3),
      );
  }, y: zipla(y, 15));
  // Otlar
  c.hat('M26 32q-2-6-5-8M31 32q0-7 1-10M36 32q2-5 5-7', Renk.yaprakKoyu, 3);
}

void koyun(Canvas c, double t, double y) {
  final z = zipla(y, 34);
  c.ov(0, 28, 32 + z * .25, 6, const Color(0x301C2B5A));
  c.grup(
    () {
      final a = y >= 0 ? .5 * sin(y * 18) * (1 - oran(y, 1)) : 0.0;
      for (final x in const <double>[-15.0, -6, 6, 15]) {
        c.grup(() => c.kutu(-3, 0, 6, 18, 3, Renk.murekkep), x: x, y: 11, a: x.sign * a);
      }
      c.esnek(.03 * sin(t * 2) + .12 * sal(y), () {
        for (final (x, yy, r) in const <(double, double, double)>[(-20.0, 2.0, 13.0), (-12, -10, 14), (4, -14, 15), (18, -4, 14), (16, 8, 11), (-8, 10, 13), (4, 8, 13)]) {
          c.da(x, yy, r, Colors.white);
        }
        c
          ..y('M-30 8q14 12 32 9 20 2 30-10-2 12-16 13-10 6-20 1-20 4-26-13z', Renk.golge)
          ..da(0, 0, 14, Colors.white)
          ..hat('M-14-6q4-5 8 0M2-10q4-5 8 0M-8 5q4-4 7 0', Renk.golge, 2.4);
      }, dip: 20);
      c.grup(
        () {
          c
            ..grup(() => c.ov(-7, 3, 8, 4, Renk.murekkep), x: -7, y: -3, a: -.4 + .15 * sin(t * 2.6) - .6 * sal(y))
            ..grup(() => c.ov(7, 3, 8, 4, Renk.murekkep), x: 7, y: -3, a: .4 - .15 * sin(t * 2.6) + .6 * sal(y))
            ..kutu(-9, -9, 18, 24, 9, const Color(0xFF34457A))
            ..da(-4, -10, 6, Colors.white)
            ..da(4, -11, 6, Colors.white)
            ..ov(-4, 1, 3, 3.6 * kirp(t, faz: 2), Colors.white)
            ..ov(4, 1, 3, 3.6 * kirp(t, faz: 2), Colors.white)
            ..da(-3.4, 1.4, 1.5, Renk.murekkep)
            ..da(4.6, 1.4, 1.5, Renk.murekkep)
            ..hat('M-2.500 9q2.500 2 5 0', const Color(0xFFFFB8A8), 2);
        },
        x: -25,
        y: -5 + 2 * sin(t * 1.4),
        a: .08 * sin(t * 1.1),
      );
    },
    y: z,
    a: -.14 * tepe(y, .55),
  );
}

void _degirmen(Canvas c, double t, double y) {
  c
    ..ov(0, 42, 34, 7, const Color(0x301C2B5A))
    ..y('M-17-22h34l9 62q-26 7-52 0z', Colors.white)
    ..y('M5-22h12l9 62q-10 3-22 4 8-30 1-66z', Renk.golge)
    ..y('M-20-20q4-20 20-22 16 2 20 22z', Renk.nar)
    ..y('M4-41.500q13 4 16 21.500h-11z', Renk.narKoyu)
    ..y('M-8 42v-15q0-8 8-8t8 8v15q-8 1-16 0z', const Color(0xFFA8612F))
    ..da(0, 4, 5.5, Renk.murekkep)
    ..da(0, 4, 3.6, Renk.gunes)
    ..grup(
      () {
        for (var i = 0; i < 4; i++) {
          c.grup(() {
            c
              ..cizgi(0, 0, 0, -48, const Color(0xFF7A4420), 3.5)
              ..kutu(1, -47, 13, 34, 3, const Color(0xFFFFF0C4))
              ..hat('M2-36h11M2-25h11', const Color(0xFFE3A95A), 2);
          }, a: i * pi / 2);
        }
        c.da(0, 0, 5, Renk.gunes);
      },
      y: -22,
      a: (t - 10) * .8 + .35 + 6 * pi * Curves.easeInOutSine.transform(oran(y, 2.4)),
    );
}

void _ordek(Canvas c, double t, double y) {
  c
    ..ov(0, 18, 50, 22, const Color(0xFFD9F0A8))
    ..ov(0, 18, 44, 17.5, const Color(0xFF4CC6DA))
    ..ov(6, 21, 32, 11, const Color(0xFF7FDCEB));
  final dal = y < 0 ? 0.0 : (y < 1.2 ? yumusak(y / .3) : 1 - yumusak((y - 1.2) / .5));
  final x = 15 * sin((t - 10) * .5), yon = cos((t - 10) * .5) >= 0 ? 1.0 : -1.0;
  _halka(c, x, 18, (t * .6) % 1, 34);
  c
    ..save()
    ..clipRect(const Rect.fromLTRB(-60, -70, 60, 20))
    ..grup(
      () {
        c
          ..y('M-22-6q-3-8-9-9 1 14 8 18z', Renk.gunesKoyu)
          ..y('M-25 0q2-12 22-11 22 0 24 9 0 14-22 14-22 0-24-12z', Renk.gunes)
          ..grup(() => c.y('M-12 0q8-9 20 0-6 9-18 6z', Renk.gunesKoyu), x: -2, y: -1, a: .12 * sin(t * 3));
        if (dal > .05) {
          c
            ..hat('M-10 10l-6 ${8 + 4 * sin(t * 18).round()}', Renk.turuncu, 4)
            ..hat('M-4 11l-2 ${8 - 4 * sin(t * 18).round()}', Renk.turuncu, 4);
        }
        c
          ..da(13, -17, 12, Renk.gunes)
          ..y('M23-19q12 0 14 5-6 5-15 2z', Renk.turuncu);
        goz(c, 16, -20, 2.5, kirp(t));
      },
      x: x,
      y: 13 + 1.5 * sin(t * 2) + 4 * dal,
      a: 2.3 * dal * yon,
      sx: yon,
      sy: 1,
    )
    ..restore();
  // Sazlar
  for (var i = 0; i < 3; i++) {
    c.grup(
      () {
        c
          ..hat('M0 0v-26', Renk.yaprakKoyu, 3)
          ..kutu(-3, -36, 6, 13, 3, const Color(0xFF7A4420));
      },
      x: -46 + i * 8,
      y: 20 + i * 5.0,
      a: .09 * sin(t * 1.5 + i) - .12 + i * .1,
      sx: 1 - i * .12,
    );
  }
}

void _coban(Canvas c, double t, double y) {
  const k = KopekRenk.kurk, kk = KopekRenk.golge;
  final z = zipla(y, 20);
  c.ov(0, 30, 30, 6, const Color(0x301C2B5A));
  c.grup(() {
    c.grup(() => c.hat('M0 0q-14-2-14-16', k, 7), x: -15, y: 18, a: .35 * sin(t * (y >= 0 ? 22 : 9)));
    c.esnek(.02 * sin(t * 2.5) + .14 * sal(y), () {
      c
        ..y('M-18 28q-5-36 18-37t18 37q-18 4-36 0z', k)
        ..y('M8-7q14 6 10 35-7 2-14 2 9-18 4-37z', kk)
        ..y('M-8 29q-4-24 7-28 9 5 7 28-7 1-14 0z', KopekRenk.krem)
        ..ov(-10, 28, 8, 5, KopekRenk.krem)
        ..ov(10, 28, 8, 5, KopekRenk.krem)
        ..y('M-13-5q13 8 26 0l2 7q-15 8-30 0z', Renk.nar)
        ..grup(() => c.y('M-4 0h8l-4 9z', Renk.narKoyu), y: 4, a: .15 * sin(t * 2));
    }, dip: 30);
    c.grup(
      () => kopekBasi(c, t, agiz: y >= 0 ? sin(y * 14).abs() : .35 + .3 * sin(t * 6), kulak: .5 * tepe(y, .6)),
      y: -20 + sin(t * 2.5),
      a: .1 * sin(t * .9) + .2 * sal(y),
      sx: 1.25,
    );
  }, y: z);
  // Peşinde olduğu kelebek
  final a = (t - 10) * .9;
  kelebek(c, 30 + 12 * cos(a), -30 + 9 * sin(a * 2) - 34 * tepe(y, 1.5), t, const Color(0xFF2A9FE8));
}

void kelebek(Canvas c, double x, double y, double t, Color renk) => c.grup(
  () {
    final k = .35 + .65 * sin(t * 12).abs();
    c
      ..grup(() => c.y('M0 0q-4-12-12-10-6 4-2 10-5 2-3 8 7 5 17-4z', renk), sx: k, sy: 1)
      ..grup(() => c.y('M0 0q4-12 12-10 6 4 2 10 5 2 3 8-7 5-17-4z', renk), sx: k, sy: 1)
      ..kutu(-1.5, -7, 3, 14, 1.5, Renk.murekkep);
  },
  x: x,
  y: y,
  a: .25 * sin(t * 2),
);

void cicekler(Canvas c, double t, double y) {
  const renk = [Renk.nar, Colors.white, Renk.gece, Renk.gunes, Color(0xFFFF9C8B)];
  for (var i = 0; i < 5; i++) {
    final x = -34.0 + i * 17, boy = const <double>[26.0, 38, 30, 42, 24][i], yy = 28 + (i.isOdd ? 0.0 : 5.0);
    final s = .12 * sin(t * 1.4 + i * .8) + .5 * sal(y - i * .07, hiz: 10);
    c.grup(
      () {
        c
          ..cizgi(0, 0, 0, -boy, Renk.yaprakKoyu, 3.5)
          ..y('M0-8q-10-2-12-10 10 0 12 6zM0-13q9-3 11-10-9 1-11 6z', Renk.yaprak)
          ..grup(
            () {
              for (var k = 0; k < 5; k++) {
                c.grup(() => c.ov(0, -6.5, 4.6, 6, renk[i]), a: k * 2 * pi / 5);
              }
              c.da(0, 0, 4.2, renk[i] == Renk.gunes ? Renk.turuncu : Renk.gunes);
            },
            y: -boy,
            a: 2 * pi * yumusak(oran(y - i * .07, 1.2)),
            sx: 1 + .25 * tepe(y - i * .07, .7),
          );
      },
      x: x,
      y: yy,
      a: s,
    );
  }
  final a = (t - 10) * .8, k = 26 * tepe(y, 1.9);
  kelebek(c, -14 + 20 * cos(a) - k * .5, -26 + 7 * sin(a * 2.3) - k, t, const Color(0xFFFF9A3D));
  kelebek(c, 20 + 14 * cos(a * 1.2 + 2) + k * .5, -20 + 8 * sin(a * 1.7) - k * 1.2, t + .5, const Color(0xFFA99CF0));
}

void _tren(Canvas c, double t, double y) {
  final aci = (t - 10) * 4, s = y >= 0 ? 1.8 : 1.0;
  c.grup(() {
    for (var i = 0; i < 4; i++) {
      final u = (t * .6 * s + i / 4) % 1;
      c.da(60 - u * 58, -72 - u * 20 * s, (4 + u * 9) * (s > 1 ? 1.35 : 1), Colors.white.withValues(alpha: .92 * (1 - u)));
    }
    c
      ..cizgi(-62, -10, 22, -10, Renk.murekkep, 4)
      ..grup(
        () {
          c
            ..grup(() => kediBasi(c, t, egim: .1 * sin(t * 3)), y: -44 + sin(t * 8) + zipla(y - .15, 14), sx: .95)
            ..let((_) => vagon(c, aci, const Color(0xFF2A9FE8), const Color(0xFF1579B8)));
        },
        x: -68,
        y: .8 * sin(t * 12 + 2) + zipla(y - .15, 7),
      )
      ..grup(
        () {
          for (var i = 0; i < 3; i++) {
            c.grup(() => elmaCiz(c), x: -13.0 + i * 13, y: -42 + zipla(y - .1 - i * .05, 18), sx: .36);
          }
          vagon(c, aci, Renk.yaprak, Renk.yaprakKoyu);
        },
        x: -14,
        y: .8 * sin(t * 12 + 1) + zipla(y - .08, 7),
      )
      ..grup(() => lokomotif(c, aci), x: 46, y: .8 * sin(t * 12) + zipla(y, 7), a: -.05 * tepe(y, .5));
  }, y: 30);
}

// ---------------------------------------------------------------- 3: yıldız üssü

List<Surpriz> _uzay(Yerlesim y) => [
  Surpriz('Astronot köpek', y.bosYer(0), _astronot, r: 46, ses: Efekt.hav, sure: 2.2, konum: (t) => y.bosYer(0) + Offset(5 * sin(t * .6), 6 * sin(t * .8))),
  Surpriz('Uydu', y.bosYer(1), _uydu, r: 44, ses: Efekt.yildiz, sure: 1.8),
  Surpriz('Uçan daire', y.bosYer(2), _ufo, r: 46, ses: Efekt.roket, sure: 2.2, konum: (t) => y.bosYer(2) + Offset(8 * sin(t * .7), 4 * sin(t * 1.4))),
  Surpriz('Halkalı gezegen', y.bosYer(3), _halkali, r: 46, ses: Efekt.hop, sure: 1.8),
  Surpriz('Kuyruklu yıldız', y.bosYer(4), _kuyruklu, r: 44, ses: Efekt.yildiz, sure: 1.8, pufRenk: Renk.gunes),
  Surpriz('Uykucu ay', y.bosYer(5), _ay, r: 44, ses: Efekt.miyav, sure: 2.4),
  Surpriz('Haberleşme uydusu', y.bosYer(6), _uydu, r: 44, ses: Efekt.yildiz, sure: 1.8),
  Surpriz('Meraklı uzay gemisi', y.bosYer(7), _ufo, r: 46, ses: Efekt.roket, sure: 2.2),
  Surpriz('Kayan yıldız', y.bosYer(8), _kuyruklu, r: 44, ses: Efekt.yildiz, sure: 1.8),
  Surpriz('Ay arabası', Offset(y.w * .5, y.h - 46), _arac, r: 46, ses: Efekt.hop, sure: 1.5, konum: _gecen(y, 60, 16, 52)),
];

void _astronot(Canvas c, double t, double y) {
  c.grup(() {
    final s = sin(t * 1.3), el = y >= 0 ? sin(y * 15) * .5 : 0.0;
    c
      ..grup(() => c.hat('M0 0q-5 9-3 15', Colors.white, 11), x: -6, y: 20, a: .15 * s)
      ..grup(() => c.hat('M0 0q6 8 5 15', Renk.golge, 11), x: 7, y: 20, a: -.15 * s)
      ..grup(() => c.hat('M0 0q-14-2-18-13', Colors.white, 10), x: -12, y: 6, a: .2 * s + el)
      ..grup(() => c.hat('M0 0q13 3 18-7', Renk.golge, 10), x: 12, y: 6, a: -.2 * s - el)
      ..kutu(-24, -6, 48, 26, 8, const Color(0xFF8C97D0))
      ..kutu(-15, -6, 30, 32, 13, Colors.white)
      ..y('M6-6q9 2 9 13v6q0 13-13 13 8-14 4-32z', Renk.golge)
      ..kutu(-8, 8, 16, 9, 3, Renk.murekkep)
      ..da(-4, 12.5, 2, sin(t * 4) > 0 ? Renk.nar : Renk.narKoyu)
      ..da(3, 12.5, 2, sin(t * 4) < 0 ? Renk.dogru : Renk.yaprakKoyu)
      ..grup(
        () => kopekBasi(c, t, agiz: y >= 0 ? .9 : .3, kulak: .15 * s),
        y: -18,
        a: .08 * s,
      )
      ..drawCircle(const Offset(0, -19), 21, boya(const Color(0x40BFF0FF)))
      ..drawCircle(const Offset(0, -19), 21, kalem(Colors.white, 4))
      ..grup(() => c.hat('M-14-7q3-7 10-9', Colors.white, 3.5), y: -19);
  }, a: .18 * sin(t * .7) + 2 * pi * Curves.easeInOutBack.transform(oran(y, 2)));
}

void _uydu(Canvas c, double t, double y) {
  final sin1 = y >= 0 ? (y * 1.6) % 1 : (t * .45) % 1;
  for (var i = 0; i < (y >= 0 ? 3 : 2); i++) {
    final u = (sin1 + i / 3) % 1;
    c.drawArc(Rect.fromCircle(center: const Offset(-16, -26), radius: 9 + 24 * u), pi * 1.05, pi * .5, false, kalem(Renk.gunes.withValues(alpha: 1 - u), 3.5));
  }
  c.grup(
    () {
      for (final s in const <double>[-1.0, 1.0]) {
        c.grup(
          () {
            c
              ..cizgi(10, 0, 20, 0, Renk.golge, 4)
              ..kutu(18, -11, 30, 22, 4, const Color(0xFF2A9FE8))
              ..kutu(18, 0, 30, 11, 4, const Color(0xFF1579B8))
              ..hat('M28-10v20M38-10v20', const Color(0xFFBFF0FF), 1.8);
          },
          sx: s,
          sy: 1,
        );
      }
      c
        ..kutu(-13, -15, 26, 30, 8, Renk.golge)
        ..kutu(-13, -15, 18, 30, 8, Colors.white)
        ..grup(
          () => c
            ..cizgi(0, 0, 0, -10, Renk.golge, 3)
            ..y('M-13-15q13 9 26 0-3 11-13 11t-13-11z', const Color(0xFFFF9A3D)),
          x: -5,
          y: -14,
          a: -.4,
        )
        ..da(-3, -2, 5, Renk.murekkep)
        ..da(-3, -2, 3, sin(t * 5) > 0 ? Renk.nar : Renk.narKoyu)
        ..hat('M-7 8q4 3 8 0', Renk.murekkep, 2);
    },
    a: .12 * sin(t * .8) - .15 + 2 * pi * yumusak(oran(y, 1.5)),
    y: 2 * sin(t * 1.2),
  );
}

void _ufo(Canvas c, double t, double y) {
  final h = tepe(y, 2.1);
  if (h > 0) {
    c.drawPath(
      Path()
        ..moveTo(-15, 8)
        ..lineTo(15, 8)
        ..lineTo(15 + 20 * h, 8 + 46 * h)
        ..lineTo(-15 - 20 * h, 8 + 46 * h)
        ..close(),
      boya(const Color(0x73BFB5FF)),
    );
    c.grup(() => c.yildiz(0, 0, 8), y: 44 - 30 * h, a: y * 4);
  }
  c.grup(
    () {
      c
        ..grup(() {
          c
            ..ov(0, -12, 11, 13, const Color(0xFF8BE07A))
            ..cizgi(0, -24, 3 * sin(t * 3), -32, const Color(0xFF5DBB4C), 2.5)
            ..da(3 * sin(t * 3), -33, 3, Renk.nar);
          goz(c, -4.5, -14, 2.8, kirp(t, ara: 2.4));
          goz(c, 4.5, -14, 2.8, y >= 0 && y < .9 ? .15 : kirp(t, ara: 2.4));
          c.hat('M-4-7q4 4 8 0', Renk.murekkep, 2);
        }, y: -3 * h)
        ..y('M-20-4q0-28 20-28t20 28z', const Color(0x4DBFF0FF))
        ..drawPath(yol('M-20-4q0-28 20-28t20 28'), kalem(const Color(0xCCFFFFFF), 2.5))
        ..ov(0, 2, 42, 12, const Color(0xFFA99CF0))
        ..y('M-42 2a42 12 0 0 0 84 0q-40 9-84 0z', const Color(0xFF7C6BE0))
        ..ov(0, -3, 24, 5, const Color(0xFFD9D2FF));
      for (var i = 0; i < 5; i++) {
        c.da(-28.0 + i * 14, 5 + (i == 2 ? 2 : (i.isOdd ? 1.3 : 0)), 2.8, ((t * (y >= 0 ? 12 : 4)).floor() + i) % 3 == 0 ? Renk.gunes : Colors.white);
      }
    },
    a: .1 * sin(t * 1.4) + .3 * sal(y),
    y: -12 * h,
  );
}

void _halkali(Canvas c, double t, double y) {
  const r = 27.0;
  c.grup(
    () {
      final a = -.28 + .05 * sin(t) + .7 * sal(y, hiz: 9);
      c
        ..grup(() => c.drawPath(yol('M-46 0a46 11 0 0 1 92 0'), kalem(const Color(0xFFBFF0FF), 6)), a: a)
        ..da(0, 0, r, const Color(0xFFFF8FA8))
        ..save()
        ..clipPath(yol('M-27 0a27 27 0 1 0 54 0a27 27 0 1 0-54 0z'));
      for (var i = 0; i < 4; i++) {
        final u = ((t * .35 + i * .5 + 3 * yumusak(oran(y, 1.8))) % 2) - 1;
        c.ov(u * 34, -14.0 + i * 9, 12, 2.8, const Color(0xFFE8708C));
      }
      c
        ..restore()
        ..y('M11-24.700a27 27 0 0 1-24 49 32 32 0 0 0 24-49z', const Color(0x66C9506E));
      goz(c, -8, 0, 2.6, kirp(t, faz: 1));
      goz(c, 6, 0, 2.6, kirp(t, faz: 1));
      c
        ..hat('M-5 6q4 4 8 0', Renk.murekkep, 2)
        ..grup(() => c.drawPath(yol('M-46 0a46 11 0 0 0 92 0'), kalem(const Color(0xFFD9F6FF), 6.5)), a: a);
      // Küçük uydusu çevresinde döner
      final m = t * 1.1;
      c.da(40 * cos(m), -34 + 8 * sin(m), 5, Renk.gunes);
    },
    sx: 1 + .1 * sal(y),
    y: 2 * sin(t * 1.1),
  );
}

void _kuyruklu(Canvas c, double t, double y) {
  // Dokununca büyük bir tur atar
  final v = yumusak(oran(y, 1.6)), a = 2 * pi * v, x = 34 * sin(a) * (y >= 0 ? 1 : 0), yy = -22 * (1 - cos(a));
  for (var i = 7; i >= 1; i--) {
    final g = a - i * .17 * (y >= 0 ? 1 : 0), d = y >= 0 && v > 0 && v < 1;
    final qx = d ? 34 * sin(max(0.0, g)) + (g < 0 ? i * 2.0 : 0) : 4 + i * 6.5, qy = d ? -22 * (1 - cos(max(0.0, g))) : -i * 3.6 + 2.2 * sin(t * 4 - i * .8);
    c.da(qx, qy, 11 - i * 1.25, Color.lerp(const Color(0xFFFFE48A), const Color(0xFFFF9A3D), i / 7)!.withValues(alpha: 1 - i * .1));
  }
  c.grup(
    () {
      c.yildiz(0, 0, 21);
      goz(c, -5, -1, 2.7, kirp(t, faz: .9));
      goz(c, 5, -1, 2.7, kirp(t, faz: .9));
      c
        ..hat('M-4 5q4 4 8 0', Renk.murekkep, 2.2)
        ..ov(-10, 4, 2.6, 1.8, const Color(0xFFFF9A3D))
        ..ov(10, 4, 2.6, 1.8, const Color(0xFFFF9A3D));
    },
    x: x - 12,
    y: yy + 8,
    a: .14 * sin(t * 1.6) + a,
  );
}

void _ay(Canvas c, double t, double y) {
  final uyanik = y >= 0;
  c.grup(
    () {
      c
        ..y('M10-34a35 35 0 1 0 22 48 30 30 0 0 1-22-48z', const Color(0xFFFFE48A))
        ..y('M32 14a35 35 0 0 1-54 10 40 40 0 0 0 40-9 30 30 0 0 0 14-1z', const Color(0xFFF2C14A))
        ..da(-22, -8, 4, const Color(0xFFF2CC6A))
        ..da(-14, 16, 3, const Color(0xFFF2CC6A));
      if (uyanik) {
        goz(c, -9, -3, 3.4, 1);
        c.ov(-2, 8, 4, 5 * tepe(y, 1.2).clamp(.2, 1.0), const Color(0xFF8E2130));
      } else {
        c
          ..hat('M-14-3q4 4 8 0', Renk.murekkep, 2.6)
          ..hat('M-5 7q3 2 5-1', Renk.murekkep, 2.2);
      }
      c
        ..ov(-14, 5, 4, 2.6, const Color(0xFFFF9C8B))
        // Gece başlığı
        ..grup(
          () {
            c
              ..y('M-20 2q2-26 26-22 16 4 14 22l-6 1q-6-9-12-9 2 5-2 10z', Renk.nar)
              ..da(15 + 2 * sin(t * 2), 4, 5, Colors.white)
              ..kutu(-23, -2, 26, 8, 4, Colors.white);
          },
          x: 2,
          y: -28 + zipla(y, 20),
          a: -.45 + .05 * sin(t * 1.4) + .3 * sal(y),
        );
    },
    a: .06 * sin(t * .9) + .25 * sal(y),
    y: 2 * sin(t * .9),
  );
  if (!uyanik) {
    for (var i = 0; i < 3; i++) {
      final u = (t * .35 + i / 3) % 1;
      c.grup(() => yaziCiz(c, 'z', 20, Colors.white, Offset.zero), x: 12 + 18 * u + 4 * sin(u * 8), y: 2 - 34 * u, sx: (.4 + .7 * u) * (u > .8 ? (1 - u) * 5 : 1));
    }
  }
}

void _arac(Canvas c, double t, double y) {
  final aci = (t - 10) * 2.4, b = 1.3 * sin(t * 5) + zipla(y, 20);
  c.ov(0, 22, 36, 5, const Color(0x401C1560));
  c.grup(
    () {
      c
        ..grup(
          () {
            c
              ..cizgi(0, 0, 0, -24, Renk.golge, 3.5)
              ..y('M-9-29q9 7 18 0-1 9-9 9t-9-9z', const Color(0xFFFF9A3D));
          },
          x: -19,
          y: -8,
          a: .25 * sin(t * 1.5) + 2 * sin(y < 0 ? 0 : y * 9) * .3 * (1 - oran(y, 1.5)),
        )
        ..y('M-4-8q0-22 17-22t17 22z', const Color(0x80BFF0FF))
        ..grup(() => kediBasi(c, t), x: 13, y: -15 + zipla(y - .1, 5), sx: .72)
        ..drawPath(yol('M-4-8q0-22 17-22t17 22'), kalem(Colors.white, 3))
        ..kutu(-33, -9, 68, 17, 8, Colors.white)
        ..y('M-33 0h68v0q0 8-8 8h-52q-8 0-8-8z', Renk.golge)
        ..kutu(-26, -5, 14, 7, 3, Renk.nar)
        ..da(33, -2, 3.5, sin(t * 4) > 0 ? Renk.gunes : Renk.gunesKoyu);
    },
    y: b,
    a: .03 * sin(t * 3.1) - .15 * tepe(y, .5),
  );
  for (final x in const <double>[-22.0, 2, 25]) {
    tekerlek(c, x, 12 + sin(t * 7 + x) + zipla(y - .03, 20), 9, aci);
  }
}

// ---------------------------------------------------------------- 4: buluş şehri

List<Surpriz> _sehir(Yerlesim y) => [
  Surpriz('Robot', y.bosYer(0) + const Offset(0, 4), _robot, r: 48, ses: Efekt.dokun, sure: 2),
  Surpriz('Dişli çarklar', y.bosYer(1), _carklar, r: 50, ses: Efekt.dokun, sure: 2.2),
  Surpriz('Sıcak hava balonu', y.bosYer(2), _havaBalonu, r: 48, ses: Efekt.roket, sure: 2.2, konum: (t) => y.bosYer(2) + Offset(6 * sin(t * .5), 5 * sin(t * .8))),
  Surpriz('Fikir ampulü', y.bosYer(3), _ampul, r: 44, ses: Efekt.yildiz, sure: 1.9),
  Surpriz('Uçan kargo robotu', y.bosYer(4), _drone, r: 46, ses: Efekt.roket, sure: 2, konum: (t) => y.bosYer(4) + Offset(10 * sin(t * .8), 4 * sin(t * 1.7))),
  Surpriz('Guguklu saat', y.bosYer(5) + const Offset(0, 4), _saat, r: 48, ses: Efekt.cikcik, sure: 2),
  Surpriz('Parlak fikir', y.bosYer(6), _ampul, r: 44, ses: Efekt.yildiz, sure: 1.9),
  Surpriz('Şehir balonu', y.bosYer(7), _havaBalonu, r: 48, ses: Efekt.roket, sure: 2.2),
  Surpriz('Yardımcı robot', y.bosYer(8), _robot, r: 48, ses: Efekt.dokun, sure: 2),
  Surpriz('Kedinin arabası', Offset(y.w * .5, y.h - 50), _araba, r: 46, ses: Efekt.miyav, sure: 1.5, konum: _gecen(y, 60, 42, 50)),
];

void _robot(Canvas c, double t, double y) {
  final d = y >= 0 ? sin(y * 11) * (1 - oran(y, 2)) : 0.0;
  c.ov(0, 42, 28, 5, const Color(0x401C2B5A));
  c.grup(
    () {
      c
        ..kutu(-13, 28, 10, 13, 4, const Color(0xFF8C97B5))
        ..kutu(4, 28, 10, 13, 4, const Color(0xFF6E7AA0))
        ..grup(
          () {
            c
              ..hat('M0 0q-9 5-8 15', const Color(0xFF8C97B5), 6)
              ..da(-8, 18, 5.5, Renk.gunes);
          },
          x: -19,
          y: 8,
          a: .15 * sin(t * 1.8) + (y >= 0 ? 1.6 * tepe(y, 2) + .5 * d : 0),
        )
        ..grup(
          () {
            c
              ..hat('M0 0q9 5 8 15', const Color(0xFF6E7AA0), 6)
              ..da(8, 18, 5.5, Renk.gunes);
          },
          x: 19,
          y: 8,
          a: -.15 * sin(t * 1.8) - (y >= 0 ? 1.6 * tepe(y, 2) - .5 * d : 0),
        )
        ..kutu(-20, 0, 40, 30, 9, const Color(0xFF7FDCEB))
        ..y('M6 0h5q9 0 9 9v12q0 9-9 9h-16q14-10 11-30z', const Color(0xFF4CC6DA))
        ..kutu(-13, 7, 18, 14, 4, Colors.white)
        ..hat('M-10 ${15 + (2 * sin(t * 6)).round()}l3-${3 + (2 * sin(t * 6)).round()} 3 4 3-4 3 2', Renk.nar, 2)
        ..da(12, 11, 3, sin(t * 4) > 0 ? Renk.nar : Renk.narKoyu)
        ..da(12, 20, 3, sin(t * 4) < 0 ? Renk.gunes : Renk.gunesKoyu)
        ..grup(() {
          // Yaylı boyun
          final u = 14 * tepe(y, 1.2).abs();
          if (u > 1) c.hat('M-4 2l8-3-8-3 8-3-8-3', const Color(0xFF8C97B5), 2.5);
          c.grup(() {
            c
              ..cizgi(0, -28, 2 * sin(t * 3), -37, const Color(0xFF8C97B5), 3)
              ..da(2 * sin(t * 3), -39, 4, sin(t * 4) > 0 ? Renk.nar : const Color(0xFFFF9C8B))
              ..kutu(-27, -18, 6, 10, 3, const Color(0xFF8C97B5))
              ..kutu(21, -18, 6, 10, 3, const Color(0xFF6E7AA0))
              ..kutu(-23, -29, 46, 30, 11, Colors.white)
              ..y('M10-29h2q11 0 11 11v8q0 11-11 11h-14q18-12 12-30z', Renk.golge)
              ..kutu(-17, -23, 34, 18, 8, Renk.murekkep);
            final g = kirp(t, ara: 2.8);
            if (y >= 0) {
              c
                ..hat('M-11-13q3-5 6 0', const Color(0xFF8BE0A0), 3)
                ..hat('M5-13q3-5 6 0', const Color(0xFF8BE0A0), 3);
            } else {
              c
                ..ov(-8 + 1.5 * sin(t * .8), -14, 3.6, 4.4 * g, const Color(0xFF8BE0A0))
                ..ov(8 + 1.5 * sin(t * .8), -14, 3.6, 4.4 * g, const Color(0xFF8BE0A0));
            }
          }, y: -u);
        }, a: .05 * sin(t * 1.2) + .16 * d);
    },
    y: zipla(y, 8),
    a: .12 * d,
  );
}

void _carklar(Canvas c, double t, double y) {
  final a = (t - 10) * .5 + 2 * pi * Curves.easeInOutSine.transform(oran(y, 2.2));
  c
    ..grup(() => disli(c, 33, a, Renk.yaprak, Colors.white), x: -15, y: 6)
    ..grup(() => disli(c, 22, -a * 1.5 + .39, Renk.gunes, Renk.murekkep), x: 29, y: -20)
    ..grup(() => disli(c, 17, -a * 2 + .2, const Color(0xFF7FDCEB), Renk.murekkep), x: 27, y: 29);
  goz(c, -20, 3, 2.4, kirp(t));
  goz(c, -10, 3, 2.4, kirp(t));
  c.hat('M-19 10q4 3 8 0', Renk.murekkep, 2);
}

void _havaBalonu(Canvas c, double t, double y) {
  final h = tepe(y, 2.1);
  c.grup(
    () {
      c
        ..cizgi(-13, 10, -8, 27, const Color(0xFF7A4420), 2)
        ..cizgi(13, 10, 8, 27, const Color(0xFF7A4420), 2);
      if (h > .05 || sin(t * 1.3) > .8) c.grup(() => c.y('M-4 0q-3-8 4-14 7 6 4 14z', Renk.gunes), y: 24, sy: .6 + h * .7 + .2 * sin(t * 20), sx: 1);
      c
        ..grup(() => kediBasi(c, t, egim: .1 * sin(t * 1.7)), y: 23, sx: .72)
        ..kutu(-11, 27, 22, 15, 4, const Color(0xFFA8612F))
        ..kutu(-13, 26, 26, 5, 2.5, const Color(0xFFD98B3A))
        ..esnek(-.05 * h + .015 * sin(t * 2), () {
          c
            ..y('M-31-16C-31-40-16-50 0-50s31 10 31 34C31 0 18 8 12 14h-24C-18 8-31 0-31-16z', const Color(0xFF2A9FE8))
            ..y('M-17-45.500Q-24-20-12 14h7Q-12-22-5-49.800-12-49-17-45.500z', Colors.white)
            ..y('M17-45.500Q24-20 12 14h-7Q12-22 5-49.800 12-49 17-45.500z', Renk.golge)
            ..y('M-5-49.800Q-12-22-5 14H5Q12-22 5-49.800q-5-.4-10 0z', Renk.nar)
            ..y('M19-44C27-38 31-29 31-16 31 0 18 8 12 14 24-6 26-26 19-44z', const Color(0xFF1579B8));
        }, dip: 14);
    },
    y: -18 * h,
    a: .07 * sin(t * .9) + .15 * sal(y, hiz: 7),
  );
}

void _ampul(Canvas c, double t, double y) {
  final parlak = y >= 0 ? 1.0 : (.5 + .5 * sin(t * 1.5)).clamp(.25, 1.0), b = 1 + .15 * sal(y);
  for (var i = 0; i < 8; i++) {
    c.grup(() => c.cizgi(0, -33 - 2 * sin(t * 4), 0, -39 - 8 * parlak * (y >= 0 ? 1.3 : .8), Colors.white.withValues(alpha: .35 + .65 * parlak), 4.5), y: -8, a: i * pi / 4 + (y >= 0 ? yumusak(y / 1.9) * pi / 2 : 0));
  }
  c.grup(
    () {
      c
        ..y('M-12 16h24v10q-2 8-12 8t-12-8z', const Color(0xFF8C97B5))
        ..hat('M-11 22h22M-10 28h20', const Color(0xFF6E7AA0), 2.5)
        ..y('M-11 17q0-8-8-14-8-7-8-14a27 27 0 0 1 54 0q0 7-8 14-8 6-8 14z', Color.lerp(const Color(0xFFFFF3C4), Renk.gunes, parlak)!)
        ..y('M13-34.500A27 27 0 0 1 27-11q0 7-8 14-8 6-8 14H0Q26-6 13-34.500z', const Color(0x40D99A00))
        ..hat('M-17-15q2-10 10-13', const Color(0xCCFFFFFF), 4);
      goz(c, -8, -8, 3, kirp(t, faz: 2));
      goz(c, 8, -8, 3, kirp(t, faz: 2));
      y >= 0 ? c.ov(0, 1, 4.5, 4.5, const Color(0xFF8E2130)) : c.hat('M-5 0q5 5 10 0', Renk.murekkep, 2.4);
    },
    sx: b,
    a: .07 * sin(t * 1.3) + .2 * sal(y),
    y: 2 + zipla(y, 9),
  );
}

void _drone(Canvas c, double t, double y) {
  final h = tepe(y, 1.9);
  c.grup(
    () {
      // Paket: dokununca ipiyle sarkıp geri çekilir
      c
        ..cizgi(-7, 4, -7, 16 + 20 * h, Renk.murekkep, 2)
        ..cizgi(7, 4, 7, 16 + 20 * h, Renk.murekkep, 2)
        ..grup(
          () {
            c
              ..kutu(-14, 0, 28, 22, 4, const Color(0xFFD98B3A))
              ..kutu(4, 0, 10, 22, 4, const Color(0xFFB87434))
              ..kutu(-3, 0, 6, 22, 0, Renk.nar)
              ..y('M0 0q-10-9-10-2 2 4 10 2zM0 0q10-9 10-2-2 4-10 2z', Renk.nar);
          },
          y: 15 + 20 * h,
          a: .1 * sin(t * 3),
        )
        ..hat('M-34-10Q0 4 34-10', const Color(0xFF8C97B5), 5)
        ..kutu(-17, -14, 34, 20, 10, Colors.white)
        ..y('M4-14h3q10 0 10 10t-10 10h-10q12-6 7-20z', Renk.golge)
        ..kutu(-11, -9, 22, 10, 5, Renk.murekkep);
      final g = kirp(t, ara: 2.6);
      c
        ..ov(-5, -4, 2.2, 2.8 * g, Renk.denizAcik)
        ..ov(5, -4, 2.2, 2.8 * g, Renk.denizAcik);
      for (final x in const <double>[-34.0, 34.0]) {
        final k = sin(t * 31 + x).abs();
        c
          ..cizgi(x, -10, x, -18, const Color(0xFF6E7AA0), 4)
          ..ov(x, -19, 19, 3.4, const Color(0x59FFFFFF))
          ..ov(x, -19, 4 + 14 * k, 2.6, Renk.nar)
          ..da(x, -19, 3, Renk.murekkep);
      }
    },
    a: .12 * cos(t * .8) + 2 * pi * (y >= 0 && y > .9 ? yumusak((y - .9) / .9) : 0),
    y: -6 * h,
  );
}

void _saat(Canvas c, double t, double y) {
  final cik = y < 0 ? 0.0 : (y < 1.5 ? Curves.easeOutBack.transform((y / .3).clamp(0.0, 1.0)) : 1 - yumusak((y - 1.5) / .4));
  c
    ..grup(
      () {
        c
          ..cizgi(0, 0, 0, 24, const Color(0xFF7A4420), 3)
          ..da(0, 26, 6, Renk.gunes);
      },
      y: 20,
      a: .45 * sin(t * 2.4),
    )
    ..y('M-26-16h52v42h-52z', const Color(0xFFA8612F))
    ..y('M10-16h16v42h-16z', const Color(0xFF8A4E24))
    ..y('M-34-12L0-44l34 32q-2 6-8 3L0-32-26-9q-6 3-8-3z', Renk.nar)
    // Guguk kuşu
    ..da(0, -18, 7.5, Renk.murekkep);
  if (cik > .02) {
    c.grup(
      () {
        c
          ..da(0, 0, 9, const Color(0xFF7FDCEB))
          ..y('M-3-8q-2-7 4-8 0 4 1 8z', Renk.nar)
          ..y('M-4 2h8l-4 ${6 + (3 * sin(y * 20)).abs().round()}z', Renk.turuncu);
        goz(c, -4, -1, 1.9, 1);
        goz(c, 4, -1, 1.9, 1);
      },
      y: -18 - 10 * cik,
      sx: max(.01, cik) * 1.15,
      a: .25 * sin(y * 12),
    );
  }
  c
    ..da(0, 8, 17, Colors.white)
    ..da(0, 8, 14.5, const Color(0xFFFFF3E0));
  for (var i = 0; i < 12; i++) {
    final a = i * pi / 6;
    c.da(12 * sin(a), 8 - 12 * cos(a), i % 3 == 0 ? 1.5 : .8, Renk.murekkep);
  }
  final hizli = 4 * pi * yumusak(oran(y, 2));
  c
    ..grup(() => c.cizgi(0, 1, 0, -6, Renk.murekkep, 3.2), y: 8, a: 1.1 + (t - 10) * .05 + hizli / 2)
    ..grup(() => c.cizgi(0, 1, 0, -10, Renk.nar, 2.6), y: 8, a: -.9 + (t - 10) * .6 + hizli)
    ..da(0, 8, 2, Renk.murekkep);
}

void _araba(Canvas c, double t, double y) {
  final aci = (t - 10) * 4;
  c.ov(0, 21, 40, 5, const Color(0x401C2B5A));
  c.grup(
    () {
      for (var i = 0; i < 2; i++) {
        final u = (t * 1.1 + i / 2) % 1;
        c.da(-40 - u * 14, 8 - u * 6, 2 + u * 4, Colors.white.withValues(alpha: .7 * (1 - u)));
      }
      c
        ..y('M-20-8q4-22 18-22h8q12 0 18 22z', const Color(0xFFBFF0FF))
        ..grup(() => kediBasi(c, t, egim: -.06 + .05 * sin(t * 4)), x: 4, y: -18 + zipla(y - .06, 9), sx: .85)
        ..hat('M-20-8q4-22 18-22h8q12 0 18 22', Renk.nar, 5)
        ..kutu(-38, -10, 76, 24, 11, Renk.nar)
        ..y('M-38 2h76v2q0 10-11 10h-54q-11 0-11-10z', Renk.narKoyu)
        ..da(35, -1, 4, Renk.gunes)
        ..kutu(-38, -4, 6, 7, 3, const Color(0xFFFFD0C7))
        ..cizgi(-9, -3, -2, -3, Renk.narKoyu, 3);
    },
    y: .8 * sin(t * 14) + zipla(y, 15),
    a: -.12 * tepe(y, .5) + .05 * sal(y),
  );
  tekerlek(c, -20, 14 + zipla(y - .03, 13), 9, aci);
  tekerlek(c, 21, 14 + zipla(y - .05, 13), 9, aci);
}
