// Balon ve meyve sahnelerinin ortak araçları: sahne saati, yay, parçacık, SVG yolu, sayı yazısı.

import 'dart:math';

import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

import '../cekirdek/tema.dart';

/// Çizerlerin dinlediği kare bildirimi
class Kare extends ChangeNotifier {
  void bildir() => notifyListeners();
}

/// Sahnenin tek saati. Bütün hareketler [adim] içinde ilerler, çizerler [kare] ile yenilenir.
/// "Hareketi azalt" açıksa saat yalnızca [suruyor] true iken (kısa geçişlerde) çalışır.
mixin SahneSaati<T extends StatefulWidget> on State<T>, SingleTickerProviderStateMixin<T> {
  final kare = Kare();
  late final Ticker _saat = createTicker(_tik);
  Duration _son = Duration.zero;
  double zaman = 0;
  bool az = false;

  /// Kendiliğinden hareketlerin çarpanı
  double get canli => az ? 0 : 1;

  /// Bir saniyenin altmışta biri kadar ilerlet
  void adim(double dt);

  /// Bitmemiş bir geçiş var mı?
  bool get suruyor;

  void uyandir() {
    if (!mounted || _saat.isActive) return;
    _son = Duration.zero;
    _saat.start();
  }

  void _tik(Duration d) {
    var dt = min(1.2, (d - _son).inMicroseconds / 1e6);
    _son = d;
    const k = 1 / 60;
    while (dt > 0 && mounted) {
      final h = dt < k * 1.5 ? dt : k;
      zaman += h;
      adim(h);
      dt -= h;
    }
    if (!mounted) return;
    kare.bildir();
    if (az && !suruyor) _saat.stop();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    az = hareketAz(context);
    uyandir();
  }

  @override
  void dispose() {
    _saat.dispose();
    kare.dispose();
    super.dispose();
  }
}

/// Sönümlü yay: esneme, salınım ve gecikmeli izleme bununla yapılır
class Yay {
  Yay({this.x = 0, this.hedef = 0, this.sert = 160, this.sonum = 9});
  double x, v = 0, hedef;
  final double sert, sonum;

  void adim(double dt) {
    v += ((hedef - x) * sert - v * sonum) * dt;
    x += v * dt;
  }

  bool get durgun => (x - hedef).abs() < .004 && v.abs() < .02;
}

enum ParcaTuru { yaprak, damla, kaucuk, duman, kirinti, yildiz, ruzgar }

class Parca {
  Parca(this.tur, this.p, this.v, {required this.boy, required this.renk, this.omur = 1, this.cekim = 0, this.aci = 0, this.donus = 0, this.salin = 0});
  final ParcaTuru tur;
  Offset p, v;
  final double boy, omur, cekim, donus, salin;
  final Color renk;
  double aci, t = 0;

  /// Ömrü bitince false
  bool adim(double dt) {
    t += dt;
    v = Offset(v.dx * (1 - dt * .9), v.dy + cekim * dt);
    if (tur == ParcaTuru.yaprak && v.dy > 70) v = Offset(v.dx, 70);
    p += v * dt + Offset(sin(t * 5 + aci) * salin * dt, 0);
    aci += donus * dt;
    return t < omur;
  }

  void ciz(Canvas c) {
    final k = (t / omur).clamp(0.0, 1.0), son = ((1 - k) * 4).clamp(0.0, 1.0);
    _b.color = renk;
    c
      ..save()
      ..translate(p.dx, p.dy)
      ..rotate(tur == ParcaTuru.duman || tur == ParcaTuru.damla ? 0 : aci);
    switch (tur) {
      case ParcaTuru.yaprak:
        c.scale(boy * son / 10, boy * son / 10 * (.55 + .45 * cos(t * 6).abs()));
        c.drawPath(_yaprak, _b);
      case ParcaTuru.damla:
        c.scale(boy * son / 10);
        c.drawPath(_damla, _b);
      case ParcaTuru.kaucuk:
        c.scale(boy * son / 10);
        c.drawPath(_kaucuk, _b);
      case ParcaTuru.duman:
        _b.color = renk.withValues(alpha: .85 * (1 - k));
        c.drawCircle(Offset.zero, boy * (.5 + k), _b);
      case ParcaTuru.kirinti:
        c.drawCircle(Offset.zero, boy * son, _b);
      case ParcaTuru.yildiz:
        c.scale(boy * son);
        c.drawPath(_yildiz, _b);
      case ParcaTuru.ruzgar:
        _c
          ..color = renk.withValues(alpha: .75 * sin(pi * k))
          ..strokeWidth = 3;
        c.drawPath(_ruzgar, _c);
    }
    c.restore();
  }

  static final _b = Paint(), _c = cizgi(Colors.white, 3);
  static final _yaprak = yol('M-10 0q8-12 20 0-12 12-20 0z');
  static final _damla = yol('M0-9q7 9 7 13a7 7 0 0 1-14 0q0-4 7-13z');
  static final _kaucuk = yol('M-10-6q9-8 18-1 6 6-1 12-7-7-9-5-6 4-8-6z');
  static final _ruzgar = yol('M-22 0q11-7 22 0t22 0');
  static final _yildiz = () {
    final y = Path();
    for (var i = 0; i < 10; i++) {
      final r = i.isEven ? 1.0 : .5, a = i * pi / 5;
      i == 0 ? y.moveTo(0, -r) : y.lineTo(r * sin(a), -r * cos(a));
    }
    return y..close();
  }();
}

Paint dolgu(Color r) => Paint()..color = r;
Paint cizgi(Color r, double k, [StrokeCap u = StrokeCap.round]) => Paint()
  ..color = r
  ..style = PaintingStyle.stroke
  ..strokeWidth = k
  ..strokeCap = u
  ..strokeJoin = StrokeJoin.round;

final _renkBoya = <int, Paint>{};

/// Aynı renk için tek Paint
Paint boya(Color r) => _renkBoya[r.toARGB32()] ??= Paint()..color = r;

final _yollar = <String, Path>{};
final _simge = RegExp(r'([a-zA-Z])|(-?(?:\d+\.?\d*|\.\d+))');

/// SVG yol metnini Path'e çevirir (tasarım kaynaklarındaki yollar aynen kullanılır). Sonuç saklanır.
Path yol(String d) => _yollar[d] ??= _yolCoz(d);

Path _yolCoz(String d) {
  final s = _simge.allMatches(d).map((m) => m[0]!).toList(), y = Path();
  var i = 0, x = 0.0, yy = 0.0, kx = 0.0, ky = 0.0, bx = 0.0, by = 0.0;
  var k = '', once = '';
  double n() => double.parse(s[i++]);
  bool harf() => i < s.length && RegExp('[a-zA-Z]').hasMatch(s[i]);
  while (i < s.length) {
    if (harf()) k = s[i++];
    final g = k.toLowerCase() == k, ox = g ? x : 0.0, oy = g ? yy : 0.0;
    switch (k.toLowerCase()) {
      case 'm':
        x = ox + n();
        yy = oy + n();
        y.moveTo(bx = x, by = yy);
        k = g ? 'l' : 'L';
      case 'l':
        x = ox + n();
        yy = oy + n();
        y.lineTo(x, yy);
      case 'h':
        x = ox + n();
        y.lineTo(x, yy);
      case 'v':
        yy = oy + n();
        y.lineTo(x, yy);
      case 'c':
        final a = ox + n(), b = oy + n();
        kx = ox + n();
        ky = oy + n();
        x = ox + n();
        yy = oy + n();
        y.cubicTo(a, b, kx, ky, x, yy);
      case 's':
        final devam = once == 'c' || once == 's', a = devam ? 2 * x - kx : x, b = devam ? 2 * yy - ky : yy;
        kx = ox + n();
        ky = oy + n();
        x = ox + n();
        yy = oy + n();
        y.cubicTo(a, b, kx, ky, x, yy);
      case 'q':
        kx = ox + n();
        ky = oy + n();
        x = ox + n();
        yy = oy + n();
        y.quadraticBezierTo(kx, ky, x, yy);
      case 't':
        final devam = once == 'q' || once == 't';
        kx = devam ? 2 * x - kx : x;
        ky = devam ? 2 * yy - ky : yy;
        x = ox + n();
        yy = oy + n();
        y.quadraticBezierTo(kx, ky, x, yy);
      case 'a':
        final rx = n(), ry = n(), don = n(), buyuk = n() != 0, yon = n() != 0;
        x = ox + n();
        yy = oy + n();
        y.arcToPoint(Offset(x, yy), radius: Radius.elliptical(rx, ry), rotation: don, largeArc: buyuk, clockwise: yon);
      case 'z':
        y.close();
        x = bx;
        yy = by;
      default:
        throw FormatException('Bilinmeyen yol komutu: $k');
    }
    once = k.toLowerCase();
  }
  return y;
}

final _yazilar = <(String, double, int), TextPainter>{};

TextPainter _yaziBul(String m, double boy, Color r) {
  if (_yazilar.length > 300) _yazilar.clear();
  return _yazilar[(m, boy, r.toARGB32())] ??= TextPainter(
    text: TextSpan(text: m, style: yazi(boy, renk: r, satir: 1)),
    textDirection: TextDirection.ltr,
  )..layout();
}

double yaziEni(String m, double boy) => _yaziBul(m, boy, Renk.murekkep).width;

/// Kısa yazıyı [o] noktasına ortalar. Animasyonda [boy] değil tuval ölçeklenir ki yazı yeniden dizilmesin.
void yaziCiz(Canvas c, String m, Offset o, double boy, Color r, {double olcek = 1}) {
  final t = _yaziBul(m, boy, r);
  c.save();
  c.translate(o.dx, o.dy);
  if (olcek != 1) c.scale(olcek);
  t.paint(c, Offset(-t.width / 2, -t.height / 2 + boy * .03));
  c.restore();
}

double yumusak(double t) => t <= 0 ? 0 : (t >= 1 ? 1 : t * t * (3 - 2 * t));
Offset kutup(double aci, double r) => Offset(cos(aci) * r, sin(aci) * r);

/// 0..1: göz kırpma kapanma oranı
double kirp(double t, double faz) {
  final m = (t + faz * 1.37) % (3.1 + faz % 1.9);
  return m < .16 ? sin(pi * m / .16) : 0;
}

/// Ekran okuyucu ve testler için görünmez düğme alanı. Dokunmayı sahnenin dinleyicisi işler.
class DokunmaAlani extends StatelessWidget {
  const DokunmaAlani({super.key, required this.etiket, required this.onTap, this.acik = true});
  final String etiket;
  final VoidCallback onTap;
  final bool acik;

  @override
  Widget build(BuildContext context) => Semantics(
        container: true,
        button: true,
        enabled: acik,
        label: etiket,
        onTap: acik ? onTap : null,
        child: const MetaData(behavior: HitTestBehavior.opaque, child: SizedBox.expand()),
      );
}

/// Kenarları en az 48 olan, [m] merkezli alan
Positioned alan(Offset m, Size s, Widget c) {
  final w = max(48.0, s.width), h = max(48.0, s.height);
  return Positioned(left: m.dx - w / 2, top: m.dy - h / 2, width: w, height: h, child: c);
}

/// Yavru kuş: civciv ya da mavi kuş. Merkezde, yarıçapı 16. [kanat] 0 kapalı, 1 yukarıda.
void kusCiz(Canvas c, {required Color renk, required Color golge, double kanat = 0, double goz = 0, bool mutlu = false, double bak = 0, double gaga = 0}) {
  c
    ..drawLine(const Offset(-5, 13), const Offset(-6, 20), _ayak)
    ..drawLine(const Offset(5, 13), const Offset(6, 20), _ayak)
    ..drawPath(yol('M-2-14q-6-9-1-11 3 2 2 7 4-8 8-5 0 5-5 9z'), boya(renk))
    ..drawCircle(Offset.zero, 16, boya(renk))
    ..drawPath(yol('M8-14A16 16 0 0 1-3 15.7Q13 8 8-14z'), boya(golge));
  for (final y in const [-1.0, 1.0]) {
    c
      ..save()
      ..translate(y * 13, 1)
      ..scale(y, 1)
      ..rotate(.9 - kanat * 1.9)
      ..drawPath(yol('M-3-4q16-4 17 4-6 7-17 4z'), boya(golge))
      ..restore();
  }
  _gozler(c, const Offset(-6, -3), const Offset(6, -3), 2.9, goz, mutlu, bak);
  c
    ..drawPath(yol('M-4 2.500L4 2.500L0 7.500z'), boya(Renk.turuncu))
    ..drawOval(const Rect.fromLTWH(-13.5, 2, 6, 4), boya(const Color(0xFFFFA997)))
    ..drawOval(const Rect.fromLTWH(7.5, 2, 6, 4), boya(const Color(0xFFFFA997)));
  if (gaga > .05) c.drawOval(Rect.fromCenter(center: Offset(0, 6 + gaga * 2), width: 6, height: 6 * gaga), boya(Renk.narKoyu));
}

/// Arı; merkezde, yaklaşık 36 genişlikte
void ariCiz(Canvas c, {double kanat = 0, double goz = 0, bool mutlu = false, double bak = 0}) {
  for (final y in const [-1.0, 1.0]) {
    c
      ..save()
      ..translate(y * 13, -6)
      ..rotate(y * (.75 + kanat * .55))
      ..drawOval(const Rect.fromLTWH(-7, -21, 14, 23), boya(const Color(0xFFD3F1FB)))
      ..restore();
  }
  c
    ..drawPath(yol('M-4-13q-1-6-4-8M4-13q1-6 4-8'), _anten)
    ..drawOval(const Rect.fromLTWH(-17, -14, 34, 29), boya(Renk.gunes))
    ..save()
    ..clipPath(_ariGovde)
    ..drawRect(const Rect.fromLTWH(-18, 5, 36, 4.5), boya(Renk.murekkep))
    ..drawRect(const Rect.fromLTWH(-18, 12, 36, 6), boya(Renk.murekkep))
    ..restore();
  _gozler(c, const Offset(-6.5, -3), const Offset(6.5, -3), 2.9, goz, mutlu, bak);
  c.drawArc(const Rect.fromLTWH(-3, -3, 6, 5), .2, pi - .4, false, _agiz);
}

final _ariGovde = Path()..addOval(const Rect.fromLTWH(-17, -14, 34, 29));
final _ayak = cizgi(Renk.turuncu, 2.4), _anten = cizgi(Renk.murekkep, 2), _agiz = cizgi(Renk.murekkep, 1.8), _gozCizgi = cizgi(Renk.murekkep, 2.2);

void _gozler(Canvas c, Offset a, Offset b, double r, double kapali, bool mutlu, double bak) {
  for (final o in [a, b]) {
    if (mutlu) {
      c.drawArc(Rect.fromCenter(center: o + const Offset(0, 1.5), width: r * 2.3, height: r * 2.3), pi + .15, pi - .3, false, _gozCizgi);
    } else {
      c.drawOval(Rect.fromCenter(center: o + Offset(bak, 0), width: r * 2, height: r * 2.5 * max(.15, 1 - kapali)), boya(Renk.murekkep));
      if (kapali < .5) c.drawCircle(o + Offset(bak + r * .3, -r * .45), r * .36, boya(Colors.white));
    }
  }
}

/// Başka canlılar da aynı gözleri kullanır
void gozCiz(Canvas c, Offset a, Offset b, double r, {double kapali = 0, bool mutlu = false, double bak = 0}) => _gozler(c, a, b, r, kapali, mutlu, bak);
