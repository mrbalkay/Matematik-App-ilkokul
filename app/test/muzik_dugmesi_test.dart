import 'package:flutter_test/flutter_test.dart';
import 'package:matematik/cekirdek/durum.dart';
import 'package:matematik/cekirdek/mufredat.dart';
import 'package:matematik/cekirdek/ses.dart';
import 'package:matematik/ekranlar/cikartmalar.dart';
import 'package:matematik/ekranlar/dolap.dart';
import 'package:matematik/ekranlar/ebeveyn.dart';
import 'package:matematik/ekranlar/harita.dart';
import 'package:matematik/ekranlar/odul.dart';
import 'package:matematik/ekranlar/profiller.dart';
import 'package:matematik/ekranlar/profiller_ekle.dart';
import 'package:matematik/ekranlar/sure_doldu.dart';
import 'package:matematik/karakterler/karakter.dart';
import 'package:matematik/oyunlar/oyun_ekrani.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'araclar/goruntu.dart';

void main() {
  final ekranlar = <String, Widget Function()>{
    'profiller': () => const ProfillerEkrani(),
    'ekle': () => const CocukEkleEkrani(),
    'harita': () => const HaritaEkrani(),
    'oyun': () => OyunEkrani(ada: adaBul('1-toplama')),
    'odul': () => OdulEkrani(sonuc: TurSonucu(ada: adaBul('1-toplama'), yildiz: 3, cikartma: null, acilanAda: null)),
    'cikartmalar': () => const CikartmalarEkrani(),
    'dolap': () => const DolapEkrani(),
    'sure_doldu': () => const SureDolduEkrani(),
    'ebeveyn': () => const EbeveynEkrani(),
  };
  for (final (ad, boyut) in [('se', iphoneSe), ('tablet', tablet)]) {
    for (final MapEntry(key: ekran, value: yap) in ekranlar.entries) {
      testWidgets('müzik düğmesi yerinde ve çalışır: $ekran $ad', (t) async {
        final d = (await t.runAsync(testDurumu))!;
        d.profilEkle('Ela', 1, KarakterTuru.kedi);
        await kur(t, yap(), durum: d, boyut: boyut);
        await t.pump(const Duration(seconds: 2));
        await goruntuAl(t, 'muzik_${ekran}_$ad');
        final dugme = find.byKey(const ValueKey('muzik'));
        expect(dugme.hitTestable(), findsOneWidget);
        expect((Offset.zero & boyut).contains(t.getRect(dugme).bottomRight), isTrue);
        await t.tap(dugme);
        await t.pump(const Duration(milliseconds: 300));
        expect(d.muzikAcik, isFalse);
        expect(t.takeException(), isNull);
        await kapat(t);
      });
    }
  }

  testWidgets('müzik seçimi hatırlanır; ebeveyn sesi kapattıysa düğme görünmez', (t) async {
    final d = (await t.runAsync(testDurumu))!..muzikAyarla(false);
    final yeni = Durum((await t.runAsync(SharedPreferences.getInstance))!);
    expect(yeni.muzikAcik, isFalse);
    d.sesAyarla(false);
    await kur(t, const ProfillerEkrani(), durum: d);
    expect(find.byKey(const ValueKey('muzik')), findsNothing);
    await kapat(t);
  });

  testWidgets('her ekran grubunun kendi müziği vardır', (t) async {
    final d = (await t.runAsync(testDurumu))!;
    d.profilEkle('Ela', 1, KarakterTuru.kedi);
    await kur(t, const ProfillerEkrani(), durum: d);
    expect(Ses.istenenParca, Parca.acilis);
    await t.tap(find.text('Ela'));
    await t.pump(const Duration(seconds: 1));
    await t.pump(const Duration(seconds: 1));
    expect(find.byType(HaritaEkrani), findsOneWidget);
    expect(Ses.istenenParca, Parca.oyun);
    t.state<NavigatorState>(find.byType(Navigator)).pop();
    await t.pump(const Duration(seconds: 1));
    expect(Ses.istenenParca, Parca.acilis);
    await kapat(t);
    expect(Ses.istenenParca, isNull);
  });
}
