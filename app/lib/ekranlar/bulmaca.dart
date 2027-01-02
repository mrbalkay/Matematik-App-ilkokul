// Hatırlatmadan açılan mini bulmaca: tek soru, üç balon cevap. Yanlışta ceza yok, balon sallanır ve ipucu gelir.

import 'dart:async';
import 'dart:math';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../cekirdek/bildirim_plan.dart';
import '../cekirdek/konusma.dart';
import '../cekirdek/durum.dart';
import '../cekirdek/ses.dart';
import '../cekirdek/tema.dart';
import '../karakterler/efektler.dart';
import '../karakterler/karakter.dart';
import 'harita_balon.dart';
import 'muzik_dugmesi.dart';

/// Doğru cevap ve yakınındaki iki sayı, karışık sırada. Aynı bulmaca hep aynı seçenekleri verir.
List<int> bulmacaSecenekleri(PlanliBildirim b) {
  final c = b.cevap!, r = Random(c * 31 + b.a!), s = {c};
  final adaylar = [
    if (b.islem == 'x') ...[c + b.a!, c - b.b!] else ...[c + 1, c - 1],
    c + 2,
    c - 2,
    c + 3,
  ].where((n) => n > 0).toList();
  while (s.length < 3) {
    s.add(adaylar.removeAt(r.nextInt(min(3, adaylar.length))));
  }
  return s.toList()..shuffle(r);
}

class BulmacaEkrani extends StatefulWidget {
  const BulmacaEkrani(this.bulmaca, {super.key});
  final PlanliBildirim bulmaca;

  @override
  State<BulmacaEkrani> createState() => _BulmacaEkraniState();
}

class _BulmacaEkraniState extends State<BulmacaEkrani> with TickerProviderStateMixin {
  late final _secenekler = bulmacaSecenekleri(widget.bulmaca);
  late final _salinim = AnimationController(vsync: this, duration: const Duration(seconds: 4));
  late final _titre = AnimationController(vsync: this, duration: const Duration(milliseconds: 520));
  final _yanlis = <int>{};
  int? _sallanan;
  bool _dogru = false, _cikiyor = false;
  Timer? _ruhSure;
  Ruh _ruh = Ruh.konusuyor;

  PlanliBildirim get b => widget.bulmaca;

  @override
  void initState() {
    super.initState();
    Ses.konus(_okunus);
    _ruhSure = Timer(const Duration(milliseconds: 2600), () => _ruhAyarla(Ruh.bosta));
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    hareketAz(context) ? _salinim.stop() : (_salinim.isAnimating ? null : _salinim.repeat());
  }

  @override
  void dispose() {
    _ruhSure?.cancel();
    _salinim.dispose();
    _titre.dispose();
    if (!_cikiyor) Ses.sus();
    super.dispose();
  }

  void _ruhAyarla(Ruh r) {
    if (mounted) setState(() => _ruh = r);
  }

  String get _okunus => bulmacaSoylenisi(b.metin, b.a!, b.b!, b.islem!);

  String get _ipucu => switch (b.islem) {
        '+' => '${b.a} sayısından başla, ${b.b} tane daha say.',
        '-' => '${b.a} sayısından geriye ${b.b} tane say.',
        _ => '${b.b} sayısını ${b.a} kez topla.',
      };

  void _sec(int n) {
    if (_dogru) return;
    _ruhSure?.cancel();
    if (n == b.cevap) {
      HapticFeedback.mediumImpact();
      Ses.cal(Efekt.pat);
      Ses.konus('Bravo! Cevap $n.');
      setState(() {
        _dogru = true;
        _ruh = Ruh.dans;
      });
      return;
    }
    HapticFeedback.lightImpact();
    Ses.cal(Efekt.yanlis, ses: .5);
    Ses.konus(_ipucu);
    setState(() {
      _yanlis.add(n);
      _sallanan = n;
      _ruh = Ruh.dusunuyor;
    });
    _titre.forward(from: 0);
    _ruhSure = Timer(const Duration(milliseconds: 2400), () => _ruhAyarla(Ruh.bosta));
  }

  void _don() {
    if (_cikiyor) return;
    _cikiyor = true;
    Ses.sus();
    unawaited(Navigator.of(context).maybePop());
  }

  @override
  Widget build(BuildContext context) {
    final p = context.select<Durum, Profil?>((d) => d.profil);
    return Scaffold(
      backgroundColor: const Color(0xFF8FDDF0),
      body: LayoutBuilder(builder: (context, k) {
        final w = k.maxWidth, h = k.maxHeight, o = (w / 390).clamp(.9, 1.6), kisa = h < 720;
        final kar = min(w * .52, h * (kisa ? .25 : .3)), balon = min(104.0 * o, (w - 56) / 3);
        return Stack(
          children: [
            Positioned(
              left: -w * .1,
              right: -w * .1,
              bottom: -h * .1,
              height: h * .46,
              child: const DecoratedBox(decoration: ShapeDecoration(color: Color(0xFF8ED86A), shape: OvalBorder())),
            ),
            SafeArea(
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                    child: Row(
                      children: [
                        ZiplayanDugme(key: const ValueKey('bulmaca_geri'), etiket: 'Haritaya dön', kalinlik: 4, dolgu: EdgeInsets.zero, onTap: _don, child: const Icon(Icons.arrow_back_ios_new_rounded, color: Renk.murekkep)),
                        const SizedBox(width: 12),
                        Expanded(child: FittedBox(fit: BoxFit.scaleDown, child: Text('Mini bulmaca', style: yazi(30 * (o > 1 ? 1.2 : 1))))),
                        const SizedBox(width: 12),
                        const MuzikDugmesi(),
                      ],
                    ),
                  ),
                  SizedBox(height: kisa ? 10 : 22),
                  ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: min(w - 40, 420 * o)),
                    child: Semantics(
                      liveRegion: true,
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 260),
                        child: KonusmaBalonu(_dogru ? 'Bravo! Cevap ${b.cevap}.' : (_yanlis.isEmpty ? b.metin : _ipucu), key: ValueKey((_dogru, _yanlis.isEmpty)), boy: (_dogru ? 26 : 21) * (o > 1 ? 1.25 : 1)),
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Stack(
                    clipBehavior: Clip.none,
                    alignment: Alignment.center,
                    children: [
                      if (_dogru) Positioned.fill(child: OverflowBox(maxWidth: kar * 2, maxHeight: kar * 2, child: Patlama(boyut: kar * 1.9, adet: 26, tohum: b.cevap!))),
                      Karakter(tur: b.karakter, kiyafet: p?.tur == b.karakter ? p!.kiyafet : Kiyafet.yok, ruh: _ruh, boyut: kar, onDokun: () => Ses.konus(_dogru ? 'Harika gidiyorsun!' : _okunus)),
                    ],
                  ),
                  const Spacer(),
                  SizedBox(
                    height: balon * 1.55,
                    child: _dogru
                        ? Center(
                            child: ZiplayanDugme(
                              key: const ValueKey('bulmaca_oyna'),
                              renk: Renk.gunes,
                              altRenk: Renk.gunesKoyu,
                              yaricap: 34,
                              dolgu: const EdgeInsets.symmetric(horizontal: 34, vertical: 14),
                              onTap: _don,
                              child: Text('Haritaya git', style: yazi(26 * (o > 1 ? 1.2 : 1))),
                            ),
                          )
                        : Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              for (final (i, n) in _secenekler.indexed)
                                Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 6),
                                  child: AnimatedBuilder(
                                    animation: Listenable.merge([_salinim, _titre]),
                                    builder: (_, c) => Transform.translate(
                                      offset: Offset(_sallanan == n ? sin(_titre.value * pi * 6) * 9 * (1 - _titre.value) : 0, sin((_salinim.value + i / 3) * 2 * pi) * 6),
                                      child: c,
                                    ),
                                    child: _Balon(n, boy: balon, renk: const [Renk.nar, Renk.gunes, Renk.yaprak][i], sonuk: _yanlis.contains(n), onTap: () => _sec(n)),
                                  ),
                                ),
                            ],
                          ),
                  ),
                  SizedBox(height: kisa ? 14 : 34),
                ],
              ),
            ),
          ],
        );
      }),
    );
  }
}

class _Balon extends StatelessWidget {
  const _Balon(this.sayi, {required this.boy, required this.renk, required this.sonuk, required this.onTap});
  final int sayi;
  final double boy;
  final Color renk;
  final bool sonuk;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        label: '$sayi',
        excludeSemantics: true,
        onTap: onTap,
        child: GestureDetector(
          key: ValueKey('bulmaca_$sayi'),
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: AnimatedOpacity(
            duration: const Duration(milliseconds: 260),
            opacity: sonuk ? .45 : 1,
            child: SizedBox(
              width: boy,
              height: boy * 1.35,
              child: CustomPaint(
                painter: _BalonCizer(renk),
                child: Align(alignment: const Alignment(0, -.34), child: Text('$sayi', style: yazi(boy * .4, renk: renk == Renk.gunes ? Renk.murekkep : Colors.white))),
              ),
            ),
          ),
        ),
      );
}

class _BalonCizer extends CustomPainter {
  _BalonCizer(this.renk);
  final Color renk;

  @override
  void paint(Canvas c, Size s) {
    final w = s.width, m = Offset(w / 2, w * .52), koyu = Color.lerp(renk, Renk.murekkep, .22)!;
    c
      ..drawPath(
          Path()
            ..moveTo(w / 2, w * 1.08)
            ..cubicTo(w * .36, w * 1.18, w * .64, w * 1.24, w / 2, s.height),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3
            ..strokeCap = StrokeCap.round
            ..color = Colors.white)
      ..drawOval(Rect.fromCenter(center: m, width: w * .92, height: w * 1.02), Paint()..color = renk)
      ..drawPath(
          Path()
            ..moveTo(w / 2, w * 1.0)
            ..lineTo(w * .42, w * 1.1)
            ..lineTo(w * .58, w * 1.1)
            ..close(),
          Paint()..color = koyu)
      ..drawOval(Rect.fromCenter(center: Offset(w * .3, w * .27), width: w * .15, height: w * .24), Paint()..color = Colors.white.withValues(alpha: .55));
  }

  @override
  bool shouldRepaint(_BalonCizer o) => o.renk != renk;
}
