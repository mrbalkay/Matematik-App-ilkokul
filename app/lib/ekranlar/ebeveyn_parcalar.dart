// Ebeveyn bölümünün ortak parçaları: geri düğmesi, kart, anahtar, zemin, saat.

import 'dart:math';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../cekirdek/ses.dart';
import '../cekirdek/tema.dart';

Color get solukMurekkep => Renk.murekkep.withValues(alpha: .78);

class GeriDugmesi extends StatelessWidget {
  const GeriDugmesi(this.yaziMetni, {super.key, required this.onTap});
  final String yaziMetni;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ZiplayanDugme(
        etiket: yaziMetni,
        onTap: onTap,
        kalinlik: 4,
        altRenk: const Color(0xFFB9CBDD),
        dolgu: const EdgeInsets.fromLTRB(12, 8, 18, 8),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.chevron_left_rounded, color: Renk.murekkep, size: 32),
            const SizedBox(width: 2),
            Text(yaziMetni, style: yazi(18)),
          ],
        ),
      );
}

class EbeveynKart extends StatelessWidget {
  const EbeveynKart({super.key, this.baslik, this.sag, required this.child, this.renk = Colors.white, this.yanBosluk = 18});
  final String? baslik;
  final Widget? sag;
  final Widget child;
  final Color renk;

  /// Başlık her zaman 18 içeridedir; içerik kenara kadar gitmek isterse 0
  final double yanBosluk;

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(color: renk, borderRadius: BorderRadius.circular(26)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (baslik != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 0, 18, 8),
                child: Row(
                  children: [
                    Expanded(child: Semantics(header: true, child: Text(baslik!, style: yazi(20)))),
                    ?sag,
                  ],
                ),
              ),
            Padding(padding: EdgeInsets.symmetric(horizontal: yanBosluk), child: child),
          ],
        ),
      );
}

/// Satırın tamamı dokunulur. Topuz basılınca yassılır, geçerken esner.
class AnahtarSatiri extends StatefulWidget {
  const AnahtarSatiri({super.key, required this.baslik, this.aciklama, required this.simge, required this.acik, required this.onDegis, this.zemin = const Color(0xFFDDF1F6)});
  final String baslik;
  final String? aciklama;
  final IconData simge;
  final bool acik;
  final ValueChanged<bool> onDegis;
  final Color zemin;

  @override
  State<AnahtarSatiri> createState() => _AnahtarSatiriState();
}

class _AnahtarSatiriState extends State<AnahtarSatiri> {
  bool _basili = false;

  void _degis() {
    HapticFeedback.lightImpact();
    Ses.cal(Efekt.dokun);
    widget.onDegis(!widget.acik);
  }

  @override
  Widget build(BuildContext context) => Semantics(
        toggled: widget.acik,
        label: widget.baslik,
        hint: widget.aciklama,
        onTap: _degis,
        excludeSemantics: true,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (_) => setState(() => _basili = true),
          onTapUp: (_) => setState(() => _basili = false),
          onTapCancel: () => setState(() => _basili = false),
          onTap: _degis,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 52),
            child: Row(
              children: [
                AnimatedScale(
                  scale: _basili ? .86 : 1,
                  duration: const Duration(milliseconds: 300),
                  curve: _basili ? Curves.easeOut : Curves.elasticOut,
                  child: Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(color: widget.zemin, shape: BoxShape.circle),
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 260),
                      transitionBuilder: (c, a) => ScaleTransition(scale: CurvedAnimation(parent: a, curve: Curves.easeOutBack), child: c),
                      child: Icon(widget.simge, key: ValueKey(widget.simge), color: Renk.murekkep, size: 27),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      FittedBox(fit: BoxFit.scaleDown, child: Text(widget.baslik, style: yazi(18, satir: 1.2))),
                      if (widget.aciklama != null) Text(widget.aciklama!, style: yazi(15, kalinlik: FontWeight.w600, renk: solukMurekkep, satir: 1.25)),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                AnimatedContainer(
                  duration: const Duration(milliseconds: 240),
                  width: 64,
                  height: 36,
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(color: widget.acik ? Renk.yaprak : const Color(0xFF9DACBD), borderRadius: BorderRadius.circular(18)),
                  child: AnimatedAlign(
                    duration: const Duration(milliseconds: 360),
                    curve: Curves.easeOutBack,
                    alignment: widget.acik ? Alignment.centerRight : Alignment.centerLeft,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 160),
                      width: _basili ? 36 : 28,
                      height: 28,
                      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14)),
                      child: Icon(widget.acik ? Icons.check_rounded : Icons.close_rounded, size: 20, color: widget.acik ? Renk.yaprakKoyu : const Color(0xFF5C6B80)),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
}

/// Yavaşça süzülen artı, eksi, çarpı ve eşittir işaretleri. Hareket azaltılmışsa durur.
class IsaretZemini extends StatefulWidget {
  const IsaretZemini({super.key, required this.renk});
  final Color renk;

  @override
  State<IsaretZemini> createState() => _IsaretZeminiState();
}

class _IsaretZeminiState extends State<IsaretZemini> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(seconds: 24));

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
  Widget build(BuildContext context) => IgnorePointer(child: RepaintBoundary(child: CustomPaint(size: Size.infinite, painter: _IsaretCizer(_c, widget.renk))));
}

class _IsaretCizer extends CustomPainter {
  _IsaretCizer(this.a, this.renk)
      : _boya = Paint()..color = renk,
        super(repaint: a);
  final Animation<double> a;
  final Color renk;
  final Paint _boya;
  static final _cubuk = RRect.fromRectAndRadius(const Rect.fromLTWH(-15, -4, 30, 8), const Radius.circular(4));

  @override
  void paint(Canvas c, Size s) {
    final t = a.value * 2 * pi;
    final sutun = max(3, (s.width / 120).floor()), satir = max(1, (s.height / 130).round());
    final gx = s.width / sutun, gy = s.height / satir;
    for (var y = 0; y < satir; y++) {
      for (var x = 0; x < sutun; x++) {
        final i = y * sutun + x, f = i * 1.7;
        c
          ..save()
          ..translate((x + .5 + (y.isOdd ? .22 : -.22)) * gx + 10 * sin(t + f), (y + .5) * gy + 12 * cos(t * 2 + f))
          ..rotate((i.isEven ? 1 : -1) * .3 * sin(t + f) + (i % 4 == 2 ? pi / 4 : 0))
          ..scale(.9 + .12 * sin(t * 3 + f));
        switch (i % 4) {
          case 0 || 2:
            c
              ..drawRRect(_cubuk, _boya)
              ..rotate(pi / 2)
              ..drawRRect(_cubuk, _boya);
          case 1:
            c.drawRRect(_cubuk, _boya);
          default:
            c
              ..translate(0, -7)
              ..drawRRect(_cubuk, _boya)
              ..translate(0, 14)
              ..drawRRect(_cubuk, _boya);
        }
        c.restore();
      }
    }
  }

  @override
  bool shouldRepaint(_IsaretCizer o) => o.renk != renk;
}

/// Günlük süreyi gösteren saat: tam tur 120 dakikadır. 0: sınırsız.
class SureSaati extends StatelessWidget {
  const SureSaati(this.dakika, {super.key, this.boyut = 60});
  final int dakika;
  final double boyut;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder(
        tween: Tween(end: dakika == 0 ? 1.0 : dakika / 120),
        duration: const Duration(milliseconds: 520),
        curve: Curves.easeOutBack,
        builder: (_, v, _) => CustomPaint(size: Size.square(boyut), painter: _SaatCizer(v, dakika == 0)),
      );
}

class _SaatCizer extends CustomPainter {
  _SaatCizer(this.oran, this.sinirsiz);
  final double oran;
  final bool sinirsiz;

  @override
  void paint(Canvas c, Size s) {
    final m = s.center(Offset.zero), r = s.width / 2, b = Paint();
    c
      ..drawCircle(m, r, b..color = Renk.deniz)
      ..drawCircle(m, r * .8, b..color = Colors.white)
      ..drawArc(Rect.fromCircle(center: m, radius: r * .8), -pi / 2, 2 * pi * oran, true, b..color = sinirsiz ? const Color(0xFFC9EFD3) : const Color(0xFFFFE08A));
    for (var i = 0; i < 8; i++) {
      c.drawCircle(m + Offset(sin(i * pi / 4), -cos(i * pi / 4)) * r * .64, r * .045, b..color = Renk.murekkep);
    }
    final cizgi = Paint()
      ..color = Renk.murekkep
      ..strokeWidth = r * .13
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    if (sinirsiz) {
      final x = r * .36;
      c.drawPath(
          Path()
            ..moveTo(m.dx, m.dy)
            ..cubicTo(m.dx + x * .6, m.dy - x * .9, m.dx + x * 1.3, m.dy - x * .6, m.dx + x * 1.25, m.dy)
            ..cubicTo(m.dx + x * 1.3, m.dy + x * .6, m.dx + x * .6, m.dy + x * .9, m.dx, m.dy)
            ..cubicTo(m.dx - x * .6, m.dy - x * .9, m.dx - x * 1.3, m.dy - x * .6, m.dx - x * 1.25, m.dy)
            ..cubicTo(m.dx - x * 1.3, m.dy + x * .6, m.dx - x * .6, m.dy + x * .9, m.dx, m.dy),
          cizgi);
      return;
    }
    final a = 2 * pi * oran;
    c
      ..drawLine(m, m + Offset(0, -r * .5), cizgi)
      ..drawLine(m, m + Offset(sin(a), -cos(a)) * r * .42, cizgi..color = Renk.nar)
      ..drawCircle(m, r * .1, b..color = Renk.murekkep);
  }

  @override
  bool shouldRepaint(_SaatCizer o) => o.oran != oran || o.sinirsiz != sinirsiz;
}

/// Kare artı ya da eksi düğmesi; [onTap] null ise soluk
class AdimDugmesi extends StatelessWidget {
  const AdimDugmesi(this.anahtar, this.simge, this.etiket, this.onTap, {super.key});
  final String anahtar, etiket;
  final IconData simge;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => ZiplayanDugme(
        key: ValueKey(anahtar),
        etiket: etiket,
        renk: onTap == null ? const Color(0xFFF0F4F8) : const Color(0xFFDDE8F1),
        altRenk: onTap == null ? const Color(0xFFE2E9F0) : const Color(0xFFB4C6D6),
        kalinlik: 4,
        dolgu: EdgeInsets.zero,
        onTap: onTap,
        child: SizedBox.square(dimension: 48, child: Icon(simge, size: 30, color: Renk.murekkep.withValues(alpha: onTap == null ? .3 : 1))),
      );
}

/// Simge, metin ve ok: başka bir ekran ya da işlem açar
class SatirDugmesi extends StatelessWidget {
  const SatirDugmesi({super.key, required this.simge, required this.metin, required this.onTap, this.tehlikeli = false});
  final IconData simge;
  final String metin;
  final VoidCallback? onTap;
  final bool tehlikeli;

  @override
  Widget build(BuildContext context) {
    final renk = tehlikeli ? const Color(0xFFA32A1A) : Renk.murekkep;
    return ZiplayanDugme(
      renk: tehlikeli ? const Color(0xFFFFE1DB) : const Color(0xFFDDF1F6),
      altRenk: tehlikeli ? const Color(0xFFF0B9AE) : const Color(0xFFA9D3DE),
      kalinlik: 4,
      yaricap: 22,
      onTap: onTap,
      child: Row(
        children: [
          Icon(simge, color: renk, size: 24),
          const SizedBox(width: 10),
          Expanded(child: Text(metin, style: yazi(17, renk: renk))),
          Icon(Icons.chevron_right_rounded, color: renk, size: 26),
        ],
      ),
    );
  }
}

/// Sarı bilgi kutusu, isteğe bağlı düğmeyle
class BilgiKutusu extends StatelessWidget {
  const BilgiKutusu({super.key, required this.baslik, required this.metin, this.dugme, this.onTap, this.ust = 12});
  final String baslik, metin;
  final String? dugme;
  final VoidCallback? onTap;
  final double ust;

  @override
  Widget build(BuildContext context) => Container(
        margin: EdgeInsets.only(top: ust),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: const Color(0xFFFFF1C9), borderRadius: BorderRadius.circular(18)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.info_rounded, color: Renk.murekkep, size: 26),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(baslik, style: yazi(17, satir: 1.25)),
                      Text(metin, style: yazi(15, kalinlik: FontWeight.w600, satir: 1.32)),
                    ],
                  ),
                ),
              ],
            ),
            if (dugme != null) ...[
              const SizedBox(height: 10),
              ZiplayanDugme(renk: Renk.gunes, altRenk: Renk.gunesKoyu, kalinlik: 4, yaricap: 20, onTap: onTap, child: FittedBox(fit: BoxFit.scaleDown, child: Text(dugme!, style: yazi(17)))),
            ],
          ],
        ),
      );
}
