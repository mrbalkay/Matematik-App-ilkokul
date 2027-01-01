// Oyun sahnelerinin ortak sözleşmesi.

import 'package:material_ui/material_ui.dart';

import '../cekirdek/mufredat.dart';
import '../cekirdek/sorular.dart';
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

Duration kutlamaSuresi(OyunTuru o) => switch (o) {
      OyunTuru.balon => const Duration(milliseconds: 1500),
      OyunTuru.roket => const Duration(milliseconds: 2600),
      OyunTuru.tren => const Duration(milliseconds: 2300),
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
    };
