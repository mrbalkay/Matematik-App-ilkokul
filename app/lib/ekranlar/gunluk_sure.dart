// Günlük süre sınırının tek kapısı: oyun açan her yer buradan geçer.

import 'package:material_ui/material_ui.dart';

import '../cekirdek/durum.dart';
import '../cekirdek/mufredat.dart';
import '../oyunlar/oyun_ekrani.dart';
import 'sure_doldu.dart';

extension GunlukSure on Durum {
  /// Süre varsa oyun, yoksa uyku ekranı
  Widget oyunEkrani(Ada ada) => sureDoldu ? const SureDolduEkrani() : OyunEkrani(ada: ada);
}
