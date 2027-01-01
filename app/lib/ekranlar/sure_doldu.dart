// Günlük süre dolunca: gece, bulut üstünde yatan karakter, sayılacak yıldızlar.

import 'dart:async';
import 'dart:math';

import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../cekirdek/durum.dart';
import '../cekirdek/ses.dart';
import '../cekirdek/tema.dart';
import '../karakterler/efektler.dart';
import '../karakterler/karakter.dart';
import '../uygulama.dart';
import 'ebeveyn_kapi.dart';
import 'harita.dart';

const _gokUst = Color(0xFF1B1560), _gokAlt = Color(0xFF5243B8), _tepe = Color(0xFF17124C);

/// 15 dakika eklenince geçerli olacak sınır. En az 10 dakika oyun kalmıyorsa (sınır
/// oynanan sürenin altına çekildiyse) bir basamak daha eklenir. 120'yi aşarsa 0: sınırsız.
int yeniSinir(int sinir, int bugunSaniye) {
  var y = sinir + 15;
  while (y * 60 - bugunSaniye < 600) {
    y += 15;
  }
  return y > 120 ? 0 : y;
}

/// Yıldız yerleri: gökyüzü alanının oranı
const _yerler = [
  Offset(.10, .10), Offset(.33, .05), Offset(.53, .17), Offset(.20, .34), //
  Offset(.42, .41), Offset(.07, .58), Offset(.92, .54), Offset(.66, .47),
  Offset(.07, .74), Offset(.93, .72),
];

class SureDolduEkrani extends StatefulWidget {
  const SureDolduEkrani({super.key});

  @override
  State<SureDolduEkrani> createState() => _SureDolduEkraniState();
}

class _SureDolduEkraniState extends State<SureDolduEkrani> with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  final _sahne = _GeceDurumu();
  Duration _onceki = Duration.zero;
  Timer? _ruhSure;
  Ruh _ruh = Ruh.uykulu;
  bool _gidiyor = false;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_ilerle);
    Ses.konus('Bugünlük bu kadar! Yarın görüşürüz.');
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sahne.az = hareketAz(context);
    if (!_sahne.az) _baslat();
  }

  void _baslat() {
    if (_ticker.isActive) return;
    _onceki = Duration.zero;
    _ticker.start();
  }

  void _ilerle(Duration d) {
    _sahne.ilerle((d - _onceki).inMicroseconds / 1e6);
    _onceki = d;
    // Hareket azaltılmışsa yalnızca dokunma yanıtı oynar, sonra durur
    if (_sahne.az && _sahne.sakin) _ticker.stop();
  }

  @override
  void dispose() {
    _ruhSure?.cancel();
    _ticker.dispose();
    _sahne.dispose();
    Ses.sus();
    super.dispose();
  }

  void _yildiz(int i) {
    HapticFeedback.lightImpact();
    final yeni = _sahne.yildizaDokun(i);
    Ses.cal(yeni ? Efekt.yildiz : Efekt.hop, ses: .5);
    if (yeni) setState(() {});
    _baslat();
  }

  void _ay() {
    HapticFeedback.lightImpact();
    Ses.cal(Efekt.hop, ses: .5);
    _sahne.ayaDokun();
    _baslat();
  }

  void _yorgan() {
    Ses.cal(Efekt.dokun, ses: .4);
    _sahne.yorganaDokun();
    _baslat();
  }

  /// Dokununca bir gözünü açıp gülümser, sonra yeniden uyur
  void _karakter() {
    _yorgan();
    _ruhSure?.cancel();
    setState(() => _ruh = Ruh.mutlu);
    _ruhSure = Timer(const Duration(milliseconds: 1500), () {
      if (mounted) setState(() => _ruh = Ruh.uykulu);
    });
  }

  void _haritaya() {
    if (_gidiyor) return;
    _gidiyor = true;
    final n = Navigator.of(context);
    n.canPop() ? n.pop() : unawaited(n.pushReplacement(gecis<void>(const HaritaEkrani())));
  }

  Future<void> _sureEkle(Durum d) async {
    if (_gidiyor) return;
    Ses.sus();
    final gecti = await ebeveynKapisiAc(context);
    if (!gecti || !mounted) return;
    d.sureSiniriAyarla(yeniSinir(d.sureSiniri, d.bugunSaniye));
    _haritaya();
  }

  @override
  Widget build(BuildContext context) {
    final d = context.watch<Durum>();
    final p = d.profil;
    final n = _sahne.sayilan;
    final sinir = yeniSinir(d.sureSiniri, d.bugunSaniye);
    return Scaffold(
      backgroundColor: _tepe,
      body: AnnotatedRegion(
        value: SystemUiOverlayStyle.light,
        child: Stack(
          children: [
            const Positioned.fill(child: RepaintBoundary(child: CustomPaint(painter: _ZeminCizer()))),
            SafeArea(
              child: LayoutBuilder(builder: (context, k) {
                final kisa = k.maxHeight < 700;
                return Column(
                  children: [
                    Padding(
                      padding: EdgeInsets.fromLTRB(20, kisa ? 14 : 28, 20, 0),
                      child: Column(
                        children: [
                          Semantics(header: true, child: FittedBox(fit: BoxFit.scaleDown, child: Text('Bugünlük bu kadar!', style: yazi(kisa ? 36 : 42, renk: Colors.white)))),
                          const SizedBox(height: 2),
                          Text(p == null ? 'Yarın görüşürüz.' : 'Yarın görüşürüz, ${p.ad}.', textAlign: TextAlign.center, style: yazi(20, kalinlik: FontWeight.w600, renk: const Color(0xFFD9D3FF))),
                        ],
                      ),
                    ),
                    Expanded(child: LayoutBuilder(builder: (context, k) => _gece(k.biggest, p))),
                    Semantics(
                      liveRegion: true,
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 260),
                        reverseDuration: const Duration(milliseconds: 1),
                        transitionBuilder: (c, a) => ScaleTransition(scale: CurvedAnimation(parent: a, curve: Curves.easeOutBack), child: FadeTransition(opacity: a, child: c)),
                        child: Padding(
                          key: ValueKey(n),
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          child: Text(
                            n == 0 ? 'Uyumadan önce yıldızları sayalım.' : (n == _yerler.length ? '$n yıldız saydın. İyi geceler!' : '$n yıldız'),
                            textAlign: TextAlign.center,
                            style: yazi(n == 0 ? 18 : 22, kalinlik: FontWeight.w700, renk: n == 0 ? Colors.white : const Color(0xFFFFE08A)),
                          ),
                        ),
                      ),
                    ),
                    SizedBox(height: kisa ? 10 : 16),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 420),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            ZiplayanDugme(
                              key: const ValueKey('gece_harita'),
                              renk: Renk.gunes,
                              altRenk: Renk.gunesKoyu,
                              onTap: _haritaya,
                              child: Text('Haritaya dön', style: yazi(22)),
                            ),
                            const SizedBox(height: 10),
                            ZiplayanDugme(
                              key: const ValueKey('gece_sure_ekle'),
                              renk: const Color(0xFF342B80),
                              altRenk: const Color(0xFF0E0A33),
                              kalinlik: 4,
                              dolgu: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                              onTap: () => _sureEkle(d),
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(Icons.lock_rounded, color: Color(0xFFD9D3FF), size: 20),
                                    const SizedBox(width: 8),
                                    Text(
                                      sinir == 0 ? 'Ebeveyn: süre sınırını kaldır' : 'Ebeveyn: 15 dakika ekle',
                                      style: yazi(17, kalinlik: FontWeight.w700, renk: Colors.white),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    SizedBox(height: kisa ? 10 : 20),
                  ],
                );
              }),
            ),
          ],
        ),
      ),
    );
  }

  Widget _gece(Size s, Profil? p) {
    final y = _Yerlesim(s);
    final b = y.birim;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned.fill(child: RepaintBoundary(child: CustomPaint(painter: _GokCizer(_sahne, y)))),
        Positioned.fromRect(
          rect: Rect.fromCircle(center: y.ay, radius: y.ayR * 1.1),
          child: Semantics(button: true, label: 'Ay', child: GestureDetector(key: const ValueKey('ay'), behavior: HitTestBehavior.opaque, onTap: _ay)),
        ),
        for (var i = 0; i < _yerler.length; i++)
          Positioned.fromRect(
            rect: Rect.fromCircle(center: y.yildiz(i), radius: 25 * y.yildizK),
            child: Semantics(
              button: true,
              label: _sahne.no[i] == 0 ? 'Yıldız. Saymak için dokun.' : 'Yıldız ${_sahne.no[i]}, sayıldı',
              child: GestureDetector(key: ValueKey('yildiz_$i'), behavior: HitTestBehavior.opaque, onTap: () => _yildiz(i)),
            ),
          ),
        // Yatak 300x260 birimlik tuvaldedir; bulutla birlikte salınır
        Positioned.fromRect(
          rect: y.yatak,
          child: AnimatedBuilder(
            animation: _sahne,
            builder: (_, c) => Transform.translate(offset: Offset(0, _sahne.salinim * 5), child: c),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                const Positioned.fill(child: RepaintBoundary(child: CustomPaint(painter: _YatakArka()))),
                Positioned(
                  left: 84 * b,
                  top: 30 * b,
                  child: Karakter(tur: p?.tur ?? KarakterTuru.kedi, ruh: _ruh, boyut: 132 * b, onDokun: _karakter),
                ),
                Positioned.fill(child: IgnorePointer(child: RepaintBoundary(child: CustomPaint(painter: _YorganCizer(_sahne))))),
                Positioned(
                  left: 30 * b,
                  right: 30 * b,
                  top: 138 * b,
                  height: 74 * b,
                  child: Semantics(button: true, label: 'Yorgan', child: GestureDetector(key: const ValueKey('yorgan'), behavior: HitTestBehavior.opaque, onTap: _yorgan)),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Sahnedeki nesnelerin yeri. Yatak altta ortada, yıldızlar çevresinde.
class _Yerlesim {
  _Yerlesim(this.s) : birim = min(min((s.width - 116) / 300, (s.height * .58 - 12) / 260), 1.5);
  final Size s;

  /// Yatak tuvalinin bir birimi
  final double birim;

  /// Yıldızlar geniş ekranda büyür
  double get yildizK => (s.width / 390).clamp(1, 1.45);

  Rect get yatak => Rect.fromLTWH(s.width / 2 - 150 * birim, s.height - 260 * birim - 16, 300 * birim, 260 * birim);
  double get ayR => (min(s.width * .12, s.height * .13)).clamp(36, 74);
  Offset get ay => Offset(s.width * .79, ayR + s.height * .05);

  /// Üst yıldızlar yatağın üstünde, son ikisi yanlarında kalır
  Offset yildiz(int i) {
    final o = _yerler[i], ust = max(150.0, yatak.top + 30 * birim);
    final x = (s.width * o.dx).clamp(28.0, s.width - 28);
    return Offset(x, i >= 8 ? s.height * o.dy : 24 + (ust - 30) * o.dy / .6);
  }
}

/// Gecenin sayıları. Her karede ilerler, çizerler bunu dinler.
class _GeceDurumu extends ChangeNotifier {
  double t = 0;
  bool az = false;

  /// 0: sayılmadı, yoksa kaçıncı sayıldığı
  final no = List.filled(_yerler.length, 0);

  /// Son dokunmadan beri geçen saniye
  final yildizT = List.filled(_yerler.length, 99.0);
  double ayT = 99, yorganT = 99, kutlamaT = 99;
  int sayilan = 0;

  bool get sakin => ayT > 2 && yorganT > 1 && kutlamaT > 4 && yildizT.every((e) => e > 1);
  double get salinim => az ? 0 : sin(t * 1.1);

  void ilerle(double dt) {
    t += dt;
    ayT += dt;
    yorganT += dt;
    kutlamaT += dt;
    for (var i = 0; i < yildizT.length; i++) {
      yildizT[i] += dt;
    }
    notifyListeners();
  }

  /// İlk kez sayıldıysa true
  bool yildizaDokun(int i) {
    yildizT[i] = 0;
    if (no[i] > 0) return false;
    no[i] = ++sayilan;
    if (sayilan == no.length) {
      kutlamaT = 0;
      ayT = 0;
    }
    return true;
  }

  void ayaDokun() => ayT = 0;
  void yorganaDokun() => yorganT = 0;
}

/// Sönen yay: dokunmanın ardından ezilip uzama
double _yay(double t, {double hiz = 15, double sonme = 5}) => t > 1.4 ? 0 : sin(t * hiz) * exp(-t * sonme);

class _ZeminCizer extends CustomPainter {
  const _ZeminCizer();

  @override
  void paint(Canvas c, Size s) {
    final b = Paint()..shader = const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [_gokUst, _gokAlt]).createShader(Offset.zero & s);
    c.drawRect(Offset.zero & s, b);
    final w = s.width, h = s.height;
    final r = Random(3), toz = Paint()..color = const Color(0x66D9D3FF);
    for (var i = 0; i < 46; i++) {
      c.drawCircle(Offset(r.nextDouble() * w, r.nextDouble() * h * .7), .8 + r.nextDouble() * 1.3, toz);
    }
    // Uzak ve yakın tepeler
    c
      ..drawPath(
          Path()
            ..moveTo(0, h * .72)
            ..cubicTo(w * .2, h * .64, w * .38, h * .7, w * .52, h * .74)
            ..cubicTo(w * .7, h * .79, w * .82, h * .66, w, h * .69)
            ..lineTo(w, h)
            ..lineTo(0, h)
            ..close(),
          Paint()..color = const Color(0xFF3B2F97))
      ..drawPath(
          Path()
            ..moveTo(0, h * .79)
            ..cubicTo(w * .25, h * .74, w * .5, h * .8, w * .68, h * .79)
            ..cubicTo(w * .85, h * .78, w * .92, h * .75, w, h * .76)
            ..lineTo(w, h)
            ..lineTo(0, h)
            ..close(),
          Paint()..color = _tepe);
    // Pencereleri yanan evler ve ağaçlar
    final e = Paint()..color = _tepe, isik = Paint()..color = Renk.gunes;
    void ev(double x, double y, double k) {
      c
        ..drawRect(Rect.fromLTWH(x, y - 20 * k, 26 * k, 26 * k), e)
        ..drawPath(Path()..addPolygon([Offset(x - 5 * k, y - 19 * k), Offset(x + 13 * k, y - 35 * k), Offset(x + 31 * k, y - 19 * k)], true), e)
        ..drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x + 8 * k, y - 14 * k, 10 * k, 10 * k), Radius.circular(2.5 * k)), isik);
    }

    final k = (w / 390).clamp(1.0, 1.6);
    ev(w * .05, h * .775, k);
    ev(w * .88, h * .762, k * .85);
    for (final (x, y, q) in [(.17, .768, 1.0), (.82, .775, .8), (.99, .76, 1.1)]) {
      c
        ..drawCircle(Offset(w * x, h * y - 22 * k * q), 13 * k * q, e)
        ..drawRect(Rect.fromLTWH(w * x - 2 * k, h * y - 14 * k * q, 4 * k, 22 * k), e);
    }
  }

  @override
  bool shouldRepaint(_ZeminCizer o) => false;
}

class _GokCizer extends CustomPainter {
  _GokCizer(this.g, this.y) : super(repaint: g);
  final _GeceDurumu g;
  final _Yerlesim y;

  static final _yildizYol = yildizYolu(Offset.zero, 15, ic: .56);
  static final _sayilar = <int, TextPainter>{};
  static const _sonuk = Color(0xFFA99DF0);

  static TextPainter _sayi(int n) => _sayilar[n] ??= TextPainter(text: TextSpan(text: '$n', style: yazi(17)), textDirection: TextDirection.ltr)..layout();

  @override
  void paint(Canvas c, Size s) {
    final t = g.az ? 0.0 : g.t;
    _bulut(c, Offset((s.width * .2 + t * 7) % (s.width + 160) - 80, s.height * .25), .62);
    _bulut(c, Offset((s.width * .8 + t * 11) % (s.width + 160) - 80, s.height * .52), .8);
    _kayan(c, s, t);
    _ay(c, t);
    for (var i = 0; i < _yerler.length; i++) {
      _yildiz(c, i, t);
    }
  }

  void _bulut(Canvas c, Offset o, double k) {
    final b = Paint()..color = const Color(0xFF6A5BD0);
    c
      ..save()
      ..translate(o.dx, o.dy)
      ..scale(k)
      ..drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-56, -10, 112, 30), const Radius.circular(15)), b)
      ..drawCircle(const Offset(-20, -10), 20, b)
      ..drawCircle(const Offset(14, -14), 26, b)
      ..restore();
  }

  /// Ara sıra bir, kutlamada art arda kayan yıldızlar
  void _kayan(Canvas c, Size s, double t) {
    void ciz(double f, double x, double yy) {
      if (f <= 0 || f >= 1) return;
      final bas = Offset(s.width * x, s.height * yy) + Offset(-150, 84) * Curves.easeIn.transform(f), a = sin(f * pi);
      c.drawPath(
          Path()
            ..moveTo(bas.dx - 4, bas.dy - 6)
            ..lineTo(bas.dx + 62 * a, bas.dy - 35 * a)
            ..lineTo(bas.dx + 4, bas.dy + 6)
            ..close(),
          Paint()..color = const Color(0xFFFFE9A8).withValues(alpha: .55 * a));
      c
        ..save()
        ..translate(bas.dx, bas.dy)
        ..rotate(f * 5)
        ..scale(.62)
        ..drawPath(_yildizYol, Paint()..color = const Color(0xFFFFE9A8).withValues(alpha: a))
        ..restore();
    }

    if (!g.az) ciz((t % 7 - 5.6) / 1.1, .55 + .4 * ((t ~/ 7) * .37 % 1), .06 + .2 * ((t ~/ 7) * .61 % 1));
    for (var i = 0; i < 9; i++) {
      ciz((g.kutlamaT - i * .3) / 1.1, .3 + .75 * (i * .38 % 1), .02 + .4 * (i * .27 % 1));
    }
  }

  void _yildiz(Canvas c, int i, double t) {
    final p = y.yildiz(i), d = g.yildizT[i], sayildi = g.no[i] > 0;
    final parla = g.az ? 0.0 : sin(t * 1.9 + i * 2.1);
    // Dokununca önce büzülür, sonra taşarak açılır
    final pat = _yay(d, hiz: 13, sonme: 4.5);
    final k = y.yildizK * (sayildi ? 1.5 : 1.05) * (1 + .07 * parla) * (1 - .55 * (d < .5 ? pat : 0) - .25 * (d >= .5 ? pat : 0));
    if (d < .6) {
      final f = d / .6, h = Paint()..color = const Color(0xFFFFE08A).withValues(alpha: 1 - f);
      for (var j = 0; j < 8; j++) {
        final a = j * pi / 4 + i;
        c.drawCircle(p + Offset(cos(a), sin(a)) * (14 + 30 * Curves.easeOut.transform(f)), 4 * (1 - f) + 1, h);
      }
    }
    c
      ..save()
      ..translate(p.dx, p.dy)
      ..rotate((g.az ? 0 : .1 * sin(t * .9 + i)) + .5 * pat)
      ..scale(k, k * (1 + .22 * pat));
    final renk = sayildi ? Renk.gunes : _sonuk;
    c
      ..drawPath(
          _yildizYol,
          Paint()
            ..color = renk
            ..style = PaintingStyle.stroke
            ..strokeWidth = 5
            ..strokeJoin = StrokeJoin.round)
      ..drawPath(_yildizYol, Paint()..color = renk);
    if (sayildi) {
      final m = _sayi(g.no[i]);
      c.scale(.86);
      m.paint(c, Offset(-m.width / 2, -m.height / 2 + 1.5));
    } else {
      c.drawOval(Rect.fromCenter(center: const Offset(-4, -5), width: 6, height: 4), Paint()..color = const Color(0xAAFFFFFF));
    }
    c.restore();
  }

  void _ay(Canvas c, double t) {
    final e = _yay(g.ayT), uyanik = g.ayT < 1.6, r = 50.0;
    final b = Paint();
    c
      ..save()
      ..translate(y.ay.dx, y.ay.dy + (g.az ? 0 : 3 * sin(t * .8)))
      ..scale(y.ayR / r)
      ..drawCircle(Offset.zero, r * (1.24 + (g.az ? 0 : .03 * sin(t * 1.4))), b..color = const Color(0x1AFFE9A8))
      ..rotate(-.16 + (g.az ? 0 : .035 * sin(t * .7)) + .1 * e)
      ..scale(1 + .12 * e, 1 - .12 * e)
      ..drawCircle(Offset.zero, r, b..color = const Color(0xFFFFE9A8))
      ..drawPath(Path.combine(PathOperation.difference, Path()..addOval(Rect.fromCircle(center: Offset.zero, radius: r)), Path()..addOval(Rect.fromCircle(center: const Offset(-13, -10), radius: r))), b..color = const Color(0xFFF2CF77))
      ..drawCircle(const Offset(-32, 12), 5, b..color = const Color(0xFFF2CF77))
      ..drawCircle(const Offset(-24, 27), 3.4, b);

    final cizgi = Paint()
      ..color = Renk.murekkep
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.2
      ..strokeCap = StrokeCap.round;
    for (final x in const [-15.0, 17.0]) {
      if (uyanik) {
        c
          ..drawOval(Rect.fromCenter(center: Offset(x, 0), width: 10, height: 14), b..color = Renk.murekkep)
          ..drawCircle(Offset(x + 1.6, -3), 2.2, b..color = Colors.white);
      } else {
        c.drawArc(Rect.fromCenter(center: Offset(x, -2), width: 14, height: 11), .25, pi - .5, false, cizgi);
      }
      c.drawOval(Rect.fromCenter(center: Offset(x * 1.7, 13), width: 12, height: 8), b..color = const Color(0xFFFFB8A8));
    }
    c.drawArc(Rect.fromCenter(center: Offset(1, uyanik ? 13 : 11), width: uyanik ? 20 : 13, height: uyanik ? 16 : 8), .2, pi - .4, false, cizgi);
    // Uyku şapkası: ucundaki ponpon arkadan gelir
    final sal = (g.az ? 0.0 : 4 * sin(t * 1.3 - .7)) + 16 * _yay(max(0, g.ayT - .06), hiz: 11, sonme: 3.4);
    final uc = Offset(56 + sal * .5, -30 + sal);
    c
      ..drawPath(
          Path()
            ..moveTo(-38, -34)
            ..quadraticBezierTo(-16, -84, 24, -74)
            ..quadraticBezierTo(50, -66, uc.dx + 5, uc.dy)
            ..lineTo(uc.dx - 7, uc.dy)
            ..quadraticBezierTo(44, -44, 33, -36)
            ..quadraticBezierTo(0, -52, -38, -34)
            ..close(),
          b..color = Renk.deniz)
      ..drawPath(
          Path()
            ..moveTo(24, -74)
            ..quadraticBezierTo(50, -66, uc.dx + 5, uc.dy)
            ..lineTo(uc.dx - 7, uc.dy)
            ..quadraticBezierTo(44, -44, 33, -36)
            ..quadraticBezierTo(34, -58, 24, -74)
            ..close(),
          b..color = const Color(0xFF1188A0))
      ..drawPath(
          Path()
            ..moveTo(-40, -32)
            ..quadraticBezierTo(0, -54, 36, -35),
          Paint()
            ..color = const Color(0xFF7FDCEB)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 12
            ..strokeCap = StrokeCap.round)
      ..drawPath(yildizYolu(uc + const Offset(0, 6), 13, ic: .58), b..color = Renk.gunes)
      ..restore();
  }

  @override
  bool shouldRepaint(_GokCizer o) => o.y.s != y.s;
}

/// 300x260 birim: bulut, başlık ve yastık (karakterin arkası)
class _YatakArka extends CustomPainter {
  const _YatakArka();
  static const ahsap = Color(0xFFC9803F), ahsapKoyu = Color(0xFFA8612F);

  @override
  void paint(Canvas c, Size s) {
    c.scale(s.width / 300);
    final b = Paint();
    // Altındaki bulut; gölgesi sağ altta
    void bulut(Color r, Offset o) {
      b.color = r;
      c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-14, 196, 328, 56).shift(o), const Radius.circular(28)), b);
      for (final (x, y, q) in const [(14.0, 204.0, 28.0), (60.0, 190.0, 34.0), (246.0, 190.0, 34.0), (288.0, 206.0, 27.0), (100.0, 232.0, 27.0), (172.0, 236.0, 25.0), (232.0, 234.0, 23.0)]) {
        c.drawCircle(Offset(x, y) + o, q, b);
      }
    }

    bulut(const Color(0xFFA79CEB), const Offset(4, 9));
    bulut(const Color(0xFFE9E5FF), Offset.zero);
    // Yatak başlığı
    final baslik = Path()
      ..moveTo(42, 200)
      ..lineTo(42, 78)
      ..quadraticBezierTo(42, 8, 150, 8)
      ..quadraticBezierTo(258, 8, 258, 78)
      ..lineTo(258, 200)
      ..close();
    c
      ..drawPath(baslik, b..color = ahsap)
      ..save()
      ..clipPath(baslik)
      ..drawPath(
          Path()
            ..moveTo(206, 0)
            ..quadraticBezierTo(252, 90, 222, 210)
            ..lineTo(270, 210)
            ..lineTo(270, 0)
            ..close(),
          b..color = ahsapKoyu)
      ..restore()
      ..drawPath(yildizYolu(const Offset(150, 27), 9), b..color = Renk.gunes);
    // Yastık
    c
      ..drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(60, 74, 184, 84), const Radius.circular(36)), b..color = const Color(0xFFC9DCF0))
      ..drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(56, 70, 182, 82), const Radius.circular(36)), b..color = Colors.white);
  }

  @override
  bool shouldRepaint(_YatakArka o) => false;
}

/// Karakterin önündeki yorgan ve ayak ucu. Yorgan nefesle kabarır, dokununca dalgalanır. Zzz de buradan yükselir.
class _YorganCizer extends CustomPainter {
  _YorganCizer(this.g) : super(repaint: g);
  final _GeceDurumu g;
  static final _desen = yildizYolu(Offset.zero, 8.5);
  static const _benek = [Offset(66, 180), Offset(108, 196), Offset(150, 178), Offset(194, 197), Offset(236, 180)];

  @override
  void paint(Canvas c, Size s) {
    c.scale(s.width / 300);
    final t = g.az ? 0.0 : g.t, e = _yay(g.yorganT, hiz: 17, sonme: 4);
    final nefes = (g.az ? 0.0 : 3.2 * sin(t * 1.7)) + 9 * e;
    final b = Paint();
    Path ust(double kay) => Path()
      ..moveTo(32, 158 + kay)
      ..quadraticBezierTo(40, 138 + kay - nefes * .4, 82, 140 + kay - nefes * .6)
      ..quadraticBezierTo(150, 128 + kay - nefes * 1.5, 218, 140 + kay - nefes * .6)
      ..quadraticBezierTo(260, 138 + kay - nefes * .4, 268, 158 + kay);
    final yorgan = ust(0)
      ..lineTo(272, 222)
      ..lineTo(28, 222)
      ..close();
    c
      ..drawPath(yorgan, b..color = Renk.deniz)
      ..save()
      ..clipPath(yorgan)
      ..drawPath(
          Path()
            ..moveTo(218, 130)
            ..quadraticBezierTo(252, 176, 224, 230)
            ..lineTo(280, 230)
            ..lineTo(280, 130)
            ..close(),
          b..color = const Color(0xFF1188A0));
    for (final (i, o) in _benek.indexed) {
      c
        ..save()
        ..translate(o.dx, o.dy - nefes * .5)
        ..rotate(.3 * i + .3 * e)
        ..drawPath(_desen, b..color = const Color(0xFFFFE08A))
        ..restore();
    }
    c
      ..restore()
      // Kıvrık çarşaf
      ..drawPath(
          ust(4),
          Paint()
            ..color = const Color(0xFFD5E5F4)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 18
            ..strokeCap = StrokeCap.round)
      ..drawPath(
          ust(1),
          Paint()
            ..color = Colors.white
            ..style = PaintingStyle.stroke
            ..strokeWidth = 16
            ..strokeCap = StrokeCap.round);
    // Ayak ucu
    c
      ..drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(30, 208, 240, 22), const Radius.circular(10)), b..color = _YatakArka.ahsap)
      ..drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(30, 220, 240, 10), const Radius.circular(5)), b..color = _YatakArka.ahsapKoyu);
    for (final x in const [24.0, 256.0]) {
      c
        ..drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x, 192, 20, 50), const Radius.circular(8)), b..color = _YatakArka.ahsap)
        ..drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x + 12, 196, 8, 46), const Radius.circular(4)), b..color = _YatakArka.ahsapKoyu)
        ..drawCircle(Offset(x + 10, 189), 11, b..color = Renk.gunes)
        ..drawCircle(Offset(x + 6.5, 185.5), 3, b..color = const Color(0xFFFFE9A8));
    }
    // Zzz
    final z = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    for (var i = 0; i < 3; i++) {
      final f = g.az ? .14 + i * .33 : (t * .26 + i / 3) % 1, k = 4 + 7 * f;
      c.save();
      c.translate(226 + 46 * f + 5 * sin(f * 9), 52 - 76 * f);
      c.drawPath(
          Path()
            ..moveTo(-k, -k)
            ..lineTo(k, -k)
            ..lineTo(-k, k)
            ..lineTo(k, k),
          z
            ..strokeWidth = 3 + 2.4 * f
            ..color = Colors.white.withValues(alpha: sin(f * pi).clamp(0, 1)));
      c.restore();
    }
  }

  @override
  bool shouldRepaint(_YorganCizer o) => false;
}
