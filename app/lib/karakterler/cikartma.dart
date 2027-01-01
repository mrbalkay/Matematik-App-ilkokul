import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../cekirdek/durum.dart';
import '../cekirdek/ses.dart';
import '../cekirdek/tema.dart';
import 'cikartma_cizim.dart';

/// Boştaki döngünün süresi: cikartma_cizim.dart içindeki u değeri bu sürede 0'dan 1'e gider.
const cikartmaDongusu = Duration(seconds: 12);

/// Çıkartma çizimi. Kimlikler: durum.dart tumCikartmalar. [kazanildi] false: gri silüet.
/// Kendi kendine hafifçe kıpırdar; dokununca oynayan hâli [CikartmaOyuncak].
class Cikartma extends StatefulWidget {
  const Cikartma(this.id, {super.key, this.boyut = 72, this.kazanildi = true});
  final String id;
  final double boyut;
  final bool kazanildi;

  static String ad(String id) => cikartmaBilgileri[id]?.ad ?? id;

  @override
  State<Cikartma> createState() => _CikartmaState();
}

class _CikartmaState extends State<Cikartma> with SingleTickerProviderStateMixin {
  late final _bos = AnimationController(vsync: this, duration: cikartmaDongusu);

  void _ayarla() {
    if (hareketAz(context) || !widget.kazanildi) {
      _bos.value = 0;
    } else if (!_bos.isAnimating) {
      _bos.repeat();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _ayarla();
  }

  @override
  void didUpdateWidget(Cikartma eski) {
    super.didUpdateWidget(eski);
    _ayarla();
  }

  @override
  void dispose() {
    _bos.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
        image: true,
        label: widget.kazanildi ? Cikartma.ad(widget.id) : 'Henüz kazanılmamış çıkartma',
        child: RepaintBoundary(child: CustomPaint(size: Size.square(widget.boyut), painter: CikartmaCizer(widget.id, kazanildi: widget.kazanildi, bos: _bos))),
      );
}

class CikartmaCizer extends CustomPainter {
  CikartmaCizer(this.id, {this.kazanildi = true, this.bos, this.hareket, this.soyma, this.parlama}) : super(repaint: Listenable.merge([bos, hareket, soyma, parlama]));
  final String id;
  final bool kazanildi;
  final Animation<double>? bos, hareket, soyma, parlama;

  @override
  void paint(Canvas canvas, Size size) {
    final b = bos?.value ?? 0, t = hareket?.value ?? 0;
    // Yan yana duran çıkartmalar aynı anda sallanmasın
    final faz = b == 0 ? 0 : tumCikartmalar.indexOf(id) * .137;
    cikartmaCiz(canvas, size.shortestSide, id, t: t >= 1 ? 0 : t, u: (b + faz) % 1, kazanildi: kazanildi, soyma: soyma?.value ?? 1, parlama: parlama?.value ?? 0);
  }

  @override
  bool shouldRepaint(CikartmaCizer o) => o.id != id || o.kazanildi != kazanildi || o.bos != bos || o.hareket != hareket;
}

/// Dokununca kendine özgü oyununu oynayan çıkartma.
class CikartmaOyuncak extends StatefulWidget {
  const CikartmaOyuncak(this.id, {super.key, required this.boyut, this.bos, this.onOyna});
  final String id;
  final double boyut;

  /// Albümdeki çıkartmalar tek bir döngüyü paylaşır
  final Animation<double>? bos;
  final VoidCallback? onOyna;

  @override
  State<CikartmaOyuncak> createState() => CikartmaOyuncakState();
}

class CikartmaOyuncakState extends State<CikartmaOyuncak> with TickerProviderStateMixin {
  late final _hareket = AnimationController(vsync: this, duration: Duration(milliseconds: cikartmaBilgileri[widget.id]?.ms ?? 2000));
  late final _ezil = AnimationController(vsync: this, duration: const Duration(milliseconds: 420), value: 1);

  static const _ses = {
    'elma': Efekt.yut, 'balon': Efekt.hop, 'lokomotif': Efekt.tren, 'roket': Efekt.roket, 'kelebek': Efekt.cikcik, 'gunes': Efekt.yildiz, //
    'dondurma': Efekt.yut, 'kupa': Efekt.kutlama, 'gezegen': Efekt.yildiz, 'gokkusagi': Efekt.yildiz,
  };

  bool get oynuyor => _hareket.isAnimating;

  void oyna() {
    HapticFeedback.lightImpact();
    _ezil.forward(from: 0);
    // Oyun sürerken gelen dokunuş baştan başlatmaz, yalnızca esnetir
    if (_hareket.isAnimating) return;
    Ses.cal(_ses[widget.id] ?? Efekt.hop);
    if (!hareketAz(context)) _hareket.forward(from: 0);
    widget.onOyna?.call();
  }

  @override
  void dispose() {
    _hareket.dispose();
    _ezil.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        label: Cikartma.ad(widget.id),
        hint: 'Oynatmak için dokun',
        onTap: oyna,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: oyna,
          excludeFromSemantics: true,
          child: AnimatedBuilder(
            animation: _ezil,
            builder: (_, c) {
              final e = yay(_ezil.value, 0, 1, 2) * .12;
              return Transform.scale(scaleX: 1 + e, scaleY: 1 - e, child: c);
            },
            child: CustomPaint(size: Size.square(widget.boyut), painter: CikartmaCizer(widget.id, bos: widget.bos, hareket: _hareket)),
          ),
        ),
      );
}
