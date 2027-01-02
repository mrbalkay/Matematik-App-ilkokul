// Çıkartma albümü: sayfaları çevrilir, her çıkartma dokununca kendi oyununu oynar.

import 'dart:async';
import 'dart:math';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../cekirdek/durum.dart';
import '../cekirdek/ses.dart';
import '../cekirdek/tema.dart';
import '../karakterler/cikartma.dart';
import '../karakterler/cikartma_cizim.dart';
import '../karakterler/karakter.dart';
import 'muzik_dugmesi.dart';

class CikartmalarEkrani extends StatefulWidget {
  const CikartmalarEkrani({super.key});

  @override
  State<CikartmalarEkrani> createState() => _CikartmalarEkraniState();
}

class _CikartmalarEkraniState extends State<CikartmalarEkrani> with TickerProviderStateMixin {
  late final _bos = AnimationController(vsync: this, duration: cikartmaDongusu);
  late final _giris = AnimationController(vsync: this, duration: const Duration(milliseconds: 1100));

  /// Bulunulan sayfa; çevirirken ara değerler alır
  late final _sayfa = AnimationController(vsync: this, upperBound: tumCikartmalar.length.toDouble());
  int _sayfaSayisi = 3, _tease = 0;
  String? _mesaj;
  Ruh _ruh = Ruh.bosta;
  Timer? _ruhSure;
  bool _basladi = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final az = hareketAz(context);
    az ? _bos.value = 0 : (_bos.isAnimating ? null : _bos.repeat());
    if (_basladi) return;
    _basladi = true;
    az ? _giris.value = 1 : _giris.forward();
  }

  @override
  void dispose() {
    _ruhSure?.cancel();
    _bos.dispose();
    _giris.dispose();
    _sayfa.dispose();
    Ses.sus();
    super.dispose();
  }

  void _soyle(String m, Ruh r) {
    Ses.konus(m);
    _ruhSure?.cancel();
    setState(() {
      _mesaj = m;
      _ruh = r;
    });
    _ruhSure = Timer(const Duration(milliseconds: 2600), () {
      if (mounted) setState(() => _ruh = Ruh.bosta);
    });
  }

  void _gizliyeDokun(bool siradaki) {
    Ses.cal(Efekt.hop, ses: .5);
    const s = ['Burada kim saklanıyor acaba?', 'Gölgesine bak, ne olduğunu bulabilir misin?', 'Biraz daha oyna, o da gelecek!'];
    _soyle(siradaki ? 'Sıradaki bu! Yeni bir ada bitir ya da üç yıldız al, senin olsun.' : s[_tease++ % s.length], Ruh.dusunuyor);
  }

  void _git(int i) {
    final h = i.clamp(0, _sayfaSayisi - 1).toDouble();
    if (h == _sayfa.value) return;
    if (hareketAz(context)) {
      _sayfa.value = h;
    } else {
      _sayfa.animateTo(h, duration: const Duration(milliseconds: 620), curve: Curves.easeInOutCubic);
    }
  }

  void _cevir(int yon) {
    final hedef = (_sayfa.isAnimating ? (yon > 0 ? _sayfa.value.ceil() : _sayfa.value.floor()) : _sayfa.value.round()) + yon;
    if (hedef < 0 || hedef >= _sayfaSayisi) return;
    Ses.cal(Efekt.dokun);
    HapticFeedback.selectionClick();
    _git(hedef);
  }

  @override
  Widget build(BuildContext context) {
    final profil = context.select<Durum, Profil?>((d) => d.profil);
    final kazanilan = profil?.cikartmalar ?? const <String>{};
    return Scaffold(
      backgroundColor: const Color(0xFF7FDCEB),
      body: LayoutBuilder(builder: (context, k) {
        final w = k.maxWidth, kisa = k.maxHeight < 720, genis = w > 600;
        final sutun = genis ? 3 : 2, sayfalik = sutun * 3;
        _sayfaSayisi = (tumCikartmalar.length / sayfalik).ceil();
        return Stack(
          children: [
            Positioned.fill(child: RepaintBoundary(child: CustomPaint(painter: _ZeminCizer(_bos)))),
            Column(
              children: [
                SafeArea(
                  bottom: false,
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(16, 8, 16, kisa ? 6 : 14),
                    child: Row(
                      children: [
                        ZiplayanDugme(etiket: 'Haritaya dön', kalinlik: 4, dolgu: EdgeInsets.zero, onTap: () => Navigator.of(context).maybePop(), child: const Icon(Icons.arrow_back_ios_new_rounded, color: Renk.murekkep)),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Semantics(
                            header: true,
                            child: FittedBox(fit: BoxFit.scaleDown, child: Text('Çıkartmalarım', style: yazi(genis ? 42 : 29))),
                          ),
                        ),
                        const SizedBox(width: 12),
                        _Sayac(tumCikartmalar.where(kazanilan.contains).length),
                      ],
                    ),
                  ),
                ),
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: genis ? 36 : 12),
                    child: _album(kazanilan, sutun, sayfalik, kisa, genis),
                  ),
                ),
                Stack(
                  alignment: Alignment.center,
                  children: [
                    _gezinti(kisa),
                    Positioned(right: 16, top: kisa ? 12 : 18, child: const MuzikDugmesi()),
                  ],
                ),
                _altBolum(profil, kisa, genis),
              ],
            ),
          ],
        );
      }),
    );
  }

  Widget _album(Set<String> kazanilan, int sutun, int sayfalik, bool kisa, bool genis) => LayoutBuilder(builder: (context, k) {
        final en = k.maxWidth;
        Widget yaprak(int s) => _Yaprak(
              key: ValueKey('yaprak_$s'),
              kimlikler: tumCikartmalar.skip(s * sayfalik).take(sayfalik).toList(),
              kazanilan: kazanilan,
              sutun: sutun,
              bos: _bos,
              giris: _giris,
              onOyna: (id) => _soyle(cikartmaBilgileri[id]!.soz, Ruh.mutlu),
              onGizli: _gizliyeDokun,
            );
        return GestureDetector(
          onHorizontalDragUpdate: (d) {
            if (!hareketAz(context)) _sayfa.value = (_sayfa.value - d.delta.dx / en).clamp(0, _sayfaSayisi - 1);
          },
          onHorizontalDragEnd: (d) {
            final v = d.primaryVelocity ?? 0;
            if (hareketAz(context)) {
              if (v.abs() > 80) _cevir(v < 0 ? 1 : -1);
              return;
            }
            _git(v.abs() > 250 ? (v < 0 ? _sayfa.value.ceil() : _sayfa.value.floor()) : _sayfa.value.round());
          },
          child: DecoratedBox(
            // Kapak
            decoration: BoxDecoration(
              color: Renk.nar,
              borderRadius: BorderRadius.circular(30),
              boxShadow: const [BoxShadow(color: Renk.narKoyu, offset: Offset(0, 7))],
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(9, 9, 9, 9),
              child: AnimatedBuilder(
                animation: _sayfa,
                builder: (_, _) {
                  final v = _sayfa.value.clamp(0, _sayfaSayisi - 1), i = v.floor(), f = v - i;
                  return Stack(
                    fit: StackFit.expand,
                    clipBehavior: Clip.none,
                    children: [
                      if (i + 1 < _sayfaSayisi && f > 0) yaprak(i + 1),
                      // Dönen yaprak sırttaki halkalara bağlıdır
                      Transform(
                        key: ValueKey('donen_$i'),
                        alignment: Alignment.centerLeft,
                        transform: Matrix4.identity()
                          ..setEntry(3, 2, .0006)
                          ..rotateY(f * pi / 2 * .99),
                        child: yaprak(i),
                      ),
                      const Positioned(left: -14, top: 0, bottom: 0, width: 34, child: IgnorePointer(child: RepaintBoundary(child: CustomPaint(painter: _HalkaCizer())))),
                    ],
                  );
                },
              ),
            ),
          ),
        );
      });

  Widget _gezinti(bool kisa) => Padding(
        padding: EdgeInsets.only(top: kisa ? 12 : 18, bottom: kisa ? 5 : 12),
        child: AnimatedBuilder(
          animation: _sayfa,
          builder: (_, _) {
            final s = _sayfa.value.round();
            Widget ok(int yon, IconData i, String e) => AnimatedOpacity(
                  duration: const Duration(milliseconds: 200),
                  opacity: s + yon < 0 || s + yon >= _sayfaSayisi ? .35 : 1,
                  child: ZiplayanDugme(key: ValueKey('sayfa_$yon'), etiket: e, kalinlik: 4, sesli: false, dolgu: EdgeInsets.zero, onTap: s + yon < 0 || s + yon >= _sayfaSayisi ? null : () => _cevir(yon), child: Icon(i, size: 36, color: Renk.murekkep)),
                );
            return Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                ok(-1, Icons.chevron_left_rounded, 'Önceki sayfa'),
                const SizedBox(width: 20),
                Semantics(
                  label: 'Sayfa ${s + 1}, toplam $_sayfaSayisi',
                  child: Row(
                    children: [
                      for (var i = 0; i < _sayfaSayisi; i++)
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 260),
                          curve: Curves.easeOutBack,
                          margin: const EdgeInsets.symmetric(horizontal: 5),
                          width: i == s ? 30 : 14,
                          height: 14,
                          decoration: BoxDecoration(color: i == s ? Renk.gunes : Colors.white, borderRadius: BorderRadius.circular(7)),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 20),
                ok(1, Icons.chevron_right_rounded, 'Sonraki sayfa'),
              ],
            );
          },
        ),
      );

  Widget _altBolum(Profil? profil, bool kisa, bool genis) {
    final boy = genis ? 128.0 : (kisa ? 78.0 : 100.0);
    final m = _mesaj ?? (profil?.cikartmalar.isEmpty ?? true ? 'Oyunları bitirdikçe burası çıkartmayla dolacak!' : 'Çıkartmalarına dokun, bak neler yapıyorlar!');
    return Container(
      decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: boy,
          child: Row(
            children: [
              const SizedBox(width: 10),
              SizedBox(
                width: boy * .98,
                height: boy,
                child: OverflowBox(
                  alignment: Alignment.bottomCenter,
                  maxHeight: boy * 1.2,
                  child: ValueListenableBuilder(
                    valueListenable: Ses.konusuyor,
                    builder: (_, konusuyor, _) => Karakter(tur: profil?.tur ?? KarakterTuru.kedi, kiyafet: profil?.kiyafet ?? Kiyafet.yok, ruh: konusuyor && _ruh == Ruh.bosta ? Ruh.konusuyor : _ruh, boyut: boy * .98),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Semantics(
                  liveRegion: true,
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 280),
                    switchInCurve: Curves.easeOutBack,
                    transitionBuilder: (c, a) => ScaleTransition(scale: a, alignment: Alignment.centerLeft, child: c),
                    layoutBuilder: (c, o) => Stack(alignment: Alignment.centerLeft, children: [?c]),
                    child: Text(m, key: ValueKey(m), maxLines: 3, overflow: TextOverflow.ellipsis, style: yazi(genis ? 27 : 18, kalinlik: FontWeight.w700, satir: 1.18)),
                  ),
                ),
              ),
              const SizedBox(width: 16),
            ],
          ),
        ),
      ),
    );
  }
}

class _Sayac extends StatelessWidget {
  const _Sayac(this.sayi);
  final int sayi;

  @override
  Widget build(BuildContext context) => Semantics(
        label: '${tumCikartmalar.length} çıkartmadan $sayi tanesi senin',
        excludeSemantics: true,
        child: Container(
          height: 44,
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(22)),
          child: Text('$sayi / ${tumCikartmalar.length}', style: yazi(19)),
        ),
      );
}

/// Albümün tek sayfası
class _Yaprak extends StatelessWidget {
  const _Yaprak({super.key, required this.kimlikler, required this.kazanilan, required this.sutun, required this.bos, required this.giris, required this.onOyna, required this.onGizli});
  final List<String> kimlikler;
  final Set<String> kazanilan;
  final int sutun;
  final Animation<double> bos, giris;
  final ValueChanged<String> onOyna;
  final ValueChanged<bool> onGizli;

  static const _lekeler = [Color(0xFFFFD9CF), Color(0xFFCDEFF6), Color(0xFFFFEBAE), Color(0xFFD3F0D6), Color(0xFFE0DAFA)];

  @override
  Widget build(BuildContext context) {
    final siradaki = tumCikartmalar.where((c) => !kazanilan.contains(c)).firstOrNull;
    return DecoratedBox(
      decoration: BoxDecoration(color: const Color(0xFFFFF8E6), borderRadius: BorderRadius.circular(22), border: Border.all(color: const Color(0xFFF0E1BC), width: 2)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(22, 6, 8, 6),
        child: LayoutBuilder(builder: (context, k) {
          final w = k.maxWidth / sutun, h = k.maxHeight / 3, yaziBoy = sutun == 3 ? 22.0 : 16.0, b = min(w * .84, h - yaziBoy * 1.3 - 12);
          return Stack(
            clipBehavior: Clip.none,
            children: [
              for (final (i, id) in kimlikler.indexed)
                Positioned(
                  left: (i % sutun) * w,
                  top: (i ~/ sutun) * h,
                  width: w,
                  height: h,
                  child: AnimatedBuilder(
                    animation: giris,
                    builder: (_, c) => Transform.scale(scale: max(.01, Curves.easeOutBack.transform(((giris.value - i * .07) / .45).clamp(0, 1))), child: c),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        SizedBox.square(
                          dimension: b,
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              Positioned.fill(child: RepaintBoundary(child: CustomPaint(painter: _LekeCizer(_lekeler[tumCikartmalar.indexOf(id) % _lekeler.length], i)))),
                              if (kazanilan.contains(id))
                                RepaintBoundary(child: CikartmaOyuncak(id, key: ValueKey('oyuncak_$id'), boyut: b * .9, bos: bos, onOyna: () => onOyna(id)))
                              else
                                _Gizli(id, key: ValueKey('gizli_$id'), boyut: b * .82, bos: bos, siradaki: id == siradaki, onTap: () => onGizli(id == siradaki)),
                            ],
                          ),
                        ),
                        const SizedBox(height: 2),
                        _etiket(id, id == siradaki, yaziBoy),
                      ],
                    ),
                  ),
                ),
            ],
          );
        }),
      ),
    );
  }

  Widget _etiket(String id, bool siradaki, double p) {
    final var_ = kazanilan.contains(id);
    return ExcludeSemantics(
      child: Container(
        height: p * 1.45,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: siradaki ? BoxDecoration(color: Renk.gunes, borderRadius: BorderRadius.circular(p)) : null,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(var_ ? Cikartma.ad(id) : (siradaki ? 'Sıradaki' : 'Sürpriz'), style: yazi(p, kalinlik: var_ || siradaki ? FontWeight.w800 : FontWeight.w600, renk: var_ || siradaki ? Renk.murekkep : const Color(0xFF6B7494))),
        ),
      ),
    );
  }
}

/// Kazanılmamış çıkartmanın gölgesi: dokununca kıkırdar gibi sallanır. Sıradaki kendiliğinden de kıpırdar.
class _Gizli extends StatefulWidget {
  const _Gizli(this.id, {super.key, required this.boyut, required this.bos, required this.siradaki, required this.onTap});
  final String id;
  final double boyut;
  final Animation<double> bos;
  final bool siradaki;
  final VoidCallback onTap;

  @override
  State<_Gizli> createState() => _GizliState();
}

class _GizliState extends State<_Gizli> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 620), value: 1);

  void _dokun() {
    HapticFeedback.selectionClick();
    _c.forward(from: 0);
    widget.onTap();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        label: widget.siradaki ? 'Sıradaki sürpriz çıkartma' : 'Sürpriz çıkartma',
        onTap: _dokun,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          excludeFromSemantics: true,
          onTap: _dokun,
          child: AnimatedBuilder(
            animation: Listenable.merge([_c, if (widget.siradaki) widget.bos]),
            builder: (_, c) {
              final v = (widget.bos.value * 4) % 1, k = widget.siradaki && v > .6 && v < .9 ? (v - .6) / .3 : 0.0;
              final kendi = sin(k * pi) * sin(k * pi * 8) * .07, z = yay(_c.value, 0, 1, 3);
              return Transform(
                alignment: const Alignment(0, .8),
                transform: Matrix4.translationValues(0, -widget.boyut * .05 * sin(k * pi), 0)
                  ..rotateZ(kendi + .22 * z)
                  ..scaleByDouble(1 + .1 * z, 1 - .1 * z, 1, 1),
                child: c,
              );
            },
            child: Stack(
              alignment: Alignment.center,
              children: [
                RepaintBoundary(child: CustomPaint(size: Size.square(widget.boyut), painter: CikartmaCizer(widget.id, kazanildi: false))),
                ExcludeSemantics(child: Text('?', style: yazi(widget.boyut * .4, renk: const Color(0xFF6F80A6)))),
              ],
            ),
          ),
        ),
      );
}

/// Çıkartmanın altındaki yumuşak renk lekesi
class _LekeCizer extends CustomPainter {
  const _LekeCizer(this.renk, this.i);
  final Color renk;
  final int i;

  @override
  void paint(Canvas canvas, Size size) {
    final b = size.width, p = Path();
    for (var k = 0; k <= 48; k++) {
      final a = k * 2 * pi / 48, r = b * (.455 + .022 * sin(a * 3 + i) + .014 * sin(a * 5 + i * 2));
      final o = Offset(b / 2 + r * cos(a), b / 2 + r * sin(a));
      k == 0 ? p.moveTo(o.dx, o.dy) : p.lineTo(o.dx, o.dy);
    }
    canvas.drawPath(p..close(), Paint()..color = renk);
  }

  @override
  bool shouldRepaint(_LekeCizer o) => o.renk != renk || o.i != i;
}

/// Albümün sırtındaki teller
class _HalkaCizer extends CustomPainter {
  const _HalkaCizer();

  @override
  void paint(Canvas canvas, Size size) {
    final n = max(5, size.height ~/ 62), boya = Paint(), d = size.height / n;
    for (var i = 0; i < n; i++) {
      final y = d * (i + .5);
      canvas
        ..drawCircle(Offset(26, y), 5.5, boya..color = const Color(0xFFE3CF9C))
        ..drawRRect(RRect.fromLTRBR(1, y - 5, 28, y + 5, const Radius.circular(5)), boya..color = const Color(0xFF9FB2CC))
        ..drawRRect(RRect.fromLTRBR(1, y - 5, 28, y + 1, const Radius.circular(3)), boya..color = const Color(0xFFE8F0F8));
    }
  }

  @override
  bool shouldRepaint(_HalkaCizer o) => false;
}

/// Gökyüzü: ağır ağır süzülen bulutlar
class _ZeminCizer extends CustomPainter {
  _ZeminCizer(this.bos) : super(repaint: bos);
  final Animation<double> bos;

  static Path _bulut(double s) => yol('M10 40q-16-2-10-18 6-12 20-8 6-18 26-14 16 2 18 16 18-4 22 10 2 14-14 14z', 0, 0, s);
  static final _bulutlar = [(_bulut(1.3), 88.0), (_bulut(.9), 40.0), (_bulut(1.1), 700.0), (_bulut(1.5), 420.0)];

  @override
  void paint(Canvas canvas, Size size) {
    final boya = Paint()..color = const Color(0xFF4CC6DA), h = size.height, w = size.width, u = bos.value * 2 * pi;
    final d = Path()..moveTo(0, h * .62);
    d
      ..cubicTo(w * .3, h * .57 + 6 * sin(u * 2), w * .6, h * .67 - 6 * sin(u * 2), w, h * .6)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(d, boya);
    boya.color = const Color(0xCCFFFFFF);
    for (final (i, (p, y)) in _bulutlar.indexed) {
      canvas
        ..save()
        ..translate((i.isEven ? -20 : w - 90) + 12 * sin(u + i * 1.7), y)
        ..drawPath(p, boya)
        ..restore();
    }
  }

  @override
  bool shouldRepaint(_ZeminCizer o) => false;
}
