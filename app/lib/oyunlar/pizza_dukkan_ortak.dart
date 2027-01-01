// Pizza ve dükkân sahnelerinin ortak hareket altyapısı: yaylar, tek saatli motor, parçacıklar, yazı deposu, düğmeler.

import 'dart:math';

import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

import '../cekirdek/tema.dart';

/// Sönümlü yay: hedefe aşarak varır. "Hareketi azalt" açıksa aşmadan ve hızlı varır.
class Yay {
  Yay(this.x, {double? hedef, this.k = 230, this.c = 15, this.hassas = .002}) : h = hedef ?? x;
  double x, h, k, c, hassas;
  double v = 0;

  void adim(double dt, bool az) {
    if (az) {
      v = 0;
      x += (h - x) * (1 - exp(-16 * dt));
      if ((h - x).abs() < hassas) x = h;
      return;
    }
    v += ((h - x) * k - v * c) * dt;
    x += v * dt;
    if ((h - x).abs() < hassas && v.abs() < hassas * 12) {
      x = h;
      v = 0;
    }
  }

  bool get durgun => x == h && v == 0;
  void otur(double d) {
    x = h = d;
    v = 0;
  }
}

/// İki eksenli yay (piksel)
class Yay2 {
  Yay2(Offset p, {double k = 190, double c = 19}) : _x = Yay(p.dx, k: k, c: c, hassas: .25), _y = Yay(p.dy, k: k, c: c, hassas: .25);
  final Yay _x, _y;
  Offset get p => Offset(_x.x, _y.x);
  Offset get hedef => Offset(_x.h, _y.h);
  Offset get hiz => Offset(_x.v, _y.v);
  set hedef(Offset o) {
    _x.h = o.dx;
    _y.h = o.dy;
  }

  void it(Offset v) {
    _x.v += v.dx;
    _y.v += v.dy;
  }

  void sertlik(double k, double c) {
    _x.k = _y.k = k;
    _x.c = _y.c = c;
  }

  void adim(double dt, bool az) {
    _x.adim(dt, az);
    _y.adim(dt, az);
  }

  bool get durgun => _x.durgun && _y.durgun;
  void otur(Offset p) {
    _x.otur(p.dx);
    _y.otur(p.dy);
  }
}

/// Sahnenin tek saati. Çizerler bunu dinler; sahne içi gecikmeler de bu saatle çalışır,
/// böylece sahne kapanınca bekleyen zamanlayıcı kalmaz.
class Motor extends ChangeNotifier {
  Motor(TickerProvider v, {required this.adim, required this.durgun}) {
    _tik = v.createTicker(_tikla);
  }

  final void Function(double dt) adim;

  /// Hareket bitti mi? Yalnızca "hareketi azalt" açıkken saati durdurmak için sorulur.
  final bool Function() durgun;
  late final Ticker _tik;
  Duration _son = Duration.zero;
  double t = 0;
  bool az = false;
  final List<(double, VoidCallback)> _isler = [];

  /// Kendiliğinden süren hareketlerin zamanı: "hareketi azalt" açıkken donar
  double get ct => az ? 0 : t;

  void sonra(double saniye, VoidCallback f) {
    _isler.add((t + saniye, f));
    uyandir();
  }

  void uyandir() {
    if (_tik.isActive) return;
    _son = Duration.zero;
    _tik.start();
  }

  void _tikla(Duration d) {
    var kalan = min((d - _son).inMicroseconds / 1e6, .7);
    _son = d;
    while (kalan > 1e-6) {
      final dt = min(kalan, 1 / 60);
      kalan -= dt;
      t += dt;
      for (var i = 0; i < _isler.length;) {
        if (_isler[i].$1 <= t) {
          _isler.removeAt(i).$2();
        } else {
          i++;
        }
      }
      adim(dt);
    }
    notifyListeners();
    if (az && _isler.isEmpty && durgun()) _tik.stop();
  }

  @override
  void dispose() {
    _tik.dispose();
    _isler.clear();
    super.dispose();
  }
}

enum Zerre { kirinti, un, kivilcim, yildiz, peynir }

class _Parca {
  _Parca(this.p, this.v, this.omur, this.boy, this.renk, this.tur, this.donus);
  Offset p, v;
  double yas = 0;
  final double omur, boy, donus;
  final Color renk;
  final Zerre tur;
}

/// Çizerin içinde yaşayan hafif parçacıklar
class Zerreler {
  final _r = Random(7);
  final List<_Parca> _p = [];
  final _boya = Paint();
  static final Path _yildiz = _yildizYolu();

  static Path _yildizYolu() {
    final y = Path();
    for (var i = 0; i < 10; i++) {
      final d = i.isEven ? 1.0 : .52, a = i * pi / 5;
      i == 0 ? y.moveTo(d * sin(a), -d * cos(a)) : y.lineTo(d * sin(a), -d * cos(a));
    }
    return y..close();
  }

  bool get bos => _p.isEmpty;

  void sac(Offset m, int adet, Zerre tur, {double hiz = 150, double boy = 5, List<Color> renkler = const [Color(0xFFD98B3A), Color(0xFFFFD45E)], double yayilma = 2 * pi, double yon = -pi / 2}) {
    for (var i = 0; i < adet && _p.length < 110; i++) {
      final a = yon + (_r.nextDouble() - .5) * yayilma, h = hiz * (.35 + _r.nextDouble() * .75);
      _p.add(_Parca(m, Offset(cos(a) * h, sin(a) * h), (tur == Zerre.un ? .9 : .6) + _r.nextDouble() * .4, boy * (.6 + _r.nextDouble() * .7), renkler[i % renkler.length], tur, (_r.nextDouble() - .5) * 12));
    }
  }

  void adim(double dt) {
    for (final e in _p) {
      e.yas += dt;
      final surtunme = e.tur == Zerre.un ? 3.2 : 1.0, cekim = switch (e.tur) { Zerre.un => -12.0, Zerre.kivilcim => -60.0, Zerre.yildiz => 190.0, _ => 620.0 };
      e.v = Offset(e.v.dx * (1 - surtunme * dt), e.v.dy * (1 - surtunme * dt) + cekim * dt);
      e.p += e.v * dt;
    }
    _p.removeWhere((e) => e.yas >= e.omur);
  }

  void ciz(Canvas c) {
    for (final e in _p) {
      final o = e.yas / e.omur, alfa = (1 - o * o).clamp(0.0, 1.0);
      switch (e.tur) {
        case Zerre.un:
          c.drawCircle(e.p, e.boy * (1 + o * 1.8), _boya..color = e.renk.withValues(alpha: alfa * .6));
        case Zerre.kivilcim || Zerre.peynir:
          c.drawCircle(e.p, e.boy * (1 - o * .7), _boya..color = e.renk);
        case Zerre.kirinti:
          c
            ..save()
            ..translate(e.p.dx, e.p.dy)
            ..rotate(e.donus * e.yas)
            ..drawRRect(RRect.fromRectXY(Rect.fromCenter(center: Offset.zero, width: e.boy * 1.7, height: e.boy * 1.2), e.boy * .4, e.boy * .4), _boya..color = e.renk.withValues(alpha: alfa))
            ..restore();
        case Zerre.yildiz:
          c
            ..save()
            ..translate(e.p.dx, e.p.dy)
            ..rotate(e.donus * e.yas)
            ..scale(e.boy * 1.5 * (1 - o * .5))
            ..drawPath(_yildiz, _boya..color = e.renk.withValues(alpha: alfa))
            ..restore();
      }
    }
  }
}

/// Çizerlerde kullanılan yazıların önbelleği
class YaziDeposu {
  final Map<String, TextPainter> _d = {};

  TextPainter al(String s, double boy, {Color renk = Renk.murekkep}) =>
      _d['$s|${boy.toStringAsFixed(1)}|${renk.toARGB32()}'] ??= TextPainter(text: TextSpan(text: s, style: yazi(boy, renk: renk, satir: 1)), textDirection: TextDirection.ltr)..layout();

  /// Ortası [m] olacak şekilde çizer
  void ciz(Canvas c, String s, Offset m, double boy, {Color renk = Renk.murekkep}) {
    final y = al(s, boy, renk: renk);
    // Baloo2 rakamları satır kutusunun biraz altında kalır
    y.paint(c, m - Offset(y.width / 2, y.height * .455));
  }

  void dispose() {
    for (final y in _d.values) {
      y.dispose();
    }
    _d.clear();
  }
}

Path kesikli(Path kaynak, double dolu, double bos) {
  final y = Path();
  for (final m in kaynak.computeMetrics()) {
    for (var d = 0.0; d < m.length; d += dolu + bos) {
      y.addPath(m.extractPath(d, min(d + dolu, m.length)), Offset.zero);
    }
  }
  return y;
}

Offset kutup(double aci, double d) => Offset(sin(aci) * d, -cos(aci) * d);

Offset dondur(Offset p, double a) => Offset(p.dx * cos(a) - p.dy * sin(a), p.dx * sin(a) + p.dy * cos(a));

/// Nesnelere dokunmak için saydam, erişilebilir alan. Dokunma çizim katmanında karşılanıyorsa
/// [gecirgen] true verilir: alan yalnızca ekran okuyucu ve anahtar içindir.
class Dokunus extends StatelessWidget {
  const Dokunus({super.key, required this.alan, required this.etiket, required this.onTap, this.anahtar, this.gecirgen = false, this.enAz = 48});
  final Rect alan;
  final String etiket;
  final VoidCallback onTap;
  final Key? anahtar;
  final bool gecirgen;
  final double enAz;

  @override
  Widget build(BuildContext context) {
    final r = Rect.fromCenter(center: alan.center, width: max(enAz, alan.width), height: max(enAz, alan.height));
    return Positioned.fromRect(
      rect: r,
      child: Semantics(
        button: true,
        label: etiket,
        onTap: onTap,
        child: gecirgen
            ? Listener(key: anahtar, behavior: HitTestBehavior.translucent)
            : Listener(key: anahtar, behavior: HitTestBehavior.opaque, onPointerDown: (_) => onTap()),
      ),
    );
  }
}

/// Sırayla zıplayarak giren, [tetik] değişince başını sallar gibi titreyen kutu
class Girisli extends StatefulWidget {
  const Girisli({super.key, required this.child, this.gecikme = 0, this.tetik = 0});
  final Widget child;
  final double gecikme;
  final int tetik;

  @override
  State<Girisli> createState() => _GirisliState();
}

class _GirisliState extends State<Girisli> with TickerProviderStateMixin {
  late final _giris = AnimationController(vsync: this, duration: Duration(milliseconds: 620 + (widget.gecikme * 1000).round()));
  late final _salla = AnimationController(vsync: this, duration: const Duration(milliseconds: 520), value: 1);
  late final _olcek = CurvedAnimation(parent: _giris, curve: Interval(widget.gecikme * 1000 / _giris.duration!.inMilliseconds, 1, curve: Curves.easeOutBack));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (hareketAz(context)) {
      _giris.value = 1;
    } else if (!_giris.isCompleted && !_giris.isAnimating) {
      _giris.forward();
    }
  }

  @override
  void didUpdateWidget(Girisli o) {
    super.didUpdateWidget(o);
    if (o.tetik != widget.tetik && !hareketAz(context)) _salla.forward(from: 0);
  }

  @override
  void dispose() {
    _olcek.dispose();
    _giris.dispose();
    _salla.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: Listenable.merge([_giris, _salla]),
        child: widget.child,
        builder: (_, c) {
          final s = _salla.value;
          return Transform.translate(
            offset: Offset(sin(s * pi * 5) * 9 * (1 - s), (1 - _olcek.value) * 46),
            child: Transform.scale(scale: .6 + .4 * _olcek.value, child: c),
          );
        },
      );
}

/// Büyük yeşil onay düğmesi. [hazir] değilse soluk durur ama dokunulabilir.
class TamamDugmesi extends StatelessWidget {
  const TamamDugmesi({super.key, required this.onTap, required this.hazir, required this.boy});
  final VoidCallback onTap;
  final bool hazir;
  final double boy;

  @override
  Widget build(BuildContext context) => ZiplayanDugme(
        key: const ValueKey('tamam'),
        etiket: 'Tamam',
        renk: hazir ? const Color(0xFF2B9A4D) : const Color(0xFFCDBFA9),
        altRenk: hazir ? const Color(0xFF1C6F36) : const Color(0xFFA08F76),
        // Yazı kenara yapışmasın
        dolgu: const EdgeInsets.symmetric(horizontal: 9),
        onTap: onTap,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CustomPaint(size: Size(boy * .5, boy * .42), painter: _Onay(hazir ? Colors.white : Renk.murekkep)),
              SizedBox(height: boy * .03),
              Text('Tamam', style: yazi(boy * .25, renk: hazir ? Colors.white : Renk.murekkep, satir: 1)),
            ],
          ),
        ),
      );
}

class _Onay extends CustomPainter {
  const _Onay(this.renk);
  final Color renk;

  @override
  void paint(Canvas c, Size s) => c.drawPath(
        Path()
          ..moveTo(s.width * .14, s.height * .55)
          ..lineTo(s.width * .4, s.height * .84)
          ..lineTo(s.width * .88, s.height * .18),
        Paint()
          ..color = renk
          ..style = PaintingStyle.stroke
          ..strokeWidth = s.width * .2
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );

  @override
  bool shouldRepaint(_Onay o) => o.renk != renk;
}
