// Ortak görsel efektler: parçacık patlaması ve yağan konfeti.

import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../cekirdek/tema.dart';

enum ParcacikSekli { konfeti, yildiz, daire }

/// Kurulunca bir kez patlar. Bir Stack içinde, patlama noktasında ortalanmış [boyut] karesine yerleştirilir.
class Patlama extends StatefulWidget {
  const Patlama({super.key, this.boyut = 240, this.renkler = const [Renk.gunes, Renk.nar, Renk.deniz, Renk.yaprak, Renk.gece], this.adet = 22, this.sekil = ParcacikSekli.konfeti, this.sure = const Duration(milliseconds: 900), this.tohum = 1});
  final double boyut;
  final List<Color> renkler;
  final int adet;
  final ParcacikSekli sekil;
  final Duration sure;
  final int tohum;

  @override
  State<Patlama> createState() => _PatlamaState();
}

class _PatlamaState extends State<Patlama> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: widget.sure)..forward();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
        child: RepaintBoundary(child: CustomPaint(size: Size.square(widget.boyut), painter: _PatlamaCizer(_c, widget))),
      );
}

class _PatlamaCizer extends CustomPainter {
  _PatlamaCizer(this.a, this.w) : super(repaint: a);
  final Animation<double> a;
  final Patlama w;

  @override
  void paint(Canvas canvas, Size size) {
    final r = Random(w.tohum), t = a.value;
    if (t >= 1) return;
    final m = size.center(Offset.zero), cap = size.shortestSide / 2;
    for (var i = 0; i < w.adet; i++) {
      final aci = 2 * pi * (i + r.nextDouble()) / w.adet, hiz = .45 + r.nextDouble() * .55, donus = r.nextDouble() * 9, b = cap * (.06 + r.nextDouble() * .06);
      final yol = Curves.easeOutCubic.transform(t) * cap * hiz;
      final p = m + Offset(cos(aci) * yol, sin(aci) * yol + cap * .5 * t * t);
      _parca(canvas, p, b, t * donus, w.sekil, w.renkler[i % w.renkler.length].withValues(alpha: (1 - t * t).clamp(0, 1)));
    }
  }

  @override
  bool shouldRepaint(_PatlamaCizer o) => false;
}

void _parca(Canvas c, Offset p, double b, double aci, ParcacikSekli s, Color renk) {
  final boya = Paint()..color = renk;
  c
    ..save()
    ..translate(p.dx, p.dy)
    ..rotate(aci);
  switch (s) {
    case ParcacikSekli.daire:
      c.drawCircle(Offset.zero, b * .7, boya);
    case ParcacikSekli.konfeti:
      c.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset.zero, width: b * 1.1, height: b * 1.8), Radius.circular(b * .3)), boya);
    case ParcacikSekli.yildiz:
      c.drawPath(yildizYolu(Offset.zero, b * 1.3), boya);
  }
  c.restore();
}

/// Beş köşeli yıldız
Path yildizYolu(Offset m, double r, {double ic = .52}) {
  final y = Path();
  for (var i = 0; i < 10; i++) {
    final d = i.isEven ? r : r * ic, a = i * pi / 5;
    final p = m + Offset(d * sin(a), -d * cos(a));
    i == 0 ? y.moveTo(p.dx, p.dy) : y.lineTo(p.dx, p.dy);
  }
  return y..close();
}

/// Ekranı kaplayan, sürekli yağan konfeti. "Hareketi azalt" açıksa durağandır.
class KonfetiYagmuru extends StatefulWidget {
  const KonfetiYagmuru({super.key, this.adet = 36});
  final int adet;

  @override
  State<KonfetiYagmuru> createState() => _KonfetiYagmuruState();
}

class _KonfetiYagmuruState extends State<KonfetiYagmuru> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(seconds: 9));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    hareketAz(context) ? _c.stop() : _c.repeat();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(child: RepaintBoundary(child: CustomPaint(size: Size.infinite, painter: _YagmurCizer(_c, widget.adet))));
}

class _YagmurCizer extends CustomPainter {
  _YagmurCizer(this.a, this.adet) : super(repaint: a);
  final Animation<double> a;
  final int adet;
  static const _renk = [Renk.gunes, Renk.nar, Renk.deniz, Renk.yaprak, Color(0xFFFF9C8B)];

  @override
  void paint(Canvas canvas, Size size) {
    final r = Random(5);
    for (var i = 0; i < adet; i++) {
      final x = r.nextDouble(), bas = r.nextDouble(), tur = 1 + r.nextInt(2), b = 6 + r.nextDouble() * 5;
      final y = (bas + a.value * tur) % 1;
      _parca(canvas, Offset(size.width * x + 16 * sin(2 * pi * (y * 2 + bas)), (size.height + 40) * y - 20), b, 2 * pi * (a.value * tur * 2 + bas), ParcacikSekli.konfeti, _renk[i % _renk.length]);
    }
  }

  @override
  bool shouldRepaint(_YagmurCizer o) => o.adet != adet;
}
