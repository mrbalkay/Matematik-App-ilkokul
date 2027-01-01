// Günlük süre sınırının tek kapısı: oyun açan her yer buradan geçer. Ek süre yalnızca o güne ve o çocuğa yazılır.

import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../cekirdek/durum.dart';
import '../cekirdek/mufredat.dart';
import '../oyunlar/oyun_ekrani.dart';
import 'sure_doldu.dart';

const ekSureSaniye = 15 * 60;

/// Yeni ek süre toplamı. Sınır oynanan sürenin altına çekilmiş olsa da çocuk tam 15 dakika kazanır.
int yeniEkSaniye(int sinirDakika, int bugunSaniye, int ekSaniye) => max(ekSaniye, bugunSaniye - sinirDakika * 60) + ekSureSaniye;

extension GunlukSure on Durum {
  static const _on = 'ek-';

  /// Ebeveynin seçili çocuğa bugün verdiği ek süre. "ek-2027-01-31" anahtarıyla o günün süresinin yanında saklanır.
  int get bugunEkSaniye => profil?.saniyeler['$_on${gunAnahtari()}'] ?? 0;

  bool get oyunSuresiDoldu => sureDoldu && bugunSaniye >= sureSiniri * 60 + bugunEkSaniye;

  void bugunEkSureVer() {
    final p = profil;
    if (p == null) return;
    final ek = yeniEkSaniye(sureSiniri, bugunSaniye, bugunEkSaniye);
    p.saniyeler
      ..removeWhere((k, _) => k.startsWith(_on))
      ..['$_on${gunAnahtari()}'] = ek;
    // Ayar aynı kalır; bu çağrı kaydeder ve ekranlara haber verir
    sureSiniriAyarla(sureSiniri);
  }

  /// Süre varsa oyun, yoksa uyku ekranı
  Widget oyunEkrani(Ada ada) => oyunSuresiDoldu ? const SureDolduEkrani() : OyunEkrani(ada: ada);
}
