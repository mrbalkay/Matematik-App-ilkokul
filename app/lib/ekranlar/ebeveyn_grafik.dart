// Son yedi günün dakika grafiği. Çubuklar sırayla yükselir; dokunulan çubuk ezilip zıplar.

import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../cekirdek/durum.dart';
import '../cekirdek/ses.dart';
import '../cekirdek/tema.dart';

const _kisaGun = ['Pzt', 'Sal', 'Çar', 'Per', 'Cum', 'Cmt', 'Paz'];
const _uzunGun = ['Pazartesi', 'Salı', 'Çarşamba', 'Perşembe', 'Cuma', 'Cumartesi', 'Pazar'];

class GunDakika {
  const GunDakika(this.haftaGunu, this.dakika, {required this.bugun});

  /// 1: Pazartesi
  final int haftaGunu;
  final int dakika;
  final bool bugun;

  String get kisa => _kisaGun[haftaGunu - 1];
  String get uzun => bugun ? 'Bugün' : _uzunGun[haftaGunu - 1];
}

/// Bugünle biten yedi gün. Bir dakikadan kısa oyun da 1 sayılır ki oynanan gün boş görünmesin.
List<GunDakika> sonYediGun(Durum d, Profil p) => [
      for (var i = 6; i >= 0; i--)
        () {
          final g = DateTime(d.simdi.year, d.simdi.month, d.simdi.day - i);
          final s = p.saniyeler[d.gunAnahtari(g)] ?? 0;
          return GunDakika(g.weekday, s == 0 ? 0 : max(1, (s / 60).round()), bugun: i == 0);
        }(),
    ];

class HaftaGrafigi extends StatefulWidget {
  const HaftaGrafigi({super.key, required this.gunler, required this.ad, this.onDokun, this.yukseklik = 176});
  final double yukseklik;
  final List<GunDakika> gunler;
  final String ad;
  final VoidCallback? onDokun;

  @override
  State<HaftaGrafigi> createState() => _HaftaGrafigiState();
}

class _HaftaGrafigiState extends State<HaftaGrafigi> with TickerProviderStateMixin {
  late final _buyume = AnimationController(vsync: this, duration: const Duration(milliseconds: 1150));
  late final _dokunma = AnimationController(vsync: this, duration: const Duration(milliseconds: 620));
  int? _secili;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_buyume.isAnimating || _buyume.isCompleted) return;
    hareketAz(context) ? _buyume.value = 1 : _buyume.forward();
  }

  @override
  void dispose() {
    _buyume.dispose();
    _dokunma.dispose();
    super.dispose();
  }

  void _sec(int i) {
    Ses.cal(Efekt.hop, ses: .4);
    setState(() => _secili = i);
    hareketAz(context) ? _dokunma.value = 1 : _dokunma.forward(from: 0);
    widget.onDokun?.call();
  }

  @override
  Widget build(BuildContext context) {
    final bos = widget.gunler.every((g) => g.dakika == 0);
    final s = _secili == null ? null : widget.gunler[_secili!];
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18),
          child: Align(
            alignment: Alignment.centerLeft,
            child: Semantics(
              liveRegion: true,
              child: Text(
                bos ? '${widget.ad} bir oyun oynayınca dakikaları burada görünür.' : (s == null ? 'Bir güne dokunarak süresini görün.' : '${s.uzun}: ${s.dakika == 0 ? 'oynamadı' : '${s.dakika} dakika'}'),
                key: const ValueKey('grafik_bilgi'),
                style: yazi(16, kalinlik: s == null ? FontWeight.w600 : FontWeight.w800, renk: s == null ? solukYazi : Renk.murekkep, satir: 1.25),
              ),
            ),
          ),
        ),
        const SizedBox(height: 4),
        SizedBox(
          height: widget.yukseklik,
          child: Stack(
            children: [
              Positioned.fill(
                child: RepaintBoundary(
                  child: CustomPaint(painter: _GrafikCizer(widget.gunler, _buyume, _dokunma, _secili, bos, MediaQuery.textScalerOf(context))),
                ),
              ),
              if (!bos)
                Positioned.fill(
                  child: Row(
                    children: [
                      for (final (i, g) in widget.gunler.indexed)
                        Expanded(
                          child: Semantics(
                            button: true,
                            selected: _secili == i,
                            label: '${g.uzun}, ${g.dakika} dakika',
                            child: GestureDetector(key: ValueKey('gun_$i'), behavior: HitTestBehavior.opaque, onTap: () => _sec(i), child: const SizedBox.expand()),
                          ),
                        ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  static Color get solukYazi => Renk.murekkep.withValues(alpha: .78);
}

class _GrafikCizer extends CustomPainter {
  _GrafikCizer(this.gunler, this.buyume, this.dokunma, this.secili, this.bos, this.olcek) : super(repaint: Listenable.merge([buyume, dokunma]));
  final List<GunDakika> gunler;
  final Animation<double> buyume, dokunma;
  final int? secili;
  final bool bos;
  final TextScaler olcek;

  late final _adlar = [for (final g in gunler) _metin(g.kisa, g.bugun ? FontWeight.w800 : FontWeight.w600)];
  late final _sayilar = [for (final g in gunler) _metin('${g.dakika}', FontWeight.w800)];
  late final _enCok = max(10, gunler.map((g) => g.dakika).reduce(max));

  TextPainter _metin(String m, FontWeight k) => TextPainter(text: TextSpan(text: m, style: yazi(16, kalinlik: k)), textDirection: TextDirection.ltr, textScaler: olcek)..layout();

  @override
  void paint(Canvas c, Size s) {
    const altBosluk = 28.0, ustBosluk = 30.0;
    final taban = s.height - altBosluk, hucre = s.width / 7, en = min(hucre * .64, 48.0), tam = taban - ustBosluk;
    final b = Paint();
    for (var i = 0; i < 7; i++) {
      final g = gunler[i], x = hucre * (i + .5);
      final t = Curves.easeOutBack.transform(((buyume.value - i * .07) / .58).clamp(0, 1));
      // Dokununca: ezil, uza, sönerek yerine otur
      final d = i == secili && dokunma.isAnimating ? dokunma.value : 1.0;
      final esne = d >= 1 ? 0.0 : -sin(d * pi * 3.4) * .16 * (1 - d);
      final ad = _adlar[i];
      if (g.bugun && !bos) {
        c.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(x, s.height - 11), width: ad.width + 14, height: 23), const Radius.circular(12)), b..color = const Color(0xFFFFE08A));
      }
      ad.paint(c, Offset(x - ad.width / 2, s.height - 11 - ad.height / 2));
      if (g.dakika == 0) {
        // Oynanmayan gün: yerde küçük nokta
        final h = bos ? tam * const [.3, .5, .38, .66, .46, .58, .34][i] * t : 8.0;
        c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTRB(x - en / 2, taban - max(0, h), x + en / 2, taban), Radius.circular(min(9, h / 2))), b..color = const Color(0xFFE6EEF5));
        if (!bos) _sayilar[i].paint(c, Offset(x - _sayilar[i].width / 2, taban - 12 - _sayilar[i].height));
        continue;
      }
      final h = max(6.0, tam * g.dakika / _enCok * t * (1 + esne)), yarim = en / 2 * (1 - esne * .8);
      final r = RRect.fromRectAndRadius(Rect.fromLTRB(x - yarim, taban - h, x + yarim, taban), Radius.circular(min(9, h / 2)));
      c
        ..save()
        ..clipRRect(r)
        ..drawRect(r.outerRect, b..color = Renk.deniz)
        ..drawRect(Rect.fromLTRB(x + yarim * .42, taban - h, x + yarim, taban), b..color = const Color(0xFF1293AB))
        ..restore();
      if (t > .25) {
        final n = _sayilar[i], k = (i == secili ? 1.25 : 1.0) * (.6 + .4 * t.clamp(0, 1));
        c
          ..save()
          ..translate(x, taban - h - 4 - n.height * k / 2)
          ..scale(k);
        n.paint(c, Offset(-n.width / 2, -n.height / 2));
        c.restore();
      }
    }
  }

  @override
  bool shouldRepaint(_GrafikCizer o) => o.gunler != gunler || o.secili != secili || o.bos != bos || o.olcek != olcek;
}
