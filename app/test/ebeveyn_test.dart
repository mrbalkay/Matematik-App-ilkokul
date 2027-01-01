import 'package:flutter_test/flutter_test.dart';
import 'package:matematik/cekirdek/durum.dart';
import 'package:matematik/cekirdek/mufredat.dart';
import 'package:matematik/cekirdek/ses.dart';
import 'package:matematik/ekranlar/ebeveyn.dart';
import 'package:matematik/ekranlar/ebeveyn_grafik.dart';
import 'package:matematik/ekranlar/ebeveyn_kapi.dart';
import 'package:matematik/ekranlar/ebeveyn_konular.dart';
import 'package:matematik/ekranlar/sure_doldu.dart';
import 'package:matematik/karakterler/karakter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'araclar/goruntu.dart';

const boyutlar = [('se', iphoneSe), ('telefon', telefon), ('tablet', tablet)];

Finder k(String s) => find.byKey(ValueKey(s));

/// Testlerin günü: 5 Ocak 2027 Salı
Durum veri(Durum d) {
  final ela = d.profilEkle('Ela', 1, KarakterTuru.kedi)!;
  final gun = [18, 25, 12, 30, 0, 28, 15];
  for (var i = 0; i < 7; i++) {
    if (gun[i] > 0) ela.saniyeler[d.gunAnahtari(DateTime(2027, 1, 5 - 6 + i))] = gun[i] * 60;
  }
  // Pencerenin dışındaki gün sayılmaz
  ela.saniyeler['2026-12-29'] = 6000;
  ela.konular.addAll({
    '1-cikarma': KonuIstatistik(dogru: 5, toplam: 12),
    '1-sayma': KonuIstatistik(dogru: 19, toplam: 20),
    '1-toplama': KonuIstatistik(dogru: 7, toplam: 10),
    '2-oruntu': KonuIstatistik(dogru: 0, toplam: 3),
    '1-para': KonuIstatistik(),
    'bozuk': KonuIstatistik(dogru: 1, toplam: 9),
  });
  return d;
}

Future<Durum> durum(WidgetTester t) async => (await t.runAsync(testDurumu))!;

(int, int) soruOku(WidgetTester t) {
  final m = RegExp(r'(\d+) × (\d+)').firstMatch(t.widgetList<Text>(k('kapi_soru')).last.data!)!;
  return (int.parse(m[1]!), int.parse(m[2]!));
}

Future<void> yaz(WidgetTester t, int n) async {
  for (final r in '$n'.split('')) {
    await t.tap(k('tus_$r'));
    await t.pump(const Duration(milliseconds: 60));
  }
  await t.tap(k('tus_tamam'));
  await t.pump(const Duration(milliseconds: 400));
}

Future<void> kilidiTut(WidgetTester t) async {
  final g = await t.startGesture(t.getCenter(k('kapi_kilit')));
  for (var i = 0; i < 10; i++) {
    await t.pump(const Duration(milliseconds: 200));
  }
  await g.up();
  await t.pump(const Duration(milliseconds: 400));
}

Future<void> kapidanGec(WidgetTester t) async {
  await kilidiTut(t);
  final (a, b) = soruOku(t);
  await yaz(t, a * b);
  await t.pump(const Duration(milliseconds: 700));
  await t.pump(const Duration(milliseconds: 1000));
  await t.pump(const Duration(milliseconds: 1000));
}

Future<void> gorunur(WidgetTester t, String s) async {
  await t.ensureVisible(k(s));
  await t.pump(const Duration(milliseconds: 100));
}

void main() {
  setUp(EbeveynKapisi.sifirla);

  for (final tur in KarakterTuru.values) {
    testWidgets('gece: ${tur.name} yastıkta seçilir', (t) async {
      final d = veri(await durum(t))..turSec(tur);
      await kur(t, const SureDolduEkrani(), durum: d);
      await t.pump(const Duration(seconds: 1));
      await goruntuAl(t, 'gece_tur_${tur.name}');
      await t.tap(k('yorgan'));
      await t.tap(find.byType(Karakter));
      for (var i = 0; i < 12; i++) {
        await t.pump(const Duration(milliseconds: 50));
      }
      await goruntuAl(t, 'gece_tur_${tur.name}_mutlu');
      expect(t.takeException(), isNull);
      await kapat(t);
    });
  }

  for (final (ad, boyut) in boyutlar) {
    for (final az in [false, true]) {
      testWidgets('kapı ve panel: $ad, hareket az: $az', (t) async {
        final d = veri(await durum(t));
        await kur(t, const EbeveynEkrani(), durum: d, boyut: boyut, hareketAz: az);
        final e = '${ad}_${az ? 'az' : 'tam'}';
        await goruntuAl(t, 'kapi_kilit_$e');
        final g = await t.startGesture(t.getCenter(k('kapi_kilit')));
        await t.pump();
        await t.pump(const Duration(milliseconds: 900));
        await goruntuAl(t, 'kapi_dolum_$e');
        // Erken bırakınca açılmaz
        await g.up();
        await t.pump(const Duration(seconds: 2));
        expect(k('kapi_soru'), findsNothing);
        await kilidiTut(t);
        await t.tap(k('tus_9'));
        await t.pump(const Duration(milliseconds: 400));
        await goruntuAl(t, 'kapi_soru_$e');
        await t.tap(k('tus_sil'));
        await t.pump();
        final (a, b) = soruOku(t);
        await yaz(t, a * b);
        await t.pump(const Duration(milliseconds: 700));
        await t.pump(const Duration(milliseconds: 330));
        await goruntuAl(t, 'panel_giris_$e');
        await t.pump(const Duration(seconds: 1));
        await t.pump(const Duration(seconds: 1));
        expect(find.text('Ela son 7 günde'), findsOneWidget);
        expect(find.text('128 dakika oynadı'), findsOneWidget);
        await goruntuAl(t, 'panel_$e');
        await t.tap(k('gun_6'));
        await t.pump();
        await t.pump(const Duration(milliseconds: 120));
        expect(find.text('Bugün: 15 dakika'), findsOneWidget);
        await goruntuAl(t, 'panel_cubuk_$e');
        await gorunur(t, 'sure_arti');
        await goruntuAl(t, 'panel_orta_$e');
        await gorunur(t, 'profil_sil');
        await t.pump(const Duration(seconds: 1));
        await goruntuAl(t, 'panel_alt_$e');
        await t.tap(k('profil_sil'));
        await t.pump();
        await t.pump(const Duration(milliseconds: 400));
        await goruntuAl(t, 'panel_sil_$e');
        expect(t.takeException(), isNull);
        await kapat(t);
      });

      testWidgets('süre doldu: $ad, hareket az: $az', (t) async {
        final d = veri(await durum(t))..sureSiniriAyarla(15);
        await kur(t, const SureDolduEkrani(), durum: d, boyut: boyut, hareketAz: az);
        final e = '${ad}_${az ? 'az' : 'tam'}';
        await goruntuAl(t, 'gece_$e');
        // Dokunma alanları çakışmaz
        final alan = [for (var i = 0; i < 10; i++) t.getRect(k('yildiz_$i')), t.getRect(k('ay')), t.getRect(k('yorgan'))];
        for (var i = 0; i < alan.length; i++) {
          expect(alan[i].shortestSide, greaterThanOrEqualTo(48));
          for (var j = i + 1; j < alan.length; j++) {
            expect(alan[i].deflate(1).overlaps(alan[j]), isFalse, reason: '$i ve $j çakışıyor');
          }
        }
        await t.tap(k('yildiz_0'));
        await t.tap(k('yildiz_7'));
        await t.tap(k('ay'));
        await t.tap(k('yorgan'));
        await t.pump();
        await t.pump(const Duration(milliseconds: 130));
        await goruntuAl(t, 'gece_dokun_$e');
        await t.pump(const Duration(milliseconds: 300));
        expect(find.text('2 yıldız'), findsOneWidget);
        await t.tap(k('yildiz_0'));
        for (var i = 0; i < 10; i++) {
          await t.tap(k('yildiz_$i'));
        }
        for (var i = 0; i < 5; i++) {
          await t.pump(const Duration(milliseconds: 250));
        }
        expect(find.text('10 yıldız saydın. İyi geceler!'), findsOneWidget);
        await goruntuAl(t, 'gece_kutlama_$e');
        expect(t.takeException(), isNull);
        await kapat(t);
      });
    }
  }

  testWidgets('kapı: yanlışta yeni soru, üç yanlışta mola', (t) async {
    final d = veri(await durum(t));
    await kur(t, const EbeveynEkrani(), durum: d);
    await kilidiTut(t);
    for (var i = 0; i < 3; i++) {
      await yaz(t, 1);
      await t.pump(const Duration(milliseconds: 200));
    }
    expect(find.textContaining('Kısa bir mola'), findsOneWidget);
    await goruntuAl(t, 'kapi_mola');
    await t.tap(k('tus_5'));
    await t.pump();
    expect(find.text('?'), findsOneWidget, reason: 'molada tuş çalışmaz');
    // Kapatıp açmak molayı atlatmaz
    await t.pumpWidget(const SizedBox());
    await kur(t, const EbeveynEkrani(), durum: d);
    await kilidiTut(t);
    expect(find.textContaining('Kısa bir mola'), findsOneWidget);
    for (var i = 0; i < 11; i++) {
      await t.pump(const Duration(seconds: 1));
    }
    final (a, b) = soruOku(t);
    await yaz(t, a * b);
    // Doğrudan sonra hızlı dokunuşlar zararsız
    await t.tap(k('tus_1'), warnIfMissed: false);
    await t.tap(k('tus_tamam'), warnIfMissed: false);
    await t.pump(const Duration(milliseconds: 700));
    await t.pump(const Duration(milliseconds: 400));
    expect(k('sure_arti'), findsOneWidget);
    expect(t.takeException(), isNull);
    await kapat(t);
  });

  testWidgets('kapı ekran okuyucuyla açılır', (t) async {
    final s = t.ensureSemantics();
    await kur(t, const EbeveynEkrani(), durum: veri(await durum(t)));
    t.semantics.tap(find.semantics.byLabel(RegExp('^Kilit')));
    await t.pump();
    await t.pump(const Duration(milliseconds: 500));
    final (a, b) = soruOku(t);
    expect(find.bySemanticsLabel('$a çarpı $b kaç eder?'), findsOneWidget);
    for (final r in '${a * b}'.split('')) {
      t.semantics.tap(find.semantics.byLabel(r));
      await t.pump();
    }
    t.semantics.tap(find.semantics.byLabel('Tamam'));
    await t.pump(const Duration(milliseconds: 700));
    await t.pump(const Duration(seconds: 1));
    expect(find.bySemanticsLabel('Ses ve seslendirme'), findsOneWidget);
    expect(find.bySemanticsLabel('Bugün, 15 dakika'), findsOneWidget);
    s.dispose();
    await kapat(t);
  });

  testWidgets('ayarlar, çocuk seçimi ve silme', (t) async {
    final d = veri(await durum(t));
    d.profilEkle('Muhammedcan', 4, KarakterTuru.kopek);
    d.profilEkle('Zeynepnur', 3, KarakterTuru.tavsan);
    d.profilEkle('Ali', 2, KarakterTuru.penguen);
    d.profilSec('p1');
    await kur(t, const EbeveynEkrani(), durum: d, boyut: iphoneSe);
    await kapidanGec(t);
    await goruntuAl(t, 'panel_dort_cocuk');
    await t.tap(k('cocuk_p2'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 500));
    await t.pump(const Duration(milliseconds: 1200));
    expect(find.text('hiç oynamadı'), findsOneWidget);
    expect(d.profil!.id, 'p1', reason: 'rapora bakmak oynayan profili değiştirmez');
    await goruntuAl(t, 'panel_bos');
    await gorunur(t, 'sure_arti');
    for (var i = 0; i < 12; i++) {
      await t.tap(k('sure_arti'));
      await t.pump(const Duration(milliseconds: 30));
    }
    expect(d.sureSiniri, 120);
    await t.tap(k('sure_eksi'));
    await t.pump(const Duration(milliseconds: 600));
    expect(d.sureSiniri, 105);
    await goruntuAl(t, 'panel_105');
    for (var i = 0; i < 9; i++) {
      await t.tap(k('sure_eksi'));
      await t.pump(const Duration(milliseconds: 30));
    }
    expect(d.sureSiniri, 0);
    await gorunur(t, 'ses');
    await t.tap(k('ses'));
    expect(d.sesAcik, isFalse);
    await gorunur(t, 'demo');
    await t.tap(k('demo'));
    expect(d.demoAcik, isTrue);
    await t.pump(const Duration(milliseconds: 500));
    await goruntuAl(t, 'panel_ayarlar');
    await gorunur(t, 'profil_sil');
    await t.tap(k('profil_sil'));
    await t.pump(const Duration(milliseconds: 400));
    await t.tap(k('sil_vazgec'));
    await t.pump(const Duration(milliseconds: 400));
    expect(d.profiller.length, 4);
    for (var i = 4; i > 0; i--) {
      await gorunur(t, 'profil_sil');
      await t.tap(k('profil_sil'));
      await t.pump(const Duration(milliseconds: 400));
      await t.tap(k('sil_evet'));
      await t.pump(const Duration(milliseconds: 400));
      await t.pump(const Duration(milliseconds: 400));
      expect(d.profiller.length, i - 1);
    }
    expect(find.text('Çocuk profili yok'), findsOneWidget);
    await goruntuAl(t, 'panel_profil_yok');
    expect(t.takeException(), isNull);
    await kapat(t);
  });

  testWidgets('arka plana geçince yeniden kilitlenir', (t) async {
    await kur(t, const EbeveynEkrani(), durum: veri(await durum(t)));
    await kapidanGec(t);
    for (final s in [AppLifecycleState.inactive, AppLifecycleState.hidden, AppLifecycleState.paused, AppLifecycleState.hidden, AppLifecycleState.inactive, AppLifecycleState.resumed]) {
      t.binding.handleAppLifecycleStateChanged(s);
    }
    await t.pump(const Duration(milliseconds: 500));
    await t.pump(const Duration(milliseconds: 500));
    expect(k('kapi_kilit'), findsOneWidget);
    expect(k('sure_arti'), findsNothing);
    await kapat(t);
  });

  testWidgets('süre doldu: kapıdan geçen ebeveyn 15 dakika ekler', (t) async {
    final d = veri(await durum(t))..sureSiniriAyarla(15);
    expect(d.sureDoldu, isTrue);
    await kur(
        t,
        Builder(
          builder: (c) => Center(child: TextButton(key: const ValueKey('ac'), onPressed: () => Navigator.of(c).push(MaterialPageRoute<void>(builder: (_) => const SureDolduEkrani())), child: const Text('aç'))),
        ),
        durum: d);
    await t.tap(k('ac'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 600));
    // Vazgeçen ebeveyn sınırı değiştirmez
    await t.tap(k('gece_sure_ekle'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 600));
    await t.tap(k('kapi_geri'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 600));
    expect(d.sureSiniri, 15);
    await t.tap(k('gece_sure_ekle'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 600));
    await kapidanGec(t);
    expect(d.sureSiniri, 15, reason: 'kalıcı ayara dokunulmaz');
    expect(d.sureDoldu, isFalse);
    d.sureEkle(ekSureSaniye);
    expect(d.sureDoldu, isTrue, reason: 'ek süre de biter');
    expect(k('gece_harita'), findsNothing);
    expect(k('ac'), findsOneWidget);
    expect(t.takeException(), isNull);
    await kapat(t);
  });

  testWidgets('süre doldu: kaydırılan hızlı dokunuşlar ve çift haritaya dönüş güvenli', (t) async {
    final d = veri(await durum(t))..sureSiniriAyarla(120);
    await kur(t, const SureDolduEkrani(), durum: d, boyut: iphoneSe);
    for (var i = 0; i < 30; i++) {
      await t.tap(k(['ay', 'yorgan', 'yildiz_${i % 10}'][i % 3]));
      if (i.isEven) await t.pump(const Duration(milliseconds: 16));
    }
    await t.tap(k('gece_harita'));
    await t.tap(k('gece_harita'), warnIfMissed: false);
    await t.pump(const Duration(milliseconds: 600));
    expect(t.takeException(), isNull);
    await kapat(t);
  });

  testWidgets('büyük yazı taşmaz; dokunulmadan kapanış güvenli', (t) async {
    t.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    final d = veri(await durum(t))..sureSiniriAyarla(15);
    await kur(t, const SureDolduEkrani(), durum: d, boyut: iphoneSe, hareketAz: true);
    await goruntuAl(t, 'gece_buyuk_yazi');
    await kapat(t);
    await kur(t, const EbeveynEkrani(), durum: d, boyut: iphoneSe);
    await kilidiTut(t);
    await goruntuAl(t, 'kapi_buyuk_yazi');
    final (a, b) = soruOku(t);
    await yaz(t, a * b);
    for (var i = 0; i < 4; i++) {
      await t.pump(const Duration(milliseconds: 700));
    }
    await goruntuAl(t, 'panel_buyuk_yazi');
    await gorunur(t, 'demo');
    await goruntuAl(t, 'panel_buyuk_yazi_alt');
    expect(t.takeException(), isNull);
    await kapat(t);
  });

  test('ek süre gerçekten 15 dakika kazandırır', () {
    for (final (sinir, bugun, ek) in [(30, 1805, 0), (30, 100 * 60, 0), (120, 7200, 0), (30, 2700, 900)]) {
      expect(sinir * 60 + yeniEkSaniye(sinir, bugun, ek) - bugun, ekSureSaniye);
    }
  });

  test('ek süre yalnızca o güne ve o çocuğa yazılır, kayıttan geri okunur', () async {
    SharedPreferences.setMockInitialValues({});
    final kayit = await SharedPreferences.getInstance();
    var gun = DateTime(2027, 1, 5, 10);
    final d = Durum(kayit, saat: () => gun)..sureSiniriAyarla(15);
    d.profilEkle('Ela', 1, KarakterTuru.kedi);
    d.profilEkle('Can', 1, KarakterTuru.kopek);
    for (final p in ['p1', 'p2']) {
      d
        ..profilSec(p)
        ..sureEkle(900);
    }
    d.bugunEkSureVer();
    expect(d.sureDoldu, isFalse);
    expect(Durum(kayit, saat: () => gun).sureDoldu, isFalse);
    d.profilSec('p1');
    expect(d.sureDoldu, isTrue);
    d.profilSec('p2');
    gun = DateTime(2027, 1, 6, 10);
    d.sureEkle(900);
    expect(d.sureDoldu, isTrue, reason: 'ertesi gün asıl sınır geçerli');
    expect(d.sureSiniri, 15);
    expect(sonYediGun(d, d.profil!).map((e) => e.dakika), [0, 0, 0, 0, 0, 15, 15]);
  });

  testWidgets('kapı sorusu oyundaki çarpmalardan değildir: iki çarpan da iki basamaklı', (t) async {
    final d = veri(await durum(t));
    await kur(t, const EbeveynEkrani(), durum: d);
    await kilidiTut(t);
    for (var i = 0; i < 20; i++) {
      final (a, b) = soruOku(t);
      expect(a, inInclusiveRange(12, 19));
      expect(b, inInclusiveRange(12, 19));
      EbeveynKapisi.sifirla();
      await yaz(t, 1);
    }
    await kapat(t);
  });

  testWidgets('hesaplar: yedi gün, eşikler, sıra, öneriler', (t) async {
    final d = veri(await durum(t));
    final g = sonYediGun(d, d.profil!);
    expect(g.map((e) => e.kisa), ['Çar', 'Per', 'Cum', 'Cmt', 'Paz', 'Pzt', 'Sal']);
    expect(g.last.bugun, isTrue);
    d.profil!.saniyeler[d.gunAnahtari()] = 5;
    expect(sonYediGun(d, d.profil!).last.dakika, 1);
    final s = konuSatirlari(d.profil!);
    expect(s.map((e) => '${e.sinif}-${e.konu.name}'), ['1-sayma', '1-toplama', '1-cikarma', '2-oruntu']);
    expect(s.map((e) => e.durum), [KonuDurumu.cokIyi, KonuDurumu.iyi, KonuDurumu.destek, KonuDurumu.az]);
    for (final k in Konu.values) {
      for (var i = 1; i <= 4; i++) {
        expect(evdeOneri(k, i), matches(RegExp(r'[.?]$')));
      }
    }
  });

  testWidgets('Türkçe ses yoksa ebeveyne söylenir; lisanslar kapının ardındadır', (t) async {
    addTearDown(() => Ses.turkceSesYok.value = false);
    await kur(t, const EbeveynEkrani(), durum: veri(await durum(t)));
    expect(k('lisanslar'), findsNothing);
    await kapidanGec(t);
    await t.pump(const Duration(seconds: 1));
    expect(find.text('Türkçe ses paketi yüklü değil'), findsNothing);
    Ses.turkceSesYok.value = true;
    await t.pump();
    await gorunur(t, 'ses_paketi_yok');
    expect(find.text('Türkçe ses paketi yüklü değil'), findsOneWidget);
    expect(find.textContaining('metin okuma hizmeti'), findsOneWidget);
    await goruntuAl(t, 'panel_ses_yok');
    await gorunur(t, 'lisanslar');
    await goruntuAl(t, 'panel_lisanslar');
    await t.tap(k('lisanslar'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 800));
    expect(find.byType(LicensePage), findsOneWidget);
    await goruntuAl(t, 'lisans_sayfasi');
    expect(t.takeException(), isNull);
    await kapat(t);
  });
}
