// Dünyaların durağan zeminleri ve üstteki gökyüzü şeridi.

import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../cekirdek/tema.dart';
import 'harita_cizim.dart';
import 'harita_motor.dart';

Color gokRengi(int sinif) => switch (sinif) {
  1 => Renk.denizAcik,
  2 => const Color(0xFFFFB59F),
  3 => const Color(0xFF231A68),
  _ => const Color(0xFFFFA48F),
};
Color yaziRengi(int sinif) => sinif == 3 ? Colors.white : Renk.murekkep;
Color zeminRengi(int sinif) => switch (sinif) {
  1 => Renk.deniz,
  2 => const Color(0xFF7FCB6E),
  3 => Renk.geceKoyu,
  _ => const Color(0xFFFF7D66),
};

/// Alt kenarı dalgalı gökyüzü şeridi
Path gokYolu(double w, double h, double dalga) {
  final p = Path()
    ..moveTo(0, 0)
    ..lineTo(w, 0)
    ..lineTo(w, h - dalga);
  final n = max(2, (w / 130).round()) * 2, g = w / n;
  for (var i = n - 1; i >= 0; i--) {
    p.quadraticBezierTo(g * (i + .5), h - dalga + (i.isEven ? -dalga : dalga), g * i, h - dalga);
  }
  return p..close();
}

/// Kaydırılan haritanın durağan katmanı (yol dahil)
class ZeminCizer extends CustomPainter {
  ZeminCizer(this.yer, this.acikSon);
  final Yerlesim yer;

  /// Bu durağa kadar olan yol parlak çizilir
  final int acikSon;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(yer.s);
    final w = yer.w, h = yer.h;
    canvas.drawRect(Rect.fromLTWH(0, 0, w, h), boya(zeminRengi(yer.sinif)));
    switch (yer.sinif) {
      case 1:
        _deniz(canvas, w, h);
      case 2:
        _vadi(canvas, w, h);
      case 3:
        _uzay(canvas, w, h);
      default:
        _sehir(canvas, w, h);
    }
    _yol(canvas);
  }

  void _yol(Canvas c) {
    for (var i = 0; i < yer.adet - 1; i++) {
      final acik = i < acikSon;
      for (var k = 0; k < yer.noktalar[i].length; k++) {
        final p = yer.noktalar[i][k];
        switch (yer.sinif) {
          case 2:
            c.grup(
              () {
                c
                  ..kutu(-4.5, -12, 9, 25, 3, const Color(0x331C2B5A))
                  ..kutu(-4.5, -13, 9, 24, 3, acik ? const Color(0xFFA8612F) : const Color(0xFFCFA77F));
              },
              x: p.dx,
              y: p.dy,
              a: yer.acilar[i][k],
            );
          case 3:
            c.yildiz(p.dx, p.dy, acik ? 7.5 : 5.5, acik ? Renk.gunes : const Color(0xFF8D81E0));
          default:
            c.da(p.dx, p.dy, 6.3, acik ? Colors.white : const Color(0xA6FFFFFF));
        }
      }
    }
  }

  void _deniz(Canvas c, double w, double h) {
    const koyu = Color(0xFF149DB7);
    for (var i = 0; i < yer.adet; i++) {
      final d = yer.duraklar[i];
      c.ov(w - d.dx, d.dy + 14, w * .27, 34, koyu);
    }
    _tepe(c, w, 0, 74, const Color(0xFF4CC6DA), ters: true);
    _tepe(c, w, h - 62, h, const Color(0xFF0F8CA5));
  }

  /// Dalgalı üst kenarlı dolgu; ters: alt kenarı dalgalı
  void _tepe(Canvas c, double w, double ust, double alt, Color renk, {bool ters = false, double faz = 0, double boy = 14}) {
    final p = Path(), y0 = ters ? alt - boy : ust + boy;
    p.moveTo(0, ters ? ust : alt);
    for (var x = 0.0; x <= w + 8; x += 8) {
      p.lineTo(x, y0 + boy * sin(x / w * 2 * pi * max(1, w / 420) + faz));
    }
    p
      ..lineTo(w + 8, ters ? ust : alt)
      ..close();
    c.drawPath(p, boya(renk));
  }

  void _vadi(Canvas c, double w, double h) {
    // Uzakta güneş ve dağlar
    c
      ..drawRect(Rect.fromLTWH(0, 0, w, 120), boya(const Color(0xFFFFB59F)))
      ..da(w * .32, 62, 46, const Color(0xFFFFD960));
    final n = (w / 110).ceil();
    for (var i = 0; i <= n; i++) {
      final x = i * 110.0 - 20, b = i.isEven ? 84.0 : 62.0;
      c
        ..drawPath(
          Path()
            ..moveTo(x - 78, 124)
            ..lineTo(x, 110 - b)
            ..lineTo(x + 78, 124)
            ..close(),
          boya(const Color(0xFFE77A6B)),
        )
        ..drawPath(
          Path()
            ..moveTo(x, 110 - b)
            ..lineTo(x + 78, 124)
            ..lineTo(x + 14, 124)
            ..close(),
          boya(const Color(0xFFCF5F55)),
        );
    }
    const renk = [Color(0xFF9AD77F), Color(0xFF7FCB6E), Color(0xFFF9CF63), Color(0xFF8ED279), Color(0xFF74C266), Color(0xFFF7C04A)];
    for (var i = yer.adet - 1; i >= 0; i--) {
      final y = i == yer.adet - 1 ? 88.0 : yer.duraklar[i].dy - yer.aralik * .62;
      final r = renk[(yer.adet - 1 - i) % 6];
      _tepe(c, w, y, h, r, faz: i * 2.2, boy: 16);
      // Tarla çizgileri ve çalılar
      if (i % 3 == 0) {
        for (var k = 0; k < 7; k++) {
          final x = w * (k + .5) / 7;
          c.kutu(x - 14, y + 48 + (k.isEven ? 0 : 15), 28, 5, 2.5, const Color(0x59FFFFFF));
        }
      } else {
        for (final f in const [.06, .5, .95]) {
          c
            ..ov(w * f, y + 40, 15, 9, const Color(0x3D268645))
            ..ov(w * f + 12, y + 43, 11, 7, const Color(0x3D268645));
        }
      }
    }
    // Ön planda ray
    c.drawRect(Rect.fromLTWH(0, h - 50, w, 50), boya(const Color(0xFFE59A15)));
    for (var x = 4.0; x < w; x += 24) {
      c.kutu(x, h - 41, 12, 12, 3, const Color(0xFFA8612F));
    }
    c.drawRect(Rect.fromLTWH(0, h - 44, w, 5.5), boya(const Color(0xFF7A4420)));
  }

  void _uzay(Canvas c, double w, double h) {
    for (var i = 0; i < yer.adet; i++) {
      final d = yer.duraklar[i];
      c.ov(w - d.dx, d.dy, w * .3, 52, const Color(0xFF362B90));
      c.ov(w - d.dx + 10, d.dy + 4, w * .2, 34, const Color(0xFF3F33A0));
    }
    final r = Random(4);
    for (var i = 0; i < 90; i++) {
      c.da(r.nextDouble() * w, r.nextDouble() * h, 1 + r.nextDouble() * 1.4, Colors.white.withValues(alpha: .35 + r.nextDouble() * .5));
    }
    _tepe(c, w, h - 92, h, const Color(0xFF43339E), faz: 2, boy: 12);
    _tepe(c, w, h - 58, h, Renk.gece, boy: 9);
    for (final (x, y, b) in const <(double, double, double)>[(.08, 22.0, 12.0), (.42, 14.0, 9.0), (.64, 30.0, 14.0), (.92, 16.0, 10.0)]) {
      c
        ..ov(w * x, h - y, b, b * .36, const Color(0xFF43339E))
        ..ov(w * x, h - y + 1.5, b * .76, b * .24, const Color(0xFF6D5BDB));
    }
  }

  void _sehir(Canvas c, double w, double h) {
    const renk = [Color(0xFFFF9480), Color(0xFFF26E58), Color(0xFFFF8A74), Color(0xFFE96753), Color(0xFFFF8A74), Color(0xFFE0604C)];
    final r = Random(7);
    for (var i = yer.adet - 1; i >= 0; i--) {
      final y = yer.duraklar[i].dy - 46;
      final p = Path()..moveTo(0, h);
      var x = 0.0;
      while (x < w) {
        final g = 34 + r.nextDouble() * 34, u = y + r.nextDouble() * 62;
        p
          ..lineTo(x, u)
          ..lineTo(x + g, u);
        x += g;
      }
      p
        ..lineTo(x, h)
        ..close();
      c.drawPath(p, boya(renk[i % 6]));
    }
    // Cadde
    c
      ..drawRect(Rect.fromLTWH(0, h - 66, w, 66), boya(Renk.gunes))
      ..drawRect(Rect.fromLTWH(0, h - 46, w, 46), boya(const Color(0xFF3A4A80)));
    for (var x = 8.0; x < w; x += 44) {
      c.kutu(x, h - 26, 24, 4.5, 2, Colors.white);
    }
  }

  @override
  bool shouldRepaint(ZeminCizer o) => o.yer != yer || o.acikSon != acikSon;
}
