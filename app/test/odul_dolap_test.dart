import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:matematik/cekirdek/durum.dart';
import 'package:matematik/cekirdek/mufredat.dart';
import 'package:matematik/ekranlar/cikartmalar.dart';
import 'package:matematik/ekranlar/dolap.dart';
import 'package:matematik/ekranlar/odul.dart';
import 'package:matematik/ekranlar/sure_doldu.dart';
import 'package:matematik/karakterler/cikartma.dart';
import 'package:matematik/karakterler/cikartma_cizim.dart';
import 'package:matematik/karakterler/karakter.dart';
import 'package:matematik/oyunlar/oyun_ekrani.dart';
import 'package:matematik/uygulama.dart';

import 'araclar/goruntu.dart';

/// Gözle denetim: bütün çıkartmaların verilen anlardaki çizimi tek resimde
Future<void> tablo(WidgetTester t, String ad, List<double> anlar, List<String> kimlik, {double b = 170}) => t.runAsync(() async {
      await yaziYukle();
      final r = ui.PictureRecorder(), c = Canvas(r), w = anlar.length * b, h = kimlik.length * b;
      c.drawRect(Rect.fromLTWH(0, 0, w, h), Paint()..color = const Color(0xFFFFE9C4));
      for (var i = 0; i < kimlik.length; i++) {
        for (var j = 0; j < anlar.length; j++) {
          c
            ..save()
            ..translate(j * b + 15, i * b + 15);
          final a = anlar[j];
          a < 0 ? cikartmaCiz(c, b - 30, kimlik[i], kazanildi: false) : cikartmaCiz(c, b - 30, kimlik[i], t: a);
          c.restore();
        }
      }
      final g = await r.endRecording().toImage(w.toInt(), h.toInt());
      final d = await g.toByteData(format: ui.ImageByteFormat.png);
      File('build/goruntu/$ad.png')
        ..createSync(recursive: true)
        ..writeAsBytesSync(d!.buffer.asUint8List());
    });

const boylar = [('se', iphoneSe), ('telefon', telefon), ('tablet', tablet)];

Future<Durum> durumKur(WidgetTester t, {String ad = 'Ela', int yildiz = 128}) async {
  final d = (await t.runAsync(testDurumu))!;
  d.profilEkle(ad, 1, KarakterTuru.kedi)!.yildiz = yildiz;
  return d;
}

Future<void> ilerlet(WidgetTester t, int ms) async {
  for (var i = 0; i < ms; i += 50) {
    await t.pump(const Duration(milliseconds: 50));
  }
}

TurSonucu sonuc(int yildiz, {String? cikartma, bool ada = false}) => TurSonucu(ada: adaBul('1-sayma'), yildiz: yildiz, cikartma: cikartma, acilanAda: ada ? adaBul('1-oruntu') : null);

void main() {
  for (final (ad, boyut) in boylar) {
    testWidgets('ödül: yıldızlar, sayaç, hediye açılır ($ad)', (t) async {
      final d = await durumKur(t);
      await kur(t, OdulEkrani(sonuc: sonuc(3, cikartma: 'elma', ada: true)), durum: d, boyut: boyut);
      expect(find.text('113'), findsOneWidget);
      await ilerlet(t, 250);
      await goruntuAl(t, 'odul_${ad}_1ucus');
      await ilerlet(t, 700);
      await goruntuAl(t, 'odul_${ad}_2ucus');
      await ilerlet(t, 1550);
      await goruntuAl(t, 'odul_${ad}_3sayac');
      await ilerlet(t, 1600);
      expect(find.text('128'), findsOneWidget);
      expect(find.text('Sana bir hediye var!'), findsOneWidget);
      await goruntuAl(t, 'odul_${ad}_4kapali');
      await t.tap(find.byKey(const ValueKey('hediye')));
      await t.tap(find.byKey(const ValueKey('hediye')));
      await ilerlet(t, 500);
      await goruntuAl(t, 'odul_${ad}_5aciliyor');
      await ilerlet(t, 500);
      await goruntuAl(t, 'odul_${ad}_6aciliyor');
      await ilerlet(t, 1600);
      expect(find.text('Kırmızı elma'), findsOneWidget);
      for (var i = 0; i < 3; i++) {
        await t.tap(find.byKey(ValueKey('yildiz_$i')));
      }
      for (var i = 0; i < 5; i++) {
        await t.tap(find.byType(Karakter), warnIfMissed: false);
        await t.pump(const Duration(milliseconds: 40));
      }
      await ilerlet(t, 200);
      await goruntuAl(t, 'odul_${ad}_7son');
      expect(t.takeException(), isNull);
      await kapat(t);
    });

    testWidgets('ödül: tek yıldız, çıkartmasız, uzun ad ($ad)', (t) async {
      final d = await durumKur(t, ad: 'Muhammed Ğşç', yildiz: 5);
      await kur(t, OdulEkrani(sonuc: sonuc(1)), durum: d, boyut: boyut);
      await ilerlet(t, 4500);
      expect(find.text('5 yıldız topladın.'), findsOneWidget);
      await t.tap(find.byKey(const ValueKey('yildiz_2')));
      await ilerlet(t, 100);
      await goruntuAl(t, 'odul_${ad}_tek');
      expect(t.takeException(), isNull);
      await kapat(t);
    });
  }

  testWidgets('ödül: hediye kendiliğinden açılır, hareket azken de çalışır', (t) async {
    final d = await durumKur(t);
    await kur(t, OdulEkrani(sonuc: sonuc(2, cikartma: 'roket')), durum: d, hareketAz: true);
    await ilerlet(t, 1000);
    expect(find.text('128'), findsOneWidget);
    await ilerlet(t, 8500);
    expect(find.text('Roket'), findsOneWidget);
    await t.tap(find.byType(Karakter), warnIfMissed: false);
    await ilerlet(t, 900);
    await goruntuAl(t, 'odul_az');
    expect(t.takeException(), isNull);
    await kapat(t);
  });

  testWidgets('ödül: haritaya dön bir ekran geri gider, tekrar oyna oyunu açar', (t) async {
    final d = await durumKur(t);
    final gezgin = GlobalKey<NavigatorState>();
    await kur(t, Navigator(key: gezgin, onGenerateRoute: (_) => gecis<void>(const Text('harita'))), durum: d);
    gezgin.currentState!.push(gecis<void>(const Text('ara')));
    gezgin.currentState!.push(gecis<void>(OdulEkrani(sonuc: sonuc(3, cikartma: 'elma'))));
    await ilerlet(t, 1500);
    // Çift dokunuş iki ekran birden kapatmasın; animasyonun ortasında çıkılabilsin
    await t.tap(find.byKey(const ValueKey('odul_don')));
    await t.tap(find.byKey(const ValueKey('odul_don')), warnIfMissed: false);
    await ilerlet(t, 800);
    expect(find.byType(OdulEkrani), findsNothing);
    expect(find.text('ara'), findsOneWidget);
    gezgin.currentState!.push(gecis<void>(OdulEkrani(sonuc: sonuc(2))));
    await ilerlet(t, 1500);
    await t.tap(find.byKey(const ValueKey('odul_tekrar')));
    await ilerlet(t, 900);
    expect(find.byType(OyunEkrani), findsOneWidget);
    expect(find.byType(OdulEkrani), findsNothing);
    expect(t.takeException(), isNull);
    await kapat(t);
  });

  testWidgets('ödül: süre dolduysa tekrar oyna uyku ekranını açar', (t) async {
    final d = await durumKur(t);
    d
      ..sureSiniriAyarla(15)
      ..sureEkle(900);
    await kur(t, OdulEkrani(sonuc: sonuc(2)), durum: d);
    await ilerlet(t, 1500);
    await t.tap(find.byKey(const ValueKey('odul_tekrar')));
    await ilerlet(t, 900);
    expect(find.byType(SureDolduEkrani), findsOneWidget);
    expect(find.byType(OyunEkrani), findsNothing);
    await kapat(t);
  });

  testWidgets('dolap: telefonda dördüncü askının yarısı görünür', (t) async {
    final d = await durumKur(t);
    await kur(t, const DolapEkrani(), durum: d);
    await ilerlet(t, 1500);
    final r = t.getRect(find.byKey(const ValueKey('aski_konduktor')));
    expect(telefon.width - r.left, closeTo(r.width / 2, 1));
    await kapat(t);
  });

  for (final tur in KarakterTuru.values) {
    for (final kiyafet in [Kiyafet.yok, Kiyafet.kasif, Kiyafet.asci, Kiyafet.kral]) {
      testWidgets('dolap küçük telefonda başı saçağa girmez: ${tur.name} ${kiyafet.name}', (t) async {
        final d = await durumKur(t);
        d.turSec(tur);
        d.profil!.kiyafet = kiyafet;
        await kur(t, const DolapEkrani(), durum: d, boyut: iphoneSe);
        await ilerlet(t, 1500);
        await goruntuAl(t, 'dolap_sebas_${tur.name}_${kiyafet.name}');
        // Saçağın altı 52; karakterin en üstteki çizimi kutusunun tepesine yakındır
        expect(t.getRect(find.byWidgetPredicate((w) => w is Karakter && w.dokunulur)).top, greaterThan(64));
        await kapat(t);
      });
    }
  }

  for (final (ad, boyut) in boylar) {
    for (final adet in [0, 7, 18]) {
      testWidgets('albüm: $adet çıkartma ($ad)', (t) async {
        final d = await durumKur(t);
        d.profil!.cikartmalar.addAll(tumCikartmalar.take(adet));
        await kur(t, const CikartmalarEkrani(), durum: d, boyut: boyut);
        await ilerlet(t, 1000);
        await goruntuAl(t, 'album_${ad}_$adet');
        expect(find.text('$adet / 18'), findsOneWidget);
        // Bütün görünenlere art arda dokun
        for (final f in [find.byType(CikartmaOyuncak)]) {
          for (var i = 0; i < f.evaluate().length; i++) {
            await t.tap(f.at(i));
            await t.tap(f.at(i));
          }
        }
        await ilerlet(t, 900);
        await goruntuAl(t, 'album_${ad}_${adet}_oyun');
        if (adet < 18) {
          final g = find.byKey(ValueKey('gizli_${tumCikartmalar[adet]}'));
          if (g.evaluate().isEmpty) {
            await t.tap(find.byKey(const ValueKey('sayfa_1')));
            await ilerlet(t, 300);
            await goruntuAl(t, 'album_${ad}_${adet}_cevir');
            await ilerlet(t, 500);
          }
          await t.tap(g);
          await ilerlet(t, 300);
          expect(find.textContaining('Sıradaki bu!'), findsOneWidget);
          await goruntuAl(t, 'album_${ad}_${adet}_gizli');
        }
        // Sayfayı parmakla çevir, yarıda bırak, geri dön
        await t.drag(find.byType(CikartmalarEkrani), const Offset(-180, 0));
        await t.pump(const Duration(milliseconds: 60));
        await t.fling(find.byType(CikartmalarEkrani), const Offset(200, 0), 900);
        await ilerlet(t, 800);
        expect(t.takeException(), isNull);
        await kapat(t);
      });
    }

    testWidgets('dolap: dene, al, yetmeyen yıldız ($ad)', (t) async {
      final d = await durumKur(t, yildiz: 35);
      await kur(t, const DolapEkrani(), durum: d, boyut: boyut);
      await goruntuAl(t, 'dolap_${ad}_1');
      await ilerlet(t, 500);
      // Denemek satın almaz
      await t.tap(find.byKey(const ValueKey('aski_kasif')));
      await ilerlet(t, 600);
      expect(d.profil!.kiyafet, Kiyafet.yok);
      expect(t.widget<Karakter>(find.byWidgetPredicate((w) => w is Karakter && w.dokunulur)).kiyafet, Kiyafet.kasif);
      await goruntuAl(t, 'dolap_${ad}_2dene');
      await t.tap(find.byKey(const ValueKey('kiyafet_al')));
      await t.tap(find.byKey(const ValueKey('kiyafet_al')), warnIfMissed: false);
      await ilerlet(t, 400);
      await goruntuAl(t, 'dolap_${ad}_3odeme');
      await ilerlet(t, 500);
      await goruntuAl(t, 'dolap_${ad}_4kutla');
      expect(d.profil!.kiyafet, Kiyafet.kasif);
      expect(d.profil!.yildiz, 15);
      await ilerlet(t, 700);
      await t.scrollUntilVisible(find.byKey(const ValueKey('aski_kral')), 120, scrollable: find.byType(Scrollable).first);
      await ilerlet(t, 200);
      await t.tap(find.byKey(const ValueKey('aski_kral')));
      await ilerlet(t, 600);
      expect(find.textContaining('65 yıldız daha topla'), findsOneWidget);
      await t.tap(find.byKey(const ValueKey('kiyafet_al')));
      await ilerlet(t, 150);
      await goruntuAl(t, 'dolap_${ad}_5yetmez');
      expect(d.profil!.yildiz, 15);
      expect(d.profil!.dolap.contains(Kiyafet.kral), isFalse);
      // Karakter değişimi: hızlı hızlı seç, sonuncusu kalır
      for (final k in [KarakterTuru.kopek, KarakterTuru.tavsan, KarakterTuru.penguen, KarakterTuru.kopek]) {
        await t.tap(find.byKey(ValueKey('tur_${k.name}')));
        await t.pump(const Duration(milliseconds: 90));
      }
      await ilerlet(t, 150);
      await goruntuAl(t, 'dolap_${ad}_6perde');
      await ilerlet(t, 1500);
      expect(d.profil!.tur, KarakterTuru.kopek);
      expect(t.widget<Karakter>(find.byWidgetPredicate((w) => w is Karakter && w.dokunulur)).tur, KarakterTuru.kopek);
      expect(t.takeException(), isNull);
      await kapat(t);
    });
  }

  testWidgets('albüm ve dolap hareket azken oynanır, ortasında çıkılır', (t) async {
    final d = await durumKur(t);
    d.profil!.cikartmalar.addAll(tumCikartmalar.take(6));
    await kur(t, const CikartmalarEkrani(), durum: d, hareketAz: true);
    await t.tap(find.byKey(const ValueKey('oyuncak_roket')));
    await t.pump(const Duration(milliseconds: 100));
    await goruntuAl(t, 'album_az');
    await t.tap(find.byKey(const ValueKey('sayfa_1')));
    await t.pump();
    expect(find.byKey(const ValueKey('gizli_muz')), findsOneWidget);
    await kapat(t);
    await kur(t, const DolapEkrani(), durum: d, hareketAz: true);
    await t.tap(find.byKey(const ValueKey('tur_kopek')));
    await t.tap(find.byKey(const ValueKey('aski_kasif')));
    await ilerlet(t, 500);
    await t.tap(find.byKey(const ValueKey('kiyafet_al')));
    await ilerlet(t, 300);
    await goruntuAl(t, 'dolap_az');
    expect(d.profil!.kiyafet, Kiyafet.kasif);
    expect(t.takeException(), isNull);
    await kapat(t);
  });

  testWidgets('her çıkartmanın adı ve çizimi var', (t) async {
    expect(cikartmaBilgileri.keys.toSet(), tumCikartmalar.toSet());
    expect({for (final c in tumCikartmalar) Cikartma.ad(c)}.length, tumCikartmalar.length);
    const anlar = [0.0, .12, .25, .4, .55, .7, .85, -1.0];
    for (var i = 0; i < 3; i++) {
      await tablo(t, 'cikartma_tablo$i', anlar, tumCikartmalar.sublist(i * 6, i * 6 + 6));
    }
  });
}
