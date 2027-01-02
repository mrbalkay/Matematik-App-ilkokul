// Oyun sahnelerinin ortak sözleşmesi.

import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../cekirdek/mufredat.dart';
import '../cekirdek/sorular.dart';
import '../cekirdek/tema.dart';
import '../karakterler/karakter.dart';

/// Sahne bir soruyu oynatır. Her yeni soruda yeni Key ile baştan kurulur.
///
/// Kurallar:
/// - Yanıt verilince [onYanit] hemen çağrılır. Yanlıştan sonra çocuk yeniden dener;
///   doğrudan sonra sahne kendi kutlamasını oynatır ve yeni girdi almaz.
///   Çatı, doğru yanıttan [kutlamaSuresi] sonra sıradaki soruya geçer.
/// - Sahne soruyu yazmaz, ipucu balonu çizmez: bunlar çatıdadır. Zemini tam kaplar ([zemin]).
/// - [ipucu] ilk yanlıştan sonra true olur: sahne görsel yardım gösterir.
abstract class Sahne extends StatefulWidget {
  const Sahne({super.key, required this.soru, required this.onYanit, required this.ipucu, required this.tur, required this.kiyafet});

  final Soru soru;
  final ValueChanged<bool> onYanit;
  final bool ipucu;

  /// Çocuğun seçtiği karakter; sahnede oyuncu olarak kullanılabilir
  final KarakterTuru tur;
  final Kiyafet kiyafet;
}

/// Sahneden çatıya: konan miktar değişti, ipucu yenilensin
class KonanDegisti extends Notification {
  const KonanDegisti();
}

/// Yanıtı "Tamam" düğmesiyle verilen sahneler. Çatı, koyup bekleyen çocuğa düğmeyi bununla hatırlatır.
mixin TamamliSahne<T extends Sahne> on State<T> {
  /// Sepete, tabağa ya da tezgâha konan miktar; yanıt seçenekle veriliyorsa 0
  int get konan;

  /// Yanlıştan sonra karakterin söylediği; konana göre değişiyorsa sahne [KonanDegisti] de bildirir
  String get ipucuYazi => widget.soru.ipucu;

  int tamamCagri = 0;
  void tamamiGoster() => setState(() => tamamCagri++);
}

/// [tetik] artınca düğmeyi iki kez hoplatır
class TamamCagrisi extends StatefulWidget {
  const TamamCagrisi({super.key, required this.tetik, required this.child});
  final int tetik;
  final Widget child;

  @override
  State<TamamCagrisi> createState() => _TamamCagrisiState();
}

class _TamamCagrisiState extends State<TamamCagrisi> with SingleTickerProviderStateMixin {
  late final _a = AnimationController(vsync: this, duration: const Duration(milliseconds: 1100));

  @override
  void didUpdateWidget(TamamCagrisi o) {
    super.didUpdateWidget(o);
    if (o.tetik != widget.tetik && !hareketAz(context)) _a.forward(from: 0);
  }

  @override
  void dispose() {
    _a.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _a,
        child: widget.child,
        builder: (_, c) {
          final h = sin(_a.value * 2 * pi).abs() * (1 - _a.value * .4);
          return Transform.translate(offset: Offset(0, -9 * h), child: Transform.scale(scale: 1 + .09 * h, child: c));
        },
      );
}

Duration kutlamaSuresi(OyunTuru o) => switch (o) {
      OyunTuru.balon => const Duration(milliseconds: 1500),
      OyunTuru.roket => const Duration(milliseconds: 2600),
      OyunTuru.tren => const Duration(milliseconds: 2300),
      // Okunan saat sonuna kadar söylensin
      OyunTuru.saat => const Duration(milliseconds: 2600),
      _ => const Duration(milliseconds: 1900),
    };

/// Üst çubuk ve soru koyu zeminde beyaz yazılır
bool koyuZemin(OyunTuru o) => o == OyunTuru.roket;

/// Çatının soru alanının arkasındaki renk (sahnenin üst kenarıyla aynı)
Color zemin(OyunTuru o) => switch (o) {
      OyunTuru.balon => const Color(0xFF8FDDF5),
      OyunTuru.meyve => const Color(0xFFFFE9A8),
      OyunTuru.tren => const Color(0xFFFFB59F),
      OyunTuru.roket => const Color(0xFF2D2380),
      OyunTuru.pizza => const Color(0xFFFF7D66),
      OyunTuru.dukkan => const Color(0xFFBFEBDD),
      OyunTuru.tahterevalli => const Color(0xFFA9E4F7),
      OyunTuru.sekil => const Color(0xFFDCD3FF),
      OyunTuru.saat => const Color(0xFFFFD0A6),
    };
