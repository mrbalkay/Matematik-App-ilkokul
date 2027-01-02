// Mağaza sürümü: App Store ve Google Play'in reddettiği deneme parçaları yoktur
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:matematik/cekirdek/derleme.dart';
import 'package:matematik/cekirdek/durum.dart';
import 'package:matematik/cekirdek/mufredat.dart';
import 'package:matematik/ekranlar/ebeveyn.dart';
import 'package:matematik/ekranlar/ebeveyn_kapi.dart';
import 'package:matematik/ekranlar/harita.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'araclar/goruntu.dart';
import 'ebeveyn_test.dart' show durum, k, kapidanGec, veri;

void main() {
  setUp(() {
    EbeveynKapisi.sifirla();
    Derleme.magaza = true;
  });
  tearDown(() => Derleme.magaza = false);

  testWidgets('ebeveyn bölümünde demo anahtarı yok, üyelik var', (t) async {
    await kur(t, const EbeveynEkrani(), durum: veri(await durum(t)));
    await kapidanGec(t);
    expect(k('sure_arti'), findsOneWidget);
    expect(k('demo'), findsNothing);
    expect(k('uyelik_ac'), findsOneWidget);
    expect(find.textContaining(RegExp('demo|deneme|yakında', caseSensitive: false)), findsNothing);
    await kapat(t);
  });

  testWidgets('haritada "yakında" yazmaz, kilitli durak açıklanır', (t) async {
    final d = veri(await durum(t));
    await kur(t, const HaritaEkrani(), durum: d);
    // İlk açılışta karakter adaya iner; inişi bitmeden etiketlerin üstünden geçer
    for (var i = 0; i < 20; i++) {
      await t.pump(const Duration(milliseconds: 200));
    }
    final yakinda = RegExp('yakında', caseSensitive: false);
    expect(find.textContaining(yakinda), findsNothing);
    expect(find.bySemanticsLabel(yakinda), findsNothing);
    await t.tap(k('ada_1-cikarma'));
    await t.pump(const Duration(milliseconds: 500));
    expect(find.textContaining('şimdilik kilitli'), findsOneWidget);
    expect(find.textContaining(yakinda), findsNothing);
    await kapat(t);
  });

  test('deneme sürümünde açılmış demo mağaza sürümünde geçmez', () async {
    Derleme.magaza = false;
    SharedPreferences.setMockInitialValues({});
    final kayit = await SharedPreferences.getInstance(), d = Durum(kayit)..demoAyarla(true);
    await Future<void>.delayed(Duration.zero);
    expect(Durum(kayit).demoAcik, isTrue, reason: jsonEncode([for (final a in kayit.getKeys()) a]));
    Derleme.magaza = true;
    final m = Durum(kayit);
    expect(m.demoAcik, isFalse);
    expect(m.proGerekli(adaBul('1-cikarma')), isTrue);
    d.dispose();
  });
}
