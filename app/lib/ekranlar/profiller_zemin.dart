// Profil ekranlarının canlı zemini: dönen güneş ışınları, tepeler, çiçekler ve dokununca tepki verenler.

import 'dart:async';
import 'dart:math';

import 'package:flutter/scheduler.dart';
import 'package:flutter/semantics.dart';
import 'package:material_ui/material_ui.dart';

import '../cekirdek/ses.dart';
import '../cekirdek/tema.dart';
import 'harita_cizim.dart';
import 'harita_motor.dart';
import 'harita_surprizler.dart';

/// Ekranın ortak saati. t: ortam saati ("hareketi azalt" açıksa donar), simdi: tepkilerin saati
class ZeminSaati extends ChangeNotifier {
  double t = 10, simdi = 0;
  double isinBas = -9;

  void _ilerle(double dt, bool az) {
    simdi += dt;
    if (!az) t += dt;
    notifyListeners();
  }
}

class GunesZemin extends StatefulWidget {
  const GunesZemin({super.key, required this.builder, this.tepeler = true, this.rakamlar = false, this.merkez = .36});
  final Widget Function(BuildContext, ZeminSaati) builder;
  final bool tepeler;

  /// Karşılama ekranındaki zıplayan rakam küpleri
  final bool rakamlar;
  final double merkez;

  @override
  State<GunesZemin> createState() => _GunesZeminState();
}

class _GunesZeminState extends State<GunesZemin> with SingleTickerProviderStateMixin {
  final _s = ZeminSaati();
  late final Ticker _tik = createTicker(_kare);
  Duration _son = Duration.zero;
  double _bitis = 0;
  bool _az = false;
  List<Surpriz> _canlilar = const [];
  Size? _boyut;
  bool? _rakamli;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _az = hareketAz(context);
    _uyandir();
  }

  void _uyandir() {
    if (_tik.isActive || (_az && _s.simdi >= _bitis)) return;
    _son = Duration.zero;
    unawaited(_tik.start());
  }

  void _kare(Duration g) {
    final dt = min((g - _son).inMicroseconds / 1e6, .05);
    _son = g;
    _s._ilerle(dt, _az);
    if (_az && _s.simdi >= _bitis) _tik.stop();
  }

  @override
  void dispose() {
    _tik.dispose();
    _s.dispose();
    super.dispose();
  }

  void _kur(Size b) {
    if (_boyut == b && _rakamli == widget.rakamlar) return;
    _boyut = b;
    _rakamli = widget.rakamlar;
    final w = b.width, h = b.height, k = (w / 390).clamp(.9, 1.5);
    Surpriz kup(String y, double x, double yy, Color r, Color a, double boy) => Surpriz('$y küpü', Offset(w * x, h * yy), (c, t, d) => c.grup(() => _kup(c, t + x * 9, d, y, r, a), sx: boy * k), r: 34 * k, sure: 1.3);
    _canlilar = [
      if (widget.tepeler) ...[
        Surpriz(
          'Çiçekler',
          Offset(w * .13, h - 92 * k),
          (c, t, d) => c.grup(() => cicekler(c, t, d), sx: .95 * k),
          r: 44 * k,
          ses: Efekt.cikcik,
          sure: 2,
        ),
        Surpriz('Koyun', Offset(w * .87, h - 92 * k), (c, t, d) => c.grup(() => koyun(c, t, d), sx: .95 * k), r: 42 * k, sure: 1.3),
      ],
      if (widget.rakamlar) ...[kup('1', .13, .40, Renk.nar, Renk.narKoyu, 1), kup('2', .88, .385, const Color(0xFF2A9FE8), const Color(0xFF1579B8), 1.05), kup('3', .88, .60, Renk.gece, Renk.geceKoyu, .9), kup('+', .12, .61, Renk.yaprak, Renk.yaprakKoyu, .9)],
    ];
  }

  void _dokun(Offset p) {
    Surpriz? en;
    for (final x in _canlilar) {
      if ((x.ev - p).distance < x.r && (en == null || (x.ev - p).distance < (en.ev - p).distance)) en = x;
    }
    if (en != null) {
      _oynat(en);
    } else if (_s.simdi - _s.isinBas > 1.6) {
      // Boş yere dokununca güneş hızla döner
      _s.isinBas = _s.simdi;
      _bitis = max(_bitis, _s.simdi + 1.6);
      _uyandir();
    }
  }

  void _oynat(Surpriz x) {
    if (!x.basla(_s.simdi)) return;
    _bitis = max(_bitis, _s.simdi + x.sure);
    _uyandir();
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, k) {
      _kur(k.biggest);
      return Stack(
        fit: StackFit.expand,
        children: [
          RepaintBoundary(child: CustomPaint(painter: _IsinCizer(_s, widget.merkez))),
          if (widget.tepeler) const RepaintBoundary(child: CustomPaint(painter: _TepeCizer())),
          GestureDetector(
            excludeFromSemantics: true,
            behavior: HitTestBehavior.opaque,
            onTapUp: (d) => _dokun(d.localPosition),
            child: RepaintBoundary(child: CustomPaint(painter: _CanliCizer(_s, _canlilar, _oynat))),
          ),
          widget.builder(context, _s),
        ],
      );
    },
  );
}

void _kup(Canvas c, double t, double y, String yaziSi, Color on, Color alt) {
  final z = 5 * sin(t * 1.7) + zipla(y, 46);
  c.ov(0, 36, 22 + z * .12, 4.5, const Color(0x261C2B5A));
  c.grup(
    () => c.esnek(.03 * sin(t * 3.4) + .22 * sal(y), () {
      c
        ..kutu(-24, -24, 48, 52, 14, alt)
        ..kutu(-24, -24, 48, 47, 14, on)
        ..ov(-13, -16, 6, 3, const Color(0x66FFFFFF));
      yaziCiz(c, yaziSi, 34, Colors.white, const Offset(0, 1));
    }, dip: 26),
    y: z,
    a: .1 * sin(t * 1.2) + 2 * pi * yumusak(oran(y, .6)) * (y >= 0 ? 1 : 0),
  );
}

class _IsinCizer extends CustomPainter {
  _IsinCizer(this.s, this.merkez) : super(repaint: s);
  final ZeminSaati s;
  final double merkez;
  static Path? _isinlar;

  static Path _kur() {
    final p = Path();
    for (var i = 0; i < 24; i++) {
      final a = i * pi / 12;
      p
        ..moveTo(0, 0)
        ..lineTo(1000 * cos(a), 1000 * sin(a))
        ..lineTo(1000 * cos(a + pi / 24), 1000 * sin(a + pi / 24))
        ..close();
    }
    return p;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final h = (s.simdi - s.isinBas) / 1.6, ek = h < 0 || h > 1 ? 0.0 : pi / 6 * 5 * yumusak(h);
    canvas
      ..drawRect(Offset.zero & size, boya(Renk.gunes))
      ..save()
      ..clipRect(Offset.zero & size)
      ..translate(size.width / 2, size.height * merkez)
      ..rotate((s.t - 10) * .05 + ek)
      ..scale(size.longestSide / 900)
      ..drawPath(_isinlar ??= _kur(), boya(const Color(0xFFFFD960)))
      ..restore();
  }

  @override
  bool shouldRepaint(_IsinCizer o) => o.merkez != merkez;
}

class _TepeCizer extends CustomPainter {
  const _TepeCizer();

  @override
  void paint(Canvas canvas, Size size) {
    final k = size.width / 390, d = (k).clamp(.9, 1.5);
    canvas
      ..translate(0, size.height - 104 * d)
      ..scale(k, d)
      ..y('M0 0q100-50 210-16t180-14v134H0z', Renk.yaprak)
      ..y('M0 50q120-40 240-10t150-12v76H0z', Renk.yaprakKoyu);
  }

  @override
  bool shouldRepaint(_TepeCizer o) => false;
}

class _CanliCizer extends CustomPainter {
  _CanliCizer(this.s, this.canlilar, this.oynat) : super(repaint: s);
  final ZeminSaati s;
  final List<Surpriz> canlilar;
  final ValueChanged<Surpriz> oynat;

  @override
  void paint(Canvas canvas, Size size) {
    for (final x in canlilar) {
      canvas.grup(() => x.ciz(canvas, s.t, x.yas(s.simdi)), x: x.ev.dx, y: x.ev.dy);
    }
  }

  @override
  SemanticsBuilderCallback get semanticsBuilder =>
      (_) => [
        for (final x in canlilar)
          CustomPainterSemantics(
            rect: Rect.fromCircle(center: x.ev, radius: max(24, x.r)),
            properties: SemanticsProperties(label: x.etiket, button: true, onTap: () => oynat(x), textDirection: TextDirection.ltr),
          ),
      ];

  @override
  bool shouldRepaint(_CanliCizer o) => o.canlilar != canlilar;

  @override
  bool shouldRebuildSemantics(_CanliCizer oldDelegate) => oldDelegate.canlilar != canlilar;
}

/// Harfleri sırayla dalgalanan büyük başlık; her satır ayrı verilir
class DalgaliBaslik extends StatelessWidget {
  const DalgaliBaslik(this.satirlar, this.saat, {super.key, this.boy = 42});
  final List<String> satirlar;
  final ZeminSaati saat;
  final double boy;

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    label: satirlar.join(' '),
    child: CustomPaint(size: Size(double.infinity, boy * 1.05 * satirlar.length + boy * .2), painter: _BaslikCizer(satirlar, saat, boy, hareketAz(context))),
  );
}

class _BaslikCizer extends CustomPainter {
  _BaslikCizer(this.satirlar, this.s, this.boy, this.az) : super(repaint: s);
  final List<String> satirlar;
  final ZeminSaati s;
  final double boy;
  final bool az;
  late final List<List<(TextPainter, double)>> _harfler = [
    for (final l in satirlar)
      () {
        // Harf yerleri bütün satırdan okunur; harf araları bozulmaz
        final tam = TextPainter(
          text: TextSpan(text: l, style: yazi(boy, satir: 1)),
          textDirection: TextDirection.ltr,
        )..layout();
        return [
          for (var i = 0; i < l.length; i++)
            if (l[i] != ' ')
              (
                TextPainter(
                  text: TextSpan(text: l[i], style: yazi(boy, satir: 1)),
                  textDirection: TextDirection.ltr,
                )..layout(),
                tam.getOffsetForCaret(TextPosition(offset: i), Rect.zero).dx - tam.width / 2,
              ),
        ];
      }(),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    var no = 0;
    for (var l = 0; l < satirlar.length; l++) {
      for (final (tp, x) in _harfler[l]) {
        final giris = az ? 1.0 : ((s.simdi - no * .035) / .45).clamp(0.0, 1.0);
        final dalga = az ? 0.0 : pow(max(0.0, sin(s.t * 1.5 - no * .28)), 6).toDouble();
        final o = Curves.easeOutBack.transform(giris);
        no++;
        if (o <= 0) continue;
        canvas
          ..save()
          ..translate(size.width / 2 + x + tp.width / 2, boy * .2 + boy * 1.05 * l + boy - 7 * dalga)
          ..scale(o * (1 - .05 * dalga), o * (1 + .1 * dalga));
        tp.paint(canvas, Offset(-tp.width / 2, -boy));
        canvas.restore();
      }
    }
  }

  @override
  bool shouldRepaint(_BaslikCizer o) => o.boy != boy || o.satirlar.join() != satirlar.join();
}
