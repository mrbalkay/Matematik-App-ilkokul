import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:matematik/cekirdek/durum.dart';
import 'package:matematik/cekirdek/mufredat.dart';
import 'package:matematik/cekirdek/ses.dart';
import 'package:matematik/ekranlar/cikartmalar.dart';
import 'package:matematik/ekranlar/dolap.dart';
import 'package:matematik/ekranlar/ebeveyn.dart';
import 'package:matematik/ekranlar/ebeveyn_kapi.dart';
import 'package:matematik/ekranlar/harita.dart';
import 'package:matematik/ekranlar/harita_balon.dart';
import 'package:matematik/ekranlar/harita_motor.dart';
import 'package:matematik/ekranlar/profiller.dart';
import 'package:matematik/ekranlar/profiller_ekle.dart';
import 'package:matematik/ekranlar/sure_doldu.dart';
import 'package:matematik/karakterler/karakter.dart';
import 'package:matematik/oyunlar/oyun_ekrani.dart';

import 'araclar/goruntu.dart';

const boyutlar = [('se', iphoneSe), ('telefon', telefon), ('tablet', tablet)];

Future<Durum> _durum(WidgetTester t, {int sinif = 1, bool demo = false, int profil = 1}) async {
  final d = (await t.runAsync(testDurumu))!;
  const ad = ['Ela', 'Kerem', 'Defne', 'Can'];
  for (var i = 0; i < profil; i++) {
    d.profilEkle(ad[i], i == 0 ? sinif : i + 1, KarakterTuru.values[i]);
  }
  if (profil > 0) d.profilSec('p1');
  if (demo) d.demoAyarla(true);
  return d;
}

/// Saati gerçekçi karelerle ilerletir
Future<void> akit(WidgetTester t, int ms) async {
  for (var i = 0; i < ms; i += 40) {
    await t.pump(const Duration(milliseconds: 40));
  }
}

DunyaSayfasiState sayfa(WidgetTester t) => t.state<DunyaSayfasiState>(find.byType(DunyaSayfasi).first);
Finder ada(String id) => find.byKey(ValueKey('ada_$id'));
Finder anahtar(String k) => find.byKey(ValueKey(k));

/// Sanal harita noktasının ekrandaki yeri
Offset ekranda(WidgetTester t, Offset sanal) {
  final kutu = t.renderObject<RenderBox>(find.byWidgetPredicate((w) => w is CustomPaint && w.painter is SahneCizer).first);
  return kutu.localToGlobal(sanal * sayfa(t).motor.yer.s);
}

/// Seslendirilen metinleri toplar. Efekt eklentisi testte yoktur, yalnızca konuşma açılır.
Future<List<String>> sesiDinle(WidgetTester t) async {
  final l = <String>[], m = t.binding.defaultBinaryMessenger;
  Ses.dinleyici = (metin) => metin == null ? null : l.add(metin);
  m.setMockMethodCallHandler(const MethodChannel('xyz.luan/audioplayers.global'), (_) async => null);
  // Testte oynatıcı açılmaz; istenen sözler yine dinlenir
  m.setMockMethodCallHandler(const MethodChannel('xyz.luan/audioplayers'), (_) async => throw PlatformException(code: 'yok'));
  await t.runAsync(yaziYukle);
  Ses.devreDisi = false;
  await t.runAsync(Ses.hazirla);
  addTearDown(() {
    Ses.sus();
    Ses.devreDisi = true;
    Ses.dinleyici = null;
  });
  return l;
}

void main() {
  for (final (ad, boyut) in boyutlar) {
    for (var s = 1; s <= 4; s++) {
      testWidgets('harita $s $ad', (t) async {
        final d = await _durum(t, sinif: s, demo: s.isEven);
        if (s == 2) {
          d.profil!.adalar.addAll({'2-oruntu': 3, '2-toplama': 2, '2-cikarma': 1});
          d.profil!.yildiz = 128;
        }
        await kur(t, const HaritaEkrani(), durum: d, boyut: boyut);
        await akit(t, 1400);
        await goruntuAl(t, 'harita_${s}_$ad');
        final k = find.byType(SingleChildScrollView).first;
        await t.drag(k, const Offset(0, 900));
        await akit(t, 400);
        await goruntuAl(t, 'harita_${s}_${ad}_ust');
        expect(t.takeException(), isNull);
        // Durakların dokunma alanları çakışmaz ve yeterince büyüktür
        final l = [for (final a in dunyaBul(s).adalar) t.getRect(ada(a.id))];
        for (var i = 0; i < l.length; i++) {
          expect(l[i].height, greaterThanOrEqualTo(47.9));
          expect(l[i].left, greaterThanOrEqualTo(0));
          expect(l[i].right, lessThanOrEqualTo(boyut.width));
          for (var j = i + 1; j < l.length; j++) {
            expect(l[i].overlaps(l[j]), isFalse);
          }
        }
        await kapat(t);
      });

      testWidgets('sürprizler $s $ad: hepsine dokunulur, hızlı dokunuş bozmaz', (t) async {
        final d = await _durum(t, sinif: s);
        await kur(t, const HaritaEkrani(), durum: d, boyut: boyut);
        await akit(t, 1000);
        final m = sayfa(t).motor;
        expect(m.surprizler.length, greaterThanOrEqualTo(5));
        for (final x in m.surprizler) {
          for (var i = 0; i < 2; i++) {
            m.dokun(x.yer(m.t));
            await t.pump(const Duration(milliseconds: 60));
          }
          expect(x.yas(m.simdi), greaterThanOrEqualTo(0), reason: x.etiket);
          // Adalar sürprizin üstünü örtmesin
          for (final o in m.yer.duraklar) {
            expect((o - x.ev).distance, greaterThan(70), reason: x.etiket);
          }
        }
        await akit(t, 320);
        await goruntuAl(t, 'surpriz_${s}_$ad');
        await akit(t, 400);
        await goruntuAl(t, 'surpriz2_${s}_$ad');
        await akit(t, 2200);
        expect(t.takeException(), isNull);
        await kapat(t);
      });
    }

    testWidgets('profiller $ad', (t) async {
      for (var n = 0; n <= 4; n++) {
        final d = await _durum(t, profil: n);
        if (n > 0) d.profil!.kiyafet = Kiyafet.kasif;
        await kur(t, ProfillerEkrani(key: ValueKey(n)), durum: d, boyut: boyut);
        await akit(t, 1500);
        await goruntuAl(t, 'profil_${n}_$ad');
        expect(anahtar('cocuk_ekle'), n == 4 ? findsNothing : findsOneWidget);
        expect(t.takeException(), isNull);
        await kapat(t);
      }
    });

    testWidgets('çocuk ekleme $ad: klavye alanı ve düğmeyi örtmez', (t) async {
      final d = await _durum(t, profil: 0);
      await kur(t, const ProfillerEkrani(), durum: d, boyut: boyut);
      await t.tap(anahtar('cocuk_ekle'));
      await akit(t, 1500);
      await goruntuAl(t, 'ekle_bos_$ad');
      // Ad yokken başlamaz, ad alanına yönlendirir
      await t.tap(anahtar('basla'));
      await akit(t, 200);
      expect(d.profiller, isEmpty);
      t.view.viewInsets = const FakeViewPadding(bottom: 300 * 2);
      await akit(t, 400);
      await t.enterText(anahtar('ad_alani'), 'Gökkuşağı Prensesi');
      await akit(t, 300);
      final alan = t.getRect(anahtar('ad_alani')), dugme = t.getRect(anahtar('basla'));
      expect(alan.top, greaterThan(50));
      expect(alan.bottom, lessThan(dugme.top));
      expect(dugme.bottom, lessThanOrEqualTo(boyut.height - 300));
      await goruntuAl(t, 'ekle_klavye_$ad');
      t.view.viewInsets = FakeViewPadding.zero;
      await akit(t, 300);
      await t.tap(anahtar('tur_kopek'));
      await t.tap(anahtar('sinif_3'));
      await akit(t, 240);
      await goruntuAl(t, 'ekle_secim_$ad');
      await akit(t, 400);
      await t.tap(anahtar('basla'));
      await t.tap(anahtar('basla'), warnIfMissed: false);
      await akit(t, 360);
      await goruntuAl(t, 'ekle_kutlama_$ad');
      await akit(t, 1600);
      expect(d.profiller, hasLength(1));
      expect(d.profil!.ad.length, lessThanOrEqualTo(12));
      expect((d.profil!.tur, d.profil!.sinif), (KarakterTuru.kopek, 3));
      expect(find.byType(HaritaEkrani), findsOneWidget);
      expect(t.takeException(), isNull);
      // Haritadan geri dönünce profiller
      await t.tap(anahtar('profil_rozeti'));
      await akit(t, 800);
      expect(anahtar('profil_p1'), findsOneWidget);
      await kapat(t);
    });
  }

  testWidgets('profil seçilir, karakter zıplar, harita açılır; çift dokunuş tek açar', (t) async {
    final d = await _durum(t, profil: 3);
    await kur(t, const ProfillerEkrani(), durum: d);
    await akit(t, 1000);
    await t.tap(anahtar('profil_p2'));
    await t.tap(anahtar('profil_p3'));
    await akit(t, 400);
    await goruntuAl(t, 'profil_zipla');
    await akit(t, 1000);
    expect(d.profil!.id, 'p2');
    expect(find.byType(HaritaEkrani), findsOneWidget);
    await kapat(t);
  });

  testWidgets('açık durak: karakter sekerek gider, oyun açılır, dönüşte sıradaki açılır', (t) async {
    final d = await _durum(t, demo: true);
    await kur(t, const HaritaEkrani(), durum: d);
    await akit(t, 1000);
    await t.tap(ada('1-cikarma'));
    await t.tap(ada('1-toplama'), warnIfMissed: false); // yoldayken yok sayılır
    final sira = <double>[];
    for (var i = 0; i < 14; i++) {
      await t.pump(const Duration(milliseconds: 40));
      sira.add(sayfa(t).motor.karakter.yukari);
    }
    expect(sira.any((y) => y > 15), isTrue, reason: 'zıplama yayı');
    await goruntuAl(t, 'harita_yolda');
    expect(find.byType(OyunEkrani), findsNothing);
    await akit(t, 3600);
    expect(find.byType(OyunEkrani), findsOneWidget);
    expect(t.widget<OyunEkrani>(find.byType(OyunEkrani)).ada.id, '1-cikarma');
    d.turBitir(adaBul('1-sayma'), 6);
    Navigator.of(t.element(find.byType(OyunEkrani))).pop();
    await akit(t, 500);
    await akit(t, 3600);
    expect(sayfa(t).motor.durak, 1, reason: 'sıradaki ada: toplama');
    expect(t.takeException(), isNull);
    // Yeniden oynanabilir
    await t.tap(ada('1-toplama'));
    await akit(t, 2400);
    expect(find.byType(OyunEkrani), findsOneWidget);
    await kapat(t);
  });

  testWidgets('ebeveyn demo anahtarını açınca kilitler sırayla açılır', (t) async {
    final d = await _durum(t);
    await kur(t, const HaritaEkrani(), durum: d);
    await akit(t, 1000);
    await t.tap(anahtar('gez_Ebeveyn'));
    await akit(t, 800);
    expect(find.byType(EbeveynEkrani), findsOneWidget);
    d.turBitir(adaBul('1-sayma'), 6);
    d.demoAyarla(true);
    Navigator.of(t.element(find.byType(EbeveynEkrani))).pop();
    await akit(t, 1300);
    await goruntuAl(t, 'harita_acilis');
    await akit(t, 3000);
    expect(sayfa(t).motor.durak, 1);
    await goruntuAl(t, 'harita_acilis_son');
    expect(t.takeException(), isNull);
    await kapat(t);
  });

  testWidgets('kilitli durak: balon açıklar, sonra açık durak oynanır', (t) async {
    final d = await _durum(t);
    await kur(t, const HaritaEkrani(), durum: d);
    await akit(t, 1000);
    for (var i = 0; i < 4; i++) {
      await t.tap(ada('1-cikarma'));
      await t.pump(const Duration(milliseconds: 30));
    }
    await akit(t, 480);
    await goruntuAl(t, 'harita_kilitli');
    expect(find.byType(KonusmaBalonu), findsOneWidget);
    expect(find.textContaining('şimdilik kilitli'), findsOneWidget);
    expect(find.byType(OyunEkrani), findsNothing);
    await akit(t, 7200);
    expect(find.byKey(const ValueKey('kilitli_ebeveyn')), findsNothing);
    // Adanın gövdesine dokunmak da oynatır
    await t.tapAt(ekranda(t, sayfa(t).motor.yer.duraklar[0] + const Offset(-70, 6)));
    await akit(t, 1400);
    expect(find.byType(OyunEkrani), findsOneWidget);
    await kapat(t);
  });

  testWidgets('süre dolduysa oyun yerine süre ekranı', (t) async {
    final d = await _durum(t);
    d
      ..sureSiniriAyarla(1)
      ..sureEkle(61);
    await kur(t, const HaritaEkrani(), durum: d);
    await akit(t, 800);
    await t.tap(ada('1-sayma'));
    await akit(t, 700);
    expect(find.byType(SureDolduEkrani), findsOneWidget);
    expect(find.byType(OyunEkrani), findsNothing);
    await kapat(t);
  });

  testWidgets('karşılama ve yönlendirmeler seslendirilir', (t) async {
    final d = await _durum(t, profil: 0), l = await sesiDinle(t);
    await kur(t, const ProfillerEkrani(), durum: d);
    Ses.devreDisi = false; // kur kapatır
    await akit(t, 1000);
    expect(l, ['Merhaba! Ben Mırnav. Hadi birlikte oynayalım!']);
    await t.tap(anahtar('cocuk_ekle'));
    await akit(t, 800);
    expect(l.last, startsWith('Merhaba! Sana ne diyelim?'));
    await t.tap(find.text('Kaçıncı sınıftasın?'));
    await t.pump();
    expect(l.last, 'Kaçıncı sınıftasın?');
    await t.tap(anahtar('tur_tavsan'));
    await t.pump();
    expect(l.last, 'Merhaba! Ben Pamuk.');
    await t.enterText(anahtar('ad_alani'), 'Ela');
    await t.pump();
    await t.tap(anahtar('basla'));
    await akit(t, 1400);
    expect(l.last, 'Merhaba, Ela!');
    await akit(t, 1200);
    const davet = 'Hadi oynayalım! Sarı düğmeye dokun.';
    expect(l.last, davet);
    expect(find.text(davet), findsOneWidget);
    final n = l.length;
    await akit(t, 6000);
    expect(l, hasLength(n), reason: 'davet bir kez söylenir');
    await t.tap(find.descendant(of: find.byType(DunyaSayfasi), matching: find.byType(Karakter)));
    await t.pump();
    expect(l.last, davet);
    expect(l, hasLength(n + 1));
    await kapat(t);
  });

  testWidgets('ikinci çocuk ebeveyn kapısından geçerek eklenir', (t) async {
    EbeveynKapisi.sifirla();
    final d = await _durum(t);
    await kur(t, const ProfillerEkrani(), durum: d);
    await akit(t, 1000);
    await t.tap(anahtar('cocuk_ekle'));
    await akit(t, 800);
    expect(find.byType(CocukEkleEkrani), findsNothing);
    await t.tap(anahtar('kapi_geri'));
    await akit(t, 800);
    expect(find.byType(CocukEkleEkrani), findsNothing);
    await t.tap(anahtar('cocuk_ekle'));
    await akit(t, 800);
    t.widget<EbeveynKapisi>(find.byType(EbeveynKapisi)).onGecti();
    await akit(t, 800);
    expect(find.byType(CocukEkleEkrani), findsOneWidget);
    await kapat(t);
  });

  testWidgets('sarı etikette kazanılan yıldızlar beyaz şerit üstünde', (t) async {
    final d = await _durum(t);
    d.profil!.adalar.addAll({'1-sayma': 2, '1-toplama': 2});
    await kur(t, const HaritaEkrani(), durum: d);
    await akit(t, 800);
    await goruntuAl(t, 'harita_sari_yildiz');
    final l = find.descendant(of: ada('1-toplama'), matching: find.byType(CustomPaint)).evaluate().map((e) => e.renderObject);
    expect(l, contains(paints..rrect(color: Colors.white)));
    await kapat(t);
  });

  testWidgets('dünya değiştirme: kaydırma, ok ve seçici', (t) async {
    final d = await _durum(t);
    await kur(t, const HaritaEkrani(), durum: d);
    await akit(t, 800);
    await t.fling(find.byType(PageView), const Offset(-300, 0), 1200);
    await akit(t, 300);
    await goruntuAl(t, 'harita_kaydirma');
    await akit(t, 900);
    expect(d.profil!.sinif, 2);
    await t.tap(anahtar('sonraki_dunya'));
    await akit(t, 1000);
    expect(d.profil!.sinif, 3);
    await t.tap(anahtar('dunya_sec_3'));
    await akit(t, 900);
    await goruntuAl(t, 'dunya_secici');
    await t.tap(anahtar('dunya_1'));
    await akit(t, 900);
    expect(d.profil!.sinif, 1);
    expect(t.takeException(), isNull);
    for (final (b, tip) in [('Çıkartmalar', CikartmalarEkrani), ('Dolap', DolapEkrani)]) {
      await t.tap(anahtar('gez_$b'));
      await akit(t, 600);
      expect(find.byType(tip), findsOneWidget);
      Navigator.of(t.element(find.byType(tip))).pop();
      await akit(t, 600);
    }
    await kapat(t);
  });

  for (final (ad, boyut) in boyutlar) {
    testWidgets('dünya seçici taşmaz $ad', (t) async {
      final d = await _durum(t, sinif: 4);
      await kur(t, const HaritaEkrani(), durum: d, boyut: boyut);
      await t.tap(anahtar('dunya_sec_4'));
      await akit(t, 700);
      await goruntuAl(t, 'dunya_secici_$ad');
      expect(t.takeException(), isNull);
      await kapat(t);
    });
  }

  testWidgets('hareketi azalt: kendiliğinden hareket yok, her şey oynanır', (t) async {
    final d = await _durum(t, sinif: 1);
    await kur(t, const ProfillerEkrani(), durum: d, hareketAz: true);
    await t.pump(const Duration(seconds: 2));
    expect(t.binding.hasScheduledFrame, isFalse);
    await goruntuAl(t, 'az_profil');
    await t.tap(anahtar('profil_p1'));
    await akit(t, 1200);
    final m = sayfa(t).motor, t0 = m.t;
    await akit(t, 1500);
    expect(m.t, t0);
    expect(t.binding.hasScheduledFrame, isFalse);
    await goruntuAl(t, 'az_harita');
    await t.tap(ada('1-cikarma'));
    await akit(t, 400);
    expect(find.byType(KonusmaBalonu), findsOneWidget);
    m.dokun(m.surprizler.first.ev);
    await akit(t, 300);
    await goruntuAl(t, 'az_harita_tepki');
    await t.tap(ada('1-sayma'));
    await akit(t, 1200);
    expect(find.byType(OyunEkrani), findsOneWidget);
    await kapat(t);
  });

  testWidgets('hareket ortasında çıkış ve son profilin silinmesi', (t) async {
    final d = await _durum(t, demo: true);
    await kur(t, const ProfillerEkrani(), durum: d);
    await akit(t, 800);
    await t.tap(anahtar('profil_p1'));
    await akit(t, 1600);
    await t.tap(ada('1-cikarma'));
    await akit(t, 200);
    await t.tap(anahtar('profil_rozeti'));
    await akit(t, 3000);
    expect(find.byType(OyunEkrani), findsNothing);
    expect(anahtar('profil_p1'), findsOneWidget);
    await t.tap(anahtar('profil_p1'));
    await akit(t, 1600);
    d.profilSil('p1');
    await akit(t, 1200);
    expect(anahtar('cocuk_ekle'), findsOneWidget);
    expect(t.takeException(), isNull);
    await kapat(t);
  });

  testWidgets('ekran okuyucu: duraklar ve sürprizler adlandırılmış düğmeler', (t) async {
    final s = t.ensureSemantics();
    final d = await _durum(t);
    await kur(t, const HaritaEkrani(), durum: d);
    await akit(t, 800);
    expect(find.semantics.byLabel('Sayma. Oyna'), findsOne);
    expect(find.semantics.byLabel('Toplama. Oyna'), findsOne);
    expect(find.semantics.byLabel('Çıkarma. Kilitli'), findsOne);
    expect(find.semantics.byLabel('Kaptan köpeğin teknesi'), findsOne);
    expect(find.semantics.byLabel('Bulut'), findsExactly(2));
    s.dispose();
    await kapat(t);
  });

  test('yerleşim: yol noktaları duraklar arasında, sıra kilidi kuralı', () {
    for (final w in [320.0, 375.0, 390.0, 600.0, 820.0, 1366.0]) {
      for (var s = 1; s <= 4; s++) {
        final y = Yerlesim(w, 500, s);
        expect(y.w * y.s, closeTo(w, .01));
        expect(y.noktalar, hasLength(dunyaBul(s).adalar.length - 1));
        expect(y.noktalar.every((l) => l.length > 3), isTrue);
        expect(y.duraklar.first.dy, greaterThan(y.duraklar.last.dy));
      }
    }
  });

  testWidgets('dar telefon ve büyük yazı', (t) async {
    final d = await _durum(t, sinif: 4, demo: true, profil: 4);
    d.profil!.ad = 'Gökkuşağıcan';
    t.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    for (final (ad, e) in <(String, Widget)>[('harita', const HaritaEkrani()), ('profil', const ProfillerEkrani()), ('ekle', const CocukEkleEkrani())]) {
      await kur(t, e, durum: d, boyut: const Size(320, 568));
      await akit(t, 1200);
      await goruntuAl(t, 'dar_$ad');
      expect(t.takeException(), isNull, reason: ad);
      await kapat(t);
    }
  });
}
