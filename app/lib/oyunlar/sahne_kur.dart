import 'package:material_ui/material_ui.dart';

import '../cekirdek/mufredat.dart';
import '../cekirdek/sorular.dart';
import '../karakterler/karakter.dart';
import 'balon.dart';
import 'dukkan.dart';
import 'meyve.dart';
import 'pizza.dart';
import 'roket.dart';
import 'saat.dart';
import 'sahne.dart';
import 'sekil.dart';
import 'tahterevalli.dart';
import 'tren.dart';

Sahne sahneKur({required Key key, required Soru soru, required ValueChanged<bool> onYanit, required bool ipucu, required KarakterTuru tur, required Kiyafet kiyafet}) => switch (soru.oyun) {
      OyunTuru.balon => BalonSahnesi(key: key, soru: soru, onYanit: onYanit, ipucu: ipucu, tur: tur, kiyafet: kiyafet),
      OyunTuru.meyve => MeyveSahnesi(key: key, soru: soru, onYanit: onYanit, ipucu: ipucu, tur: tur, kiyafet: kiyafet),
      OyunTuru.tren => TrenSahnesi(key: key, soru: soru, onYanit: onYanit, ipucu: ipucu, tur: tur, kiyafet: kiyafet),
      OyunTuru.roket => RoketSahnesi(key: key, soru: soru, onYanit: onYanit, ipucu: ipucu, tur: tur, kiyafet: kiyafet),
      OyunTuru.pizza => PizzaSahnesi(key: key, soru: soru, onYanit: onYanit, ipucu: ipucu, tur: tur, kiyafet: kiyafet),
      OyunTuru.dukkan => DukkanSahnesi(key: key, soru: soru, onYanit: onYanit, ipucu: ipucu, tur: tur, kiyafet: kiyafet),
      OyunTuru.tahterevalli => TahterevalliSahnesi(key: key, soru: soru, onYanit: onYanit, ipucu: ipucu, tur: tur, kiyafet: kiyafet),
      OyunTuru.sekil => SekilSahnesi(key: key, soru: soru, onYanit: onYanit, ipucu: ipucu, tur: tur, kiyafet: kiyafet),
      OyunTuru.saat => SaatSahnesi(key: key, soru: soru, onYanit: onYanit, ipucu: ipucu, tur: tur, kiyafet: kiyafet),
    };
