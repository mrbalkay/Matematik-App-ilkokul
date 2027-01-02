// Konuşma balonu: haritada kilitli durak açıklaması, profil ekranında karşılama.

import 'package:material_ui/material_ui.dart';

import '../cekirdek/tema.dart';

/// Kuyruğu alt kenarda, [kuyruk] (0..1) konumunda olan beyaz balon; kurulunca zıplayarak belirir
class KonusmaBalonu extends StatelessWidget {
  const KonusmaBalonu(this.metin, {super.key, this.boy = 17, this.kuyruk = .5, this.alt});
  final String metin;
  final double boy, kuyruk;

  /// Metnin altındaki düğme
  final Widget? alt;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: hareketAz(context) ? 120 : 420),
      curve: hareketAz(context) ? Curves.easeOut : Curves.easeOutBack,
      builder: (_, v, child) => Transform.scale(scale: .4 + .6 * v, alignment: Alignment(kuyruk * 2 - 1, 1), child: child),
      child: CustomPaint(
        painter: _BalonCizer(kuyruk),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 11, 18, 23),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                metin,
                textAlign: TextAlign.center,
                style: yazi(boy, kalinlik: FontWeight.w700, satir: 1.18),
              ),
              if (alt != null) Padding(padding: const EdgeInsets.only(top: 8), child: alt),
            ],
          ),
        ),
      ),
    ),
  );
}

class _BalonCizer extends CustomPainter {
  _BalonCizer(this.kuyruk);
  final double kuyruk;

  @override
  void paint(Canvas canvas, Size size) {
    final x = (size.width * kuyruk).clamp(32.0, size.width - 32), h = size.height - 12;
    final kuyrukYolu = Path()
      ..moveTo(x - 15, h - 8)
      ..quadraticBezierTo(x - 5, h + 4, x - 2, h + 11)
      ..quadraticBezierTo(x, h + 14, x + 2, h + 11)
      ..quadraticBezierTo(x + 5, h + 4, x + 15, h - 8)
      ..close();
    final p = Path.combine(PathOperation.union, Path()..addRRect(RRect.fromRectAndRadius(Rect.fromLTWH(0, 0, size.width, h), const Radius.circular(22))), kuyrukYolu);
    canvas
      ..drawPath(p.shift(const Offset(0, 4)), Paint()..color = const Color(0x381C2B5A))
      ..drawPath(p, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(_BalonCizer o) => o.kuyruk != kuyruk;
}
