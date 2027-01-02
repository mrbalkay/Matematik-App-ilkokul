import 'dart:math';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:matematik/cekirdek/durum.dart';
import 'package:matematik/cekirdek/mufredat.dart';
import 'package:matematik/cekirdek/ses.dart';
import 'package:matematik/cekirdek/sorular.dart';
import 'package:matematik/ekranlar/cikartmalar.dart';
import 'package:matematik/ekranlar/dolap.dart';
import 'package:matematik/ekranlar/ebeveyn_kapi.dart';
import 'package:matematik/ekranlar/harita.dart';
import 'package:matematik/ekranlar/odul.dart';
import 'package:matematik/ekranlar/profiller.dart';
import 'package:matematik/karakterler/karakter.dart';
import 'package:matematik/oyunlar/oyun_ekrani.dart';

import 'package:matematik/uygulama.dart';
import 'package:material_ui/material_ui.dart';

import 'araclar/goruntu.dart';

Soru _soru(OyunTuru o, {int a = 3, int b = 2, Konu konu = Konu.toplama, List<int> sec = const [4, 5, 6, 7], int cevap = 5}) =>
    Soru(oyun: o, konu: konu, yazi: '$a + $b', okunus: 'soru', ipucu: 'ipucu metni', a: a, b: b, cevap: cevap, secenekler: sec);

class _Sabit extends SoruUretici {
  _Sabit(this.soru) : super(Random(1));
  final Soru soru;
  @override
  Soru uret(Ada ada, int seviye, {Set<String> oncekiler = const {}}) => soru;
}

Finder k(String s) => find.byKey(ValueKey(s));

Future<void> akis(WidgetTester t, int ms) async {
  for (var i = 0; i < ms; i += 20) {
    await t.pump(const Duration(milliseconds: 20));
  }
}

/// Gerçek gezinme yığını: profiller, harita, oyun
Future<Durum> yigin(WidgetTester t, Soru soru, {List<String>? soylenen, List<String>? cagri}) async {
  final d = (await t.runAsync(testDurumu))!;
  d.profilEkle('Ela', 1, KarakterTuru.kedi);
  await kur(t, const ProfillerEkrani(), durum: d);
  if (soylenen != null) await sesiDinle(t, soylenen, cagri);
  final n = t.state<NavigatorState>(find.byType(Navigator));
  n.push(gecis<void>(const HaritaEkrani()));
  await akis(t, 600);
  n.push(gecis<void>(OyunEkrani(ada: adaBul('1-toplama'), uretici: _Sabit(soru))));
  await akis(t, 1000);
  return d;
}

/// Turu son doğru yanıta kadar oynar; kutlama yeni başlamıştır
Future<void> turuBitir(WidgetTester t) async {
  for (var i = 0; i < turSorusu; i++) {
    await t.tap(k('secenek_1'));
    if (i < turSorusu - 1) await akis(t, 2600);
  }
}

/// Seslendirmeyi açar, metinleri sırasıyla [soylenen] listesine yazar. [kur] sesi kapattığından ondan sonra çağrılır
Future<void> sesiDinle(WidgetTester t, List<String> soylenen, [List<String>? cagri]) async {
  final m = t.binding.defaultBinaryMessenger;
  Ses.dinleyici = (metin) {
    cagri?.add(metin == null ? 'stop' : 'speak');
    if (metin != null) soylenen.add(metin);
  };
  m.setMockMethodCallHandler(const MethodChannel('xyz.luan/audioplayers.global'), (_) async => null);
  m.setMockMethodCallHandler(const MethodChannel('xyz.luan/audioplayers.global/events'), (_) async => null);
  // Testte oynatıcı açılmaz; seslendirme bundan etkilenmez
  m.setMockMethodCallHandler(const MethodChannel('xyz.luan/audioplayers'), (_) async => throw PlatformException(code: 'yok'));
  Ses.devreDisi = false;
  addTearDown(() {
    Ses.devreDisi = true;
    Ses.dinleyici = null;
  });
  await t.runAsync(Ses.hazirla);
  soylenen.clear();
}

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

  testWidgets('geri düğmesine çift dokunuş haritada kalır', (t) async {
    for (final ara in [40, 120, 250, 400]) {
      await yigin(t, _soru(OyunTuru.balon));
      final yer = t.getCenter(k('haritaya_don'));
      await t.tapAt(yer);
      await akis(t, ara);
      await t.tapAt(yer);
      await akis(t, 1500);
      expect(find.byType(OyunEkrani, skipOffstage: false), findsNothing);
      expect(find.byType(HaritaEkrani), findsOneWidget, reason: '$ara ms');
      // Kalkan kalkınca harita yeniden dokunulur
      await t.tapAt(yer);
      await akis(t, 1000);
      expect(find.byType(HaritaEkrani), findsNothing);
      await kapat(t);
    }
  });

  testWidgets('dolap, albüm, ebeveyn kapısı ve ödülden çift dokunuşla çıkış haritada kalır', (t) async {
    final ekranlar = <(Widget Function(), Finder)>[
      (() => const DolapEkrani(), find.bySemanticsLabel('Haritaya dön')),
      (() => const CikartmalarEkrani(), find.bySemanticsLabel('Haritaya dön')),
      (() => EbeveynKapisi(onGecti: () {}, onVazgec: () => t.state<NavigatorState>(find.byType(Navigator)).pop()), k('kapi_geri')),
      (() => OdulEkrani(sonuc: TurSonucu(ada: adaBul('1-toplama'), yildiz: 3, cikartma: null, acilanAda: null)), k('odul_don')),
    ];
    for (final (ekran, dugme) in ekranlar) {
      for (final ara in [60, 250, 400]) {
        await yigin(t, _soru(OyunTuru.balon));
        final n = t.state<NavigatorState>(find.byType(Navigator))..pop();
        await akis(t, 1000);
        final e = ekran();
        n.push(gecis<void>(e));
        await akis(t, 5000);
        final yer = t.getCenter(dugme);
        await t.tapAt(yer);
        await akis(t, ara);
        await t.tapAt(yer);
        await akis(t, 1500);
        expect(find.byType(HaritaEkrani), findsOneWidget, reason: '${e.runtimeType} $ara ms');
        expect(find.byType(e.runtimeType, skipOffstage: false), findsNothing);
        expect(find.byType(DolapEkrani, skipOffstage: false), findsNothing, reason: '$ara ms');
        await kapat(t);
      }
    }
  });

  testWidgets('ipucu tezgâhtaki ve tabaktaki duruma uyar', (t) async {
    final soylenen = <String>[];
    Finder yazan(String s) => find.text(s);
    const dukkan = Soru(oyun: OyunTuru.dukkan, konu: Konu.para, yazi: 'Tam 5 lira öde', okunus: 'soru', ipucu: 'ipucu', a: 5, b: 0, cevap: 5, topla: true, secenekler: [1, 5]);
    await yigin(t, dukkan, soylenen: soylenen);
    await t.tap(k('para_1'));
    await akis(t, 800);
    await t.tap(k('tamam'));
    await akis(t, 600);
    expect(soylenen.last, '4 lira daha gerek. Önce 1 lira koy.');
    expect(yazan(soylenen.last), findsOneWidget);
    await goruntuAl(t, 'cati_ipucu_dukkan_az');
    await t.tap(k('para_5'));
    await akis(t, 600);
    expect(yazan('Fazla oldu. 1 lirayı geri al.'), findsOneWidget);
    await t.tap(k('tamam'));
    await akis(t, 600);
    expect(soylenen.last, 'Fazla oldu. 1 lirayı geri al.');
    await goruntuAl(t, 'cati_ipucu_dukkan_fazla');
    await kapat(t);

    const pizza = Soru(oyun: OyunTuru.pizza, konu: Konu.kesir, yazi: 'Tabağa pizzanın yarısını koy', okunus: 'soru', ipucu: 'ipucu', a: 2, b: 4, dizi: [0], cevap: 2, topla: true);
    await yigin(t, pizza, soylenen: soylenen);
    for (var i = 0; i < 3; i++) {
      await t.tap(k('dilim_$i'));
      await akis(t, 800);
    }
    await t.tap(k('tamam'));
    await akis(t, 600);
    expect(soylenen.last, 'Fazla oldu. 1 dilimi geri al.');
    await goruntuAl(t, 'cati_ipucu_pizza_fazla');
    await t.tap(k('dilim_0'));
    await akis(t, 600);
    expect(yazan('Tam oldu. Şimdi Tamam’a dokun.'), findsOneWidget);
    await t.tap(k('tamam'));
    await akis(t, 300);
    expect(yazan('Tam oldu. Şimdi Tamam’a dokun.'), findsNothing);
    await kapat(t);
  });

  testWidgets('son kutlamada geri: tur yazılır, ödül ekranı gelir, harita yerinde kalır', (t) async {
    for (final bekle in [20, 800, 1280, 1440]) {
      final d = await yigin(t, _soru(OyunTuru.balon));
      await turuBitir(t);
      await akis(t, bekle);
      expect(d.profil!.yildiz, 15);
      expect(d.profil!.adalar, {'1-toplama': 3});
      expect(find.text('15'), findsNothing, reason: 'yıldızları ödül ekranı sayar');
      await t.tap(k('haritaya_don'));
      await akis(t, 2200);
      expect(find.byType(OdulEkrani), findsOneWidget);
      expect(find.byType(OyunEkrani, skipOffstage: false), findsNothing);
      expect(find.byType(HaritaEkrani, skipOffstage: false), findsOneWidget, reason: '$bekle ms');
      expect(d.profil!.yildiz, 15, reason: 'bir kez yazılır');
      await kapat(t);
    }
  });

  testWidgets('kapanırken kutlama biterse yeni soru okunmaz, harita kalır', (t) async {
    final soylenen = <String>[];
    await yigin(t, _soru(OyunTuru.balon), soylenen: soylenen);
    expect(soylenen.last, 'soru');
    await t.tap(k('secenek_1'));
    await akis(t, 1400);
    soylenen.clear();
    await t.tap(k('haritaya_don'));
    await akis(t, 1500);
    expect(soylenen, isNot(contains('soru')));
    expect(find.byType(HaritaEkrani), findsOneWidget);
    await kapat(t);
  });

  testWidgets('arka planda konuşmaz ve ilerlemez, dönünce sürer', (t) async {
    final soylenen = <String>[];
    void asama(List<AppLifecycleState> l) => l.forEach(t.binding.handleAppLifecycleStateChanged);
    const git = [AppLifecycleState.inactive, AppLifecycleState.hidden, AppLifecycleState.paused], don = [AppLifecycleState.hidden, AppLifecycleState.inactive, AppLifecycleState.resumed];
    addTearDown(() => asama(const [AppLifecycleState.resumed]));
    await yigin(t, _soru(OyunTuru.balon), soylenen: soylenen);
    soylenen.clear();
    asama(git);
    await t.pump(const Duration(seconds: 40));
    expect(soylenen, isEmpty);
    asama(don);
    await akis(t, 14500);
    expect(soylenen, ['soru']);
    await t.tap(k('secenek_1'));
    await akis(t, 300);
    asama(git);
    await t.pump(const Duration(seconds: 5));
    expect(soylenen, ['soru', ovguler[0]], reason: 'övgü söylenir, arka planda başka söz çıkmaz');
    asama(don);
    await akis(t, 1800);
    expect(soylenen, hasLength(3), reason: 'sıradaki soru okunur');
    await kapat(t);
  });

  testWidgets('roket yardımı okunan ipucunu bölmez', (t) async {
    final soylenen = <String>[];
    for (final s in [
      _soru(OyunTuru.roket, a: 4, b: 6, konu: Konu.carpma, cevap: 24, sec: const [18, 24, 30]),
      _soru(OyunTuru.roket, a: 24, b: 6, konu: Konu.bolme, cevap: 4, sec: const [5, 4, 3]),
    ]) {
      final uzun = Soru(oyun: s.oyun, konu: s.konu, yazi: s.yazi, okunus: 'soru', ipucu: 'ipucu metni ' * 6, a: s.a, b: s.b, cevap: s.cevap, secenekler: s.secenekler);
      await yigin(t, uzun, soylenen: soylenen);
      await akis(t, 1000);
      soylenen.clear();
      await t.tap(k('secenek_0'));
      await t.pump();
      // Testte oynatıcı yoktur: ipucunun okunduğu elle bildirilir
      Ses.konusuyor.value = true;
      await akis(t, 4000);
      expect(soylenen, [uzun.ipucu]);
      Ses.konusuyor.value = false;
      // Çocuğun kendi dokunuşu sayıyı söyler
      await t.tap(k(s.bolme ? 'yildiz_yigini' : 'sira_1'));
      await akis(t, 1500);
      expect(soylenen.last, s.bolme ? '2' : '12');
      await kapat(t);
    }
  });

  testWidgets('sistemin geri tuşuna art arda basmak haritayı kapatmaz', (t) async {
    for (final ara in [0, 20, 120, 250, 400]) {
      await yigin(t, _soru(OyunTuru.balon));
      await t.binding.handlePopRoute();
      await akis(t, ara);
      await t.binding.handlePopRoute();
      await akis(t, 1000);
      expect(find.byType(OyunEkrani, skipOffstage: false), findsNothing);
      expect(find.byType(HaritaEkrani), findsOneWidget, reason: '$ara ms');
      // Geçiş bitince tuş yine çalışır
      await t.binding.handlePopRoute();
      await akis(t, 1000);
      expect(find.byType(HaritaEkrani, skipOffstage: false), findsNothing);
      await kapat(t);
    }
  });

  testWidgets('ödül ekranının konuşması geçişin sonunda kesilmez', (t) async {
    final soylenen = <String>[], cagri = <String>[];
    await yigin(t, _soru(OyunTuru.balon), soylenen: soylenen, cagri: cagri);
    await turuBitir(t);
    await akis(t, 1600);
    expect(soylenen.last, startsWith('Bravo'));
    await akis(t, 1500);
    expect(find.byType(OyunEkrani, skipOffstage: false), findsNothing);
    expect(cagri.lastWhere((c) => c == 'stop' || c == 'speak'), 'speak');
    await kapat(t);
  });

  testWidgets('bir şey koyup bekleyen çocuğa Tamam hatırlatılır', (t) async {
    final soylenen = <String>[];
    for (final (s, koy, ipucu) in [
      (const Soru(oyun: OyunTuru.meyve, konu: Konu.sayma, yazi: 'y', okunus: 'soru', ipucu: 'ipucu', a: 3, b: 5, cevap: 3, topla: true), 'elma_', 'ipucu'),
      (const Soru(oyun: OyunTuru.pizza, konu: Konu.kesir, yazi: 'y', okunus: 'soru', ipucu: 'ipucu', a: 3, b: 4, dizi: [0], cevap: 3, topla: true), 'dilim_', 'Tabakta 3 dilim olmalı. 2 dilim daha taşı.'),
      (const Soru(oyun: OyunTuru.dukkan, konu: Konu.para, yazi: 'y', okunus: 'soru', ipucu: 'ipucu', a: 9, b: 0, cevap: 9, topla: true, secenekler: [1, 5]), 'para_', '4 lira daha gerek. Önce 1 lira koy.'),
    ]) {
      await yigin(t, s, soylenen: soylenen);
      soylenen.clear();
      await akis(t, 13500);
      expect(soylenen, ['soru'], reason: 'henüz bir şey konmadı');
      await t.tap(k('$koy${s.oyun == OyunTuru.dukkan ? 5 : 0}'));
      await akis(t, 14300);
      expect(soylenen.last, 'Bitince Tamam’a dokun.');
      final tam = t.getTopLeft(k('tamam')).dy;
      await akis(t, 900);
      expect(t.getTopLeft(k('tamam')).dy, isNot(tam), reason: 'düğme hoplar');
      // Yanlış miktar duruyorsa ipucu yinelenir; değişince yine Tamam hatırlatılır
      await t.tap(k('tamam'));
      await akis(t, 15000);
      expect(soylenen.sublist(soylenen.length - 2), [ipucu, ipucu]);
      await t.tap(k('$koy${s.oyun == OyunTuru.dukkan ? 5 : 1}'));
      await akis(t, 14300);
      expect(soylenen.last, 'Bitince Tamam’a dokun.');
      await kapat(t);
    }
  });

  testWidgets('roket: tek onluk bloğunda yardım cevabı söylemez', (t) async {
    final soylenen = <String>[];
    await yigin(t, _soru(OyunTuru.roket, a: 8, b: 30, konu: Konu.carpma, cevap: 240, sec: const [210, 240, 270]), soylenen: soylenen);
    await t.tap(k('secenek_0'));
    await akis(t, 3000);
    await goruntuAl(t, 'roket_8x30_ipucu');
    expect(find.bySemanticsLabel('Onluklar: 8 çarpı 3 onluk'), findsOneWidget);
    await t.tap(k('sira_0'));
    await akis(t, 1800);
    await goruntuAl(t, 'roket_8x30_onluk');
    expect(soylenen.last, '24 onluk');
    expect(soylenen, isNot(contains('240')));
    await t.tap(k('secenek_1'));
    await akis(t, 1000);
    await goruntuAl(t, 'roket_8x30_dogru');
    await kapat(t);
  });
}
