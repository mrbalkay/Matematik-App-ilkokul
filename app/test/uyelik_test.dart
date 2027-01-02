// Mağaza üyeliği: sahte mağazayla. Gerçek ödeme yalnızca App Store ve Google Play deneme hesaplarında denenir.
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart' show SingleChildScrollView, Size;
import 'package:flutter_test/flutter_test.dart';
import 'package:matematik/cekirdek/durum.dart';
import 'package:matematik/cekirdek/mufredat.dart';
import 'package:matematik/cekirdek/uyelik.dart';
import 'package:matematik/cekirdek/yasam.dart';
import 'package:matematik/ekranlar/ebeveyn_kapi.dart';
import 'package:matematik/ekranlar/harita.dart';
import 'package:matematik/ekranlar/uyelik.dart';
import 'package:matematik/karakterler/karakter.dart';

import 'araclar/goruntu.dart';
import 'araclar/sahte.dart';
import 'ebeveyn_test.dart' show boyutlar, k, kapidanGec;

class SahteMagaza implements Magaza {
  final _akis = StreamController<SatinAlma>.broadcast(sync: true);
  bool? surer = false;
  bool bos = false;
  final alinan = <Donem>[];

  void bildir(SatinAlma s) => _akis.add(s);

  @override
  Stream<SatinAlma> get akis => _akis.stream;
  @override
  Future<List<Urun>> urunler() async => bos
      ? const []
      : const [
          Urun(Donem.haftalik, fiyat: '₺49,99', tutar: 49.99),
          Urun(Donem.aylik, fiyat: '₺129,99', tutar: 129.99),
          Urun(Donem.yillik, fiyat: '₺799,99', tutar: 799.99),
        ];
  @override
  Future<void> satinAl(Urun u) async => alinan.add(u.donem);
  @override
  Future<bool?> etkin() async => surer;
  @override
  Future<void> geriYukle() async {}
}

Future<(Duzenek, SahteMagaza, Uyelik)> kurulum() async {
  final d = await Duzenek.kur(), m = SahteMagaza(), u = Uyelik(d.durum, m);
  d.durum.profilEkle('Ela', 1, KarakterTuru.kedi);
  d.yasam = Yasam(durum: d.durum, kullanim: d.kullanim, hesap: d.hesap, bildirimler: d.bildirimler, sunucu: d.yasam.sunucu, uyelik: u, saat: () => d.an);
  await u.baslat();
  return (d, m, u);
}

Future<void> sira() => Future<void>.delayed(const Duration(milliseconds: 5));

Future<void> akit(WidgetTester t, int ms) async {
  for (var i = 0; i < ms; i += 50) {
    await t.pump(const Duration(milliseconds: 50));
  }
}

void main() {
  setUp(EbeveynKapisi.sifirla);

  test('her sınıfın ilk iki adası ücretsizdir, ötekiler değil', () {
    for (final d in dunyalar) {
      expect([for (final a in d.adalar) a.ucretsiz], [true, true, for (var i = 2; i < d.adalar.length; i++) false]);
    }
    expect(ucretliAda, 28);
  });

  test('satın alınınca açılır, internetsiz sürer, bitince kapanır', () async {
    final (d, m, u) = await kurulum();
    final ada = adaBul('1-cikarma');
    expect(d.durum.proGerekli(ada), isTrue);
    await u.urunleriGetir();
    expect(u.urunler.length, 3);
    await u.al(u.urunler[1]);
    expect(m.alinan, [Donem.aylik]);
    expect(u.mesgul, isTrue);
    m.surer = true;
    m.bildir(SatinAlma.tamam);
    await sira();
    expect((u.mesgul, d.durum.magazaUyesi, d.durum.proGerekli(ada)), (false, true, false));
    // İkinci kez alınmaz
    await u.al(u.urunler[2]);
    expect(m.alinan.length, 1);
    // Uygulama kapanıp açıldı, mağazaya ulaşılamıyor
    final yeni = Durum(d.kayit, saat: () => d.an);
    m.surer = null;
    final u2 = Uyelik(yeni, m);
    await u2.denetle();
    expect(yeni.proEtkin, isTrue);
    m.surer = false;
    await u2.denetle();
    expect(yeni.proEtkin, isFalse);
    expect(Durum(d.kayit, saat: () => d.an).proEtkin, isFalse);
  });

  test('mağazaya 30 gün ulaşılamazsa üyelik yeniden doğrulanana kadar kapanır', () async {
    final (d, m, u) = await kurulum();
    m.surer = true;
    await u.denetle();
    expect(d.durum.proEtkin, isTrue);
    d.an = d.an.add(const Duration(days: 31));
    expect(d.durum.proEtkin, isFalse);
    await u.denetle();
    expect(d.durum.proEtkin, isTrue);
  });

  test('vazgeçme sessizdir; bekleyen ödeme ve hata söylenir, ada açılmaz', () async {
    final (d, m, u) = await kurulum();
    await u.urunleriGetir();
    for (final (s, mesaj) in [(SatinAlma.vazgecildi, isNull), (SatinAlma.bekliyor, contains('onay bekliyor')), (SatinAlma.hata, contains('tamamlanamadı'))]) {
      await u.al(u.urunler.first);
      m.bildir(s);
      await sira();
      expect(u.mesaj, mesaj);
      expect((u.mesgul, d.durum.proEtkin), (false, false));
    }
  });

  test('mağaza üyeliği hesap oturumuna karışmaz, çıkışta kapanmaz', () async {
    final (d, m, u) = await kurulum();
    m.surer = true;
    await u.denetle();
    await d.hesap.yukle();
    await d.hesap.yukle();
    expect(d.hesap.oturumDustu, isFalse);
    d.durum.proAyarla(false, null);
    expect(d.durum.proEtkin, isTrue);
    await u.geriYukle();
    expect(u.mesaj, contains('açıldı'));
    m.surer = false;
    await u.geriYukle();
    expect((u.mesaj, d.durum.proEtkin), ('Bu mağaza hesabında süren bir üyelik bulunamadı.', false));
  });

  for (final (ad, boyut) in boyutlar) {
    testWidgets('üyelik ekranı: seçim, fiyat, koşullar ($ad)', (t) async {
      final (d, m, u) = (await t.runAsync(kurulum))!;
      await kur(t, const UyelikEkrani(), durum: d.durum, boyut: boyut, yasam: d.yasam);
      await akit(t, 500);
      await goruntuAl(t, 'uyelik_$ad');
      expect(find.textContaining('Düzenli olarak yeni adalar'), findsOneWidget);
      expect(find.text('Aylığa göre %48 uygun'), findsOneWidget);
      await t.ensureVisible(k('donem_yillik'));
      await t.tap(k('donem_yillik'));
      await akit(t, 300);
      expect(find.text('Yıllık üye ol: ₺799,99'), findsOneWidget);
      expect(find.textContaining('kendiliğinden yenilenir'), findsOneWidget);
      await t.ensureVisible(k('uye_ol'));
      await t.tap(k('uye_ol'));
      await akit(t, 300);
      expect(m.alinan, [Donem.yillik]);
      await goruntuAl(t, 'uyelik_bekliyor_$ad');
      m.surer = true;
      await t.runAsync(() async {
        m.bildir(SatinAlma.tamam);
        await sira();
      });
      await akit(t, 300);
      expect(find.text('Üyeliğiniz açık'), findsOneWidget);
      expect(k('uyelik_yonet'), findsOneWidget);
      expect(k('uye_ol'), findsNothing);
      await goruntuAl(t, 'uyelik_acik_$ad');
      expect(t.takeException(), isNull);
      await kapat(t);
      u.dispose();
    });
  }

  // App Store Connect'teki abonelik inceleme görseli bundan hazırlanır
  testWidgets('üyelik ekranı iOS: Apple koşulları ve bağlantılar', (t) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    final (d, _, u) = (await t.runAsync(kurulum))!;
    await kur(t, const UyelikEkrani(), durum: d.durum, boyut: const Size(430, 932), yasam: d.yasam);
    await akit(t, 500);
    await goruntuAl(t, 'uyelik_ios');
    expect(find.textContaining('Apple hesabınızdan'), findsOneWidget);
    expect(find.textContaining('Google'), findsNothing);
    expect(k('kosullar'), findsOneWidget);
    expect(k('geri_yukle'), findsOneWidget);
    await kapat(t);
    u.dispose();
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('mağazaya ulaşılamazsa yeniden denenir', (t) async {
    final (d, m, u) = (await t.runAsync(kurulum))!;
    m.bos = true;
    await kur(t, const UyelikEkrani(), durum: d.durum, yasam: d.yasam);
    await akit(t, 300);
    expect(k('urun_yok'), findsOneWidget);
    await goruntuAl(t, 'uyelik_yok');
    m.bos = false;
    await t.tap(find.text('Yeniden dene'));
    await akit(t, 300);
    expect(k('uye_ol'), findsOneWidget);
    await kapat(t);
    u.dispose();
  });

  for (final no in ['1-cikarma', '1-saat']) {
    testWidgets('haritadaki kilitli ada: fiyat çocuğa görünmez, üyelik ebeveyn kapısının ardında ($no)', (t) async {
      final (d, _, u) = (await t.runAsync(kurulum))!;
      await kur(t, const HaritaEkrani(), durum: d.durum, boyut: iphoneSe, yasam: d.yasam);
      await akit(t, 1000);
      if (no == '1-saat') {
        await t.drag(find.byType(SingleChildScrollView).first, const Offset(0, 3000));
        await akit(t, 300);
      }
      await t.tap(k('ada_$no'));
      await akit(t, 1400);
      await goruntuAl(t, 'harita_uyelik_balonu_$no');
      expect(find.textContaining('₺'), findsNothing);
      expect(k('kilitli_ebeveyn').hitTestable(), findsOneWidget);
      await t.tap(k('kilitli_ebeveyn'));
      await akit(t, 900);
      expect(find.byType(EbeveynKapisi), findsOneWidget);
      expect(find.byType(UyelikEkrani), findsNothing);
      await kapidanGec(t);
      expect(find.byType(UyelikEkrani), findsOneWidget);
      await kapat(t);
      u.dispose();
    });
  }
}
