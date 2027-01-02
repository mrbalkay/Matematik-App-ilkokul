// Ebeveyn kapısı: önce basılı tutma, sonra iki basamaklı iki sayının çarpımı. Çocuk ayarlara tek başına giremesin diye.

import 'dart:async';
import 'dart:math';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../cekirdek/durum.dart';
import '../cekirdek/ses.dart';
import '../cekirdek/tema.dart';
import '../karakterler/karakter.dart';
import '../uygulama.dart';
import 'ebeveyn_parcalar.dart';
import 'muzik_dugmesi.dart';

/// Kapıyı ayrı ekranda açar. Yalnızca ebeveyn geçerse true döner.
Future<bool> ebeveynKapisiAc(BuildContext context) async {
  final gecti = await Navigator.of(context).push<bool>(gecis(Builder(
    builder: (c) => EbeveynKapisi(onGecti: () => Navigator.of(c).pop(true), onVazgec: () => Navigator.of(c).pop(false)),
  )));
  return gecti ?? false;
}

class EbeveynKapisi extends StatefulWidget {
  const EbeveynKapisi({super.key, required this.onGecti, required this.onVazgec});
  final VoidCallback onGecti;
  final VoidCallback onVazgec;

  /// Kapı kapatılıp açılınca mola atlanamasın diye ortak tutulur
  static int _yanlis = 0;
  static int _mola = 0;

  @visibleForTesting
  static void sifirla() {
    _yanlis = 0;
    _mola = 0;
  }

  @override
  State<EbeveynKapisi> createState() => _EbeveynKapisiState();
}

class _EbeveynKapisiState extends State<EbeveynKapisi> with TickerProviderStateMixin {
  static const _molaSuresi = 10;
  final _rastgele = Random();
  // preserve: "hareketi azalt" açıkken Flutter süreleri kısaltır, kilit bir anda açılırdı
  late final _tutma = AnimationController(vsync: this, animationBehavior: AnimationBehavior.preserve, duration: const Duration(milliseconds: 1600), reverseDuration: const Duration(milliseconds: 320))
    ..addStatusListener((s) {
      if (s == AnimationStatus.completed) _soruyaGec();
    });
  late final _sallan = AnimationController(vsync: this, duration: const Duration(milliseconds: 480));
  Timer? _molaSayaci, _bitis;
  bool _soruda = false;
  bool _dogru = false;
  String _yanit = '';
  String _mesaj = '';
  late int _a, _b;

  int get _mola => EbeveynKapisi._mola;

  @override
  void initState() {
    super.initState();
    _yeniSoru();
    if (_mola > 0) _molaBaslat();
  }

  @override
  void dispose() {
    _molaSayaci?.cancel();
    _bitis?.cancel();
    _tutma.dispose();
    _sallan.dispose();
    super.dispose();
  }

  void _yeniSoru() {
    // Oyunda bir çarpan hep tek basamaklıdır; burada ikisi de iki basamaklı ki oynayan çocuk geçemesin
    _a = 12 + _rastgele.nextInt(8);
    _b = 12 + _rastgele.nextInt(8);
    _yanit = '';
  }

  void _soruyaGec() {
    if (_soruda || !mounted) return;
    HapticFeedback.mediumImpact();
    Ses.cal(Efekt.hop);
    setState(() => _soruda = true);
  }

  void _molaBaslat() {
    _molaSayaci?.cancel();
    _molaSayaci = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return;
      setState(() {
        if (--EbeveynKapisi._mola <= 0) {
          EbeveynKapisi._mola = 0;
          _mesaj = '';
          t.cancel();
        }
      });
    });
  }

  void _rakam(int r) {
    if (_dogru || _mola > 0 || _yanit.length >= 3) return;
    setState(() {
      _mesaj = '';
      _yanit += '$r';
    });
  }

  void _geriAl() {
    if (_dogru || _yanit.isEmpty) return;
    setState(() => _yanit = _yanit.substring(0, _yanit.length - 1));
  }

  void _denetle() {
    if (_dogru || _mola > 0 || _yanit.isEmpty) return;
    if (int.parse(_yanit) == _a * _b) {
      EbeveynKapisi._yanlis = 0;
      Ses.cal(Efekt.dogru, ses: .5);
      setState(() {
        _dogru = true;
        _mesaj = 'Kapı açıldı.';
      });
      _bitis = Timer(const Duration(milliseconds: 620), () {
        if (mounted) widget.onGecti();
      });
      return;
    }
    Ses.cal(Efekt.yanlis, ses: .4);
    unawaited(_sallan.forward(from: 0));
    setState(() {
      _yeniSoru();
      _mesaj = 'Olmadı. Yeni bir soru geldi.';
      if (++EbeveynKapisi._yanlis % 3 == 0) {
        EbeveynKapisi._mola = _molaSuresi;
        _molaBaslat();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final profil = context.select<Durum, Profil?>((d) => d.profil);
    return Scaffold(
      backgroundColor: Renk.murekkep,
      body: AnnotatedRegion(
        value: SystemUiOverlayStyle.light,
        child: Stack(
          children: [
            const Positioned.fill(child: IsaretZemini(renk: Color(0xFF2A3B72))),
            SafeArea(
              child: LayoutBuilder(builder: (context, k) {
                final genis = min(k.maxWidth - 32, 420.0);
                final kisa = k.maxHeight < 700;
                final boy = kisa ? 92.0 : 128.0;
                return Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [GeriDugmesi('Geri dön', key: const ValueKey('kapi_geri'), onTap: widget.onVazgec), const MuzikDugmesi()],
                      ),
                    ),
                    Expanded(
                      child: Center(
                        child: SingleChildScrollView(
                          child: Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: SizedBox(
                              width: genis,
                              child: Stack(
                                alignment: Alignment.topCenter,
                                children: [
                                  // Bekçi: kartın üst kenarından bakar
                                  Karakter(tur: profil?.tur ?? KarakterTuru.kedi, kiyafet: profil?.kiyafet ?? Kiyafet.yok, boyut: boy, ruh: _dogru ? Ruh.mutlu : (_soruda ? Ruh.dusunuyor : Ruh.bosta)),
                                  Padding(
                                    padding: EdgeInsets.only(top: boy * .98),
                                    child: AnimatedBuilder(
                                      animation: _sallan,
                                      builder: (_, c) => Transform.translate(offset: Offset(hareketAz(context) ? 0 : sin(_sallan.value * pi * 5) * 11 * (1 - _sallan.value), 0), child: c),
                                      child: Container(
                                        width: genis,
                                        padding: EdgeInsets.fromLTRB(20, kisa ? 16 : 22, 20, kisa ? 14 : 22),
                                        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(32)),
                                        child: AnimatedSize(
                                          duration: const Duration(milliseconds: 260),
                                          curve: Curves.easeOutCubic,
                                          alignment: Alignment.topCenter,
                                          child: _soruda ? _soruBolumu(kisa) : _tutBolumu(),
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              }),
            ),
          ],
        ),
      ),
    );
  }

  Widget _tutBolumu() => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Semantics(header: true, child: Text('Burası büyükler için', textAlign: TextAlign.center, style: yazi(28))),
          const SizedBox(height: 4),
          Text('Açmak için kilidi basılı tutun.', textAlign: TextAlign.center, style: yazi(18, kalinlik: FontWeight.w600)),
          const SizedBox(height: 18),
          // Ekran okuyucuda etkinleştirmek yeter; asıl engel sonraki sorudur
          Semantics(
            button: true,
            label: 'Kilit. Ebeveyn kapısını açmak için basılı tutun.',
            onTap: _soruyaGec,
            excludeSemantics: true,
            // Listener: uzun basarken parmağın az kayması tutmayı bozmasın
            child: Listener(
              key: const ValueKey('kapi_kilit'),
              behavior: HitTestBehavior.opaque,
              onPointerDown: (_) {
                Ses.cal(Efekt.dokun);
                _tutma.forward();
              },
              onPointerUp: (_) => _birak(),
              onPointerCancel: (_) => _birak(),
              child: RepaintBoundary(child: CustomPaint(size: const Size.square(164), painter: _KilitCizer(_tutma))),
            ),
          ),
          const SizedBox(height: 8),
        ],
      );

  void _birak() {
    if (!_soruda && !_tutma.isCompleted) _tutma.reverse();
  }

  Widget _soruBolumu(bool kisa) {
    final molada = _mola > 0;
    final bosluk = kisa ? 7.0 : 10.0;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 320),
          reverseDuration: const Duration(milliseconds: 1),
          transitionBuilder: (c, a) => ScaleTransition(scale: CurvedAnimation(parent: a, curve: Curves.easeOutBack), child: FadeTransition(opacity: a, child: c)),
          child: Semantics(
            key: ValueKey('$_a$_b'),
            header: true,
            label: '$_a çarpı $_b kaç eder?',
            excludeSemantics: true,
            child: FittedBox(fit: BoxFit.scaleDown, child: Text('$_a × $_b kaç eder?', key: const ValueKey('kapi_soru'), style: yazi(kisa ? 28 : 32))),
          ),
        ),
        SizedBox(height: bosluk),
        Semantics(
          label: _yanit.isEmpty ? 'Yanıt boş' : 'Yanıt: $_yanit',
          excludeSemantics: true,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 240),
            height: kisa ? 50 : 60,
            width: 168,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: _dogru ? Renk.dogru : const Color(0xFFEAF2F8), borderRadius: BorderRadius.circular(20)),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (_yanit.isEmpty) Text('?', style: yazi(32, renk: Renk.murekkep.withValues(alpha: .35))),
                for (var i = 0; i < _yanit.length; i++)
                  TweenAnimationBuilder(
                    key: ValueKey('hane$i'),
                    tween: Tween(begin: .4, end: 1.0),
                    duration: const Duration(milliseconds: 260),
                    curve: Curves.easeOutBack,
                    builder: (_, v, c) => Transform.scale(scale: v, child: c),
                    child: Padding(padding: const EdgeInsets.symmetric(horizontal: 2), child: Text(_yanit[i], style: yazi(34))),
                  ),
                if (_dogru) const Padding(padding: EdgeInsets.only(left: 6), child: Icon(Icons.check_rounded, color: Renk.murekkep, size: 30)),
              ],
            ),
          ),
        ),
        SizedBox(
          height: kisa ? 26 : 32,
          child: Center(
            child: Semantics(
              liveRegion: true,
              child: FittedBox(fit: BoxFit.scaleDown, child: Text(molada ? 'Kısa bir mola: $_mola saniye' : _mesaj, key: const ValueKey('kapi_mesaj'), style: yazi(16, kalinlik: FontWeight.w700))),
            ),
          ),
        ),
        for (final satir in const [
          [1, 2, 3],
          [4, 5, 6],
          [7, 8, 9],
          [-1, 0, -2],
        ])
          Padding(
            padding: EdgeInsets.only(top: satir.first == 1 ? 0 : bosluk - 2),
            child: Row(
              children: [
                for (final (i, r) in satir.indexed) ...[
                  if (i > 0) SizedBox(width: bosluk),
                  Expanded(child: _tus(r, kisa, molada)),
                ],
              ],
            ),
          ),
      ],
    );
  }

  Widget _tus(int r, bool kisa, bool molada) {
    final tamam = r == -2, sil = r == -1;
    final acik = !molada && !_dogru && (!(tamam || sil) || _yanit.isNotEmpty);
    return ZiplayanDugme(
      key: ValueKey(tamam ? 'tus_tamam' : (sil ? 'tus_sil' : 'tus_$r')),
      etiket: tamam ? 'Tamam' : (sil ? 'Son rakamı sil' : '$r'),
      renk: !acik ? const Color(0xFFEDF1F5) : (tamam ? Renk.gunes : const Color(0xFFDDF1F6)),
      altRenk: !acik ? const Color(0xFFDCE3EA) : (tamam ? Renk.gunesKoyu : const Color(0xFFA9D3DE)),
      yaricap: 20,
      kalinlik: 4,
      dolgu: EdgeInsets.zero,
      onTap: acik ? () => tamam ? _denetle() : (sil ? _geriAl() : _rakam(r)) : null,
      child: SizedBox(
        height: kisa ? 48 : 58,
        child: Center(
          child: switch (r) {
            -1 => Icon(Icons.backspace_rounded, size: 26, color: Renk.murekkep.withValues(alpha: acik ? 1 : .35)),
            -2 => Icon(Icons.check_rounded, size: 34, color: Renk.murekkep.withValues(alpha: acik ? 1 : .35)),
            _ => Text('$r', style: yazi(28, renk: Renk.murekkep.withValues(alpha: acik ? 1 : .35))),
          },
        ),
      ),
    );
  }
}

/// Basılı tutuldukça halkası dolan, titreyip halkası yükselen kilit
class _KilitCizer extends CustomPainter {
  _KilitCizer(this.a) : super(repaint: a);
  final Animation<double> a;

  static final _govde = RRect.fromRectAndRadius(const Rect.fromLTWH(-27, -8, 54, 44), const Radius.circular(13));
  static final _golge = Path()
    ..moveTo(14, -8)
    ..quadraticBezierTo(27, -8, 27, 5)
    ..lineTo(27, 23)
    ..quadraticBezierTo(27, 36, 14, 36)
    ..lineTo(-2, 36)
    ..quadraticBezierTo(18, 22, 14, -8)
    ..close();

  @override
  void paint(Canvas c, Size s) {
    final t = a.value, m = s.center(Offset.zero), r = s.width / 2 - 8;
    final cizgi = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 14
      ..strokeCap = StrokeCap.round;
    c
      ..drawCircle(m, r, cizgi..color = const Color(0xFFDDF1F6))
      ..drawCircle(m, r - 14 - 5 * sin(t * pi), Paint()..color = Renk.gunes);
    if (t > 0) c.drawArc(Rect.fromCircle(center: m, radius: r), -pi / 2, 2 * pi * t, false, cizgi..color = Renk.yaprak);
    final k = 1 - .1 * sin(t * pi);
    c
      ..save()
      ..translate(m.dx, m.dy)
      ..rotate(sin(t * pi * 14) * .05 * t)
      ..scale(1.12 * (2 - k), 1.12 * k);
    final kalkis = 7 * Curves.easeInOut.transform(t);
    c
      ..drawPath(
          Path()
            ..moveTo(-16, -6)
            ..lineTo(-16, -18 - kalkis)
            ..arcToPoint(Offset(16, -18 - kalkis), radius: const Radius.circular(16))
            ..lineTo(16, -6 - (t > .9 ? 9 : 0)),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 10
            ..strokeCap = StrokeCap.round
            ..color = Renk.murekkep)
      ..drawRRect(_govde, Paint()..color = Renk.murekkep)
      ..drawPath(_golge, Paint()..color = const Color(0xFF131E42))
      ..drawCircle(const Offset(0, 9), 6.5, Paint()..color = Colors.white)
      ..drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-3, 9, 6, 15), const Radius.circular(3)), Paint()..color = Colors.white)
      ..restore();
  }

  @override
  bool shouldRepaint(_KilitCizer o) => false;
}
