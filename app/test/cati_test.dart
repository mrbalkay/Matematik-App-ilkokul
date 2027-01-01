import 'package:flutter_test/flutter_test.dart';
import 'package:matematik/cekirdek/mufredat.dart';
import 'package:matematik/karakterler/karakter.dart';
import 'package:matematik/oyunlar/oyun_ekrani.dart';

import 'araclar/goruntu.dart';

void main() {
  for (final (ad, boyut) in [('se', iphoneSe), ('telefon', telefon), ('tablet', tablet)]) {
    for (final a in ['1-sayma', '1-toplama', '2-oruntu', '3-carpma', '3-kesir', '1-para']) {
      testWidgets('çatı taşmadan kurulur: $a $ad', (t) async {
        final d = (await t.runAsync(testDurumu))!;
        d.profilEkle('Ela', adaBul(a).sinif, KarakterTuru.kedi);
        await kur(t, OyunEkrani(ada: adaBul(a)), durum: d, boyut: boyut);
        await goruntuAl(t, 'cati_${a}_$ad');
        expect(t.takeException(), isNull);
        await kapat(t);
      });
    }
  }
}
