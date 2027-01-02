import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:matematik/cekirdek/bildirim_plan.dart';
import 'package:matematik/cekirdek/bildirimler.dart';
import 'package:matematik/cekirdek/derleme.dart';
import 'package:matematik/cekirdek/durum.dart';
import 'package:matematik/cekirdek/kullanim.dart';
import 'package:matematik/cekirdek/mufredat.dart';
import 'package:matematik/ekranlar/bulmaca.dart';
import 'package:matematik/ekranlar/cikartmalar.dart';
import 'package:matematik/ekranlar/ebeveyn.dart';
import 'package:matematik/ekranlar/ebeveyn_hatirlatma.dart';
import 'package:matematik/ekranlar/ebeveyn_hesap.dart';
import 'package:matematik/ekranlar/ebeveyn_kapi.dart';
import 'package:matematik/ekranlar/harita.dart';
import 'package:matematik/ekranlar/odul.dart';
import 'package:matematik/ekranlar/profiller.dart';
import 'package:matematik/ekranlar/sure_doldu.dart';
import 'package:matematik/karakterler/karakter.dart';
import 'package:matematik/uygulama.dart';
import 'package:material_ui/material_ui.dart';

import 'araclar/goruntu.dart';
import 'araclar/sahte.dart';
import 'ebeveyn_test.dart' show boyutlar, gorunur, k, kapidanGec;

Future<Duzenek> duzenek(WidgetTester t, {bool cocuk = true}) async {
  final d = (await t.runAsync(Duzenek.kur))!;
  if (cocuk) d.durum.profilEkle('Ela', 2, KarakterTuru.kedi)!.adalar['2-oruntu'] = 3;
  await t.runAsync(d.hesap.yukle);
  await t.runAsync(d.bildirimler.baslat);
  return d;
}

Future<void> bekle(WidgetTester t, [int ms = 700]) async {
  for (var i = 0; i < 4; i++) {
    await t.pump(Duration(milliseconds: ms ~/ 4));
  }
}

Future<void> dokun(WidgetTester t, String s) async {
  await gorunur(t, s);
  await t.tap(k(s));
  await bekle(t);
}

Future<void> bitir(WidgetTester t, Duzenek d) async {
  await kapat(t);
  Kullanim.etkin = null;
  d.yasam.kapat();
}

/// Kaydırmadan bütünü görmek için uzun ekran
Size uzun(Size b, double boy) => Size(b.width, boy);

PlanliBildirim hatirlatma(Duzenek d, Hedef h) => PlanliBildirim(zaman: DateTime.utc(2027, 1, 5, 9), sira: 0, kod: 'deneme', baslik: 'Paytak balık tuttu', metin: 'Sepette 8 balık var, 5 balık daha geldi. Kaç etti?', hedef: h, karakter: KarakterTuru.penguen, islem: h == Hedef.bulmaca ? '+' : null, a: h == Hedef.bulmaca ? 8 : null, b: h == Hedef.bulmaca ? 5 : null);

void main() {
  setUp(EbeveynKapisi.sifirla);

  for (final (ad, boyut) in boyutlar) {
    testWidgets('ebeveyn bölümü hizmetlerle: $ad', (t) async {
      final d = await duzenek(t);
      d.sunucu.ayar['duyuru'] = {'baslik': 'Yeni adalar yolda', 'metin': '3. sınıfa iki yeni oyun hazırlanıyor.'};
      d.sunucu.ayar['en_dusuk_surum'] = '0.3.0';
      await t.runAsync(d.kullanim.ayarCek);
      await kur(t, const EbeveynEkrani(), durum: d.durum, boyut: boyut, yasam: d.yasam);
      await kapidanGec(t);
      expect(find.text('Yeni sürüm var'), findsOneWidget);
      expect(find.text('Yeni adalar yolda'), findsOneWidget);
      await gorunur(t, 'hatirlatma');
      await goruntuAl(t, 'hizmet_hatirlatma_$ad');
      await gorunur(t, 'hesap_giris');
      await goruntuAl(t, 'hizmet_hesap_$ad');
      await gorunur(t, 'lisanslar');
      await goruntuAl(t, 'hizmet_gizlilik_$ad');
      t.view.physicalSize = uzun(boyut, boyut == tablet ? 1900 : 3400) * 2;
      await bekle(t);
      await goruntuAl(t, 'hizmet_uzun_$ad');
      await dokun(t, 'kullanim');
      expect(d.kullanim.acik, isFalse);
      expect(find.textContaining('sunucumuza bağlanmaz'), findsOneWidget);
      expect(t.takeException(), isNull);
      await bitir(t, d);
    });

    testWidgets('hatırlatma ayarları: $ad', (t) async {
      final d = await duzenek(t);
      await kur(t, const EbeveynEkrani(), durum: d.durum, boyut: boyut, yasam: d.yasam);
      await kapidanGec(t);
      await dokun(t, 'hatirlatma');
      expect((d.katman.sorulan, d.bildirimler.durum), (1, HatirlatmaDurumu.acik));
      await dokun(t, 'hatirlatma_ayar');
      expect(find.byType(HatirlatmaEkrani), findsOneWidget);
      await dokun(t, 'adet_4');
      expect(d.bildirimler.adet, 4);
      await goruntuAl(t, 'hatirlatma_ayar_$ad');
      await dokun(t, 'hi_gec_0');
      expect(t.widget<Text>(k('hi_saat_0')).data, saatYazi(d.bildirimler.saatler(haftaSonu: false).first));
      for (var i = 0; i < 12; i++) {
        await dokun(t, 'hi_gec_3');
      }
      expect(d.bildirimler.saatler(haftaSonu: false).last, saatAraligi(haftaSonu: false).son);
      await dokun(t, 'takma_adli');
      expect(d.bildirimler.takmaAdli, isTrue);
      t.view.physicalSize = uzun(boyut, 1700) * 2;
      await bekle(t);
      await goruntuAl(t, 'hatirlatma_uzun_$ad');
      await dokun(t, 'sayfa_geri');
      d.katman.izin = false;
      await t.runAsync(d.bildirimler.yenile);
      await bekle(t);
      expect(k('hatirlatma_izin_yok'), findsOneWidget);
      await gorunur(t, 'hatirlatma_izin_yok');
      await goruntuAl(t, 'hatirlatma_kapali_$ad');
      expect(t.takeException(), isNull);
      await bitir(t, d);
    });

    testWidgets('hesap akışı: $ad', (t) async {
      final d = await duzenek(t);
      await kur(t, const HesapFormu(kayit: true), durum: d.durum, boyut: boyut, yasam: d.yasam);
      await dokun(t, 'form_gonder');
      expect(find.text('Geçerli bir e-posta adresi yazın.'), findsOneWidget);
      await t.enterText(k('form_eposta'), 'veli@example.com');
      await t.enterText(k('form_sifre'), 'gizli-sifre');
      await dokun(t, 'form_gonder');
      expect(find.text('Devam etmek için gizlilik metnini onaylayın.'), findsOneWidget);
      expect(d.sunucu.istekler, isEmpty, reason: 'onaysız hesap açılmaz');
      await goruntuAl(t, 'hesap_form_$ad');
      await dokun(t, 'form_onay');
      await dokun(t, 'form_gonder');
      await bekle(t);
      expect(find.byType(HesapEkrani), findsOneWidget);
      await dokun(t, 'yedekle');
      expect(find.text('İlerleme yedeklensin mi?'), findsOneWidget);
      await goruntuAl(t, 'hesap_yedek_onay_$ad');
      await dokun(t, 'sor_evet');
      expect(d.sunucu.yedekler.length, 1);
      await dokun(t, 'dogrulama_gonder');
      expect(d.sunucu.yol('/uye/dogrulama').length, 1);
      await dokun(t, 'kod_gir');
      await t.enterText(k('kod_alani'), 'YANLIS');
      await dokun(t, 'kod_gonder');
      expect(k('form_hata'), findsOneWidget);
      await goruntuAl(t, 'hesap_kod_$ad');
      await t.enterText(k('kod_alani'), 'MMAB-2345');
      await dokun(t, 'kod_gonder');
      await bekle(t);
      expect(find.text('Üyelik açık'), findsOneWidget);
      await goruntuAl(t, 'hesap_ekran_$ad');
      t.view.physicalSize = uzun(boyut, 1800) * 2;
      await bekle(t);
      await goruntuAl(t, 'hesap_uzun_$ad');

      // Başka cihaz yedeği değiştirdi
      d.sunucu.yedekler['veli@example.com'] = (9, {
        'bicim': 1,
        'sureSiniri': 0,
        'profiller': [
          Profil(id: 'x1', ad: 'Can', sinif: 3).toJson(),
          Profil(id: 'x2', ad: 'Ela', sinif: 2).toJson(),
        ],
      });
      d.durum.sureEkle(60);
      await dokun(t, 'yedekle');
      expect(k('cakisma'), findsOneWidget);
      await goruntuAl(t, 'hesap_cakisma_$ad');
      await dokun(t, 'cakisma_yedek');
      expect(d.durum.profiller.map((p) => p.ad), ['Can', 'Ela']);

      await dokun(t, 'hesap_sil');
      await t.enterText(k('sil_sifre'), 'yanlis');
      await dokun(t, 'sil_gonder');
      expect(find.text('Şifre hatalı.'), findsWidgets);
      await goruntuAl(t, 'hesap_sil_$ad');
      await t.enterText(k('sil_sifre'), 'gizli-sifre');
      await dokun(t, 'sil_gonder');
      await bekle(t);
      expect(d.sunucu.uyeler, isEmpty);
      expect(d.durum.profiller.length, 2, reason: 'cihazdaki ilerleme kalır');
      expect(d.durum.proEtkin, isFalse);
      expect(t.takeException(), isNull);
      await bitir(t, d);
    });

    testWidgets('bulmaca ve davet: $ad', (t) async {
      final d = await duzenek(t);
      await kur(t, BulmacaEkrani(hatirlatma(d, Hedef.bulmaca)), durum: d.durum, boyut: boyut, yasam: d.yasam);
      await bekle(t, 1200);
      await goruntuAl(t, 'bulmaca_$ad');
      expect(k('bulmaca_13'), findsOneWidget);
      final yanlis = find.byWidgetPredicate((w) => w.key is ValueKey<String> && RegExp(r'^bulmaca_\d+$').hasMatch((w.key! as ValueKey<String>).value) && w.key != const ValueKey('bulmaca_13'));
      expect(yanlis, findsNWidgets(2));
      await t.tap(yanlis.first);
      await bekle(t);
      await goruntuAl(t, 'bulmaca_yanlis_$ad');
      await t.tap(k('bulmaca_13'));
      await bekle(t, 1200);
      await goruntuAl(t, 'bulmaca_dogru_$ad');
      expect(k('bulmaca_oyna'), findsOneWidget);
      expect(t.takeException(), isNull);
      await bitir(t, d);
    });
  }

  testWidgets('hesap ekranından çıkış ebeveyn bölümüne döner', (t) async {
    final d = await duzenek(t);
    await t.runAsync(() => d.hesap.kayitOl('veli@example.com', 'gizli-sifre'));
    await kur(t, const EbeveynEkrani(), durum: d.durum, yasam: d.yasam);
    await kapidanGec(t);
    await dokun(t, 'hesap_yonet');
    await dokun(t, 'cikis');
    await dokun(t, 'sor_evet');
    await bekle(t);
    expect(find.byType(HesapEkrani), findsNothing);
    expect(find.byType(EbeveynEkrani), findsOneWidget);
    expect(k('hesap_ac'), findsOneWidget);
    await bitir(t, d);
  });

  testWidgets('gizlilik metnine bakıp dönen ebeveynin formu kapının altında durur', (t) async {
    final d = await duzenek(t);
    await kur(t, const Scaffold(body: Text('harita')), durum: d.durum, yasam: d.yasam);
    unawaited(t.state<NavigatorState>(find.byType(Navigator)).push(gecis<void>(const EbeveynEkrani())));
    await bekle(t);
    await kapidanGec(t);
    await dokun(t, 'hesap_ac');
    await t.enterText(k('form_eposta'), 'veli@example.com');
    await t.enterText(k('form_sifre'), 'gizli-sifre');
    await dokun(t, 'form_onay');
    void git(List<AppLifecycleState> l) => l.forEach(t.binding.handleAppLifecycleStateChanged);
    const gidis = [AppLifecycleState.inactive, AppLifecycleState.hidden, AppLifecycleState.paused], donus = [AppLifecycleState.hidden, AppLifecycleState.inactive, AppLifecycleState.resumed];
    git(gidis);
    git(donus);
    await bekle(t);
    expect(k('kapi_kilit'), findsOneWidget);
    expect(k('form_eposta'), findsNothing, reason: 'kapı geçilmeden form görünmez');
    await kapidanGec(t);
    expect(find.text('veli@example.com'), findsOneWidget);

    // Form kapının altındayken kendini kapatırsa kapı açılmaz
    await dokun(t, 'form_gonder');
    await dokun(t, 'yedekle');
    git(gidis);
    git(donus);
    await bekle(t);
    t.state<NavigatorState>(find.byType(Navigator)).pop(false);
    await bekle(t);
    expect(k('kapi_kilit'), findsOneWidget);

    // Geri tuşu: ebeveyn bölümü bütünüyle kapanır
    expect(await t.binding.handlePopRoute(), isTrue);
    await bekle(t);
    expect(k('kapi_kilit'), findsNothing);
    expect(find.byType(EbeveynEkrani), findsNothing);
    expect(find.text('harita'), findsOneWidget);
    await bitir(t, d);
  });

  testWidgets('App Store sürümü: kod girişi ve kod sözü yok', (t) async {
    Derleme.magaza = true;
    addTearDown(() => Derleme.magaza = false);
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    final d = await duzenek(t);
    await kur(t, const EbeveynEkrani(), durum: d.durum, yasam: d.yasam);
    await kapidanGec(t);
    expect(k('hesap_ac'), findsOneWidget);
    expect(find.textContaining(RegExp('kod', caseSensitive: false)), findsNothing);
    await t.runAsync(() => d.hesap.kayitOl('veli@example.com', 'gizli-sifre'));
    await bekle(t);
    await dokun(t, 'hesap_yonet');
    expect(find.text('Ücretsiz üyelik'), findsOneWidget);
    expect(k('kod_gir'), findsNothing);
    expect(find.textContaining(RegExp('kod', caseSensitive: false)), findsNothing);
    await bitir(t, d);
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('hediye kodu: hesapsız ebeveyn hesap açar, kodu yazar, adalar açılır (iOS deneme sürümü)', (t) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    final d = await duzenek(t);
    await kur(t, const EbeveynEkrani(), durum: d.durum, yasam: d.yasam);
    await kapidanGec(t);
    final kilitli = dunyalar.expand((x) => x.adalar).firstWhere(d.durum.proGerekli);
    await dokun(t, 'hediye_kodu');
    expect(find.text('Hediye kodunuz için'), findsOneWidget);
    await goruntuAl(t, 'hediye_form');
    await t.enterText(k('form_eposta'), 'veli@example.com');
    await t.enterText(k('form_sifre'), 'gizli-sifre');
    await dokun(t, 'form_onay');
    await dokun(t, 'form_gonder');
    await bekle(t);
    expect(k('kod_alani'), findsOneWidget, reason: 'kod penceresi kendiliğinden gelir');
    await t.enterText(k('kod_alani'), 'mmab-2345');
    await dokun(t, 'kod_gonder');
    await bekle(t);
    expect(find.textContaining('Hediyeniz açıldı!'), findsOneWidget);
    await goruntuAl(t, 'hediye_acildi');
    expect(d.durum.proGerekli(kilitli), isFalse);
    await bitir(t, d);
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('bekleyen silme isteği gizlilik kartında yazar', (t) async {
    final d = await duzenek(t);
    d.kullanim.yaz('oturum', {'saniye': 1});
    await t.runAsync(d.kullanim.gonder);
    d.sunucu.cevrimdisi = true;
    await kur(t, const EbeveynEkrani(), durum: d.durum, yasam: d.yasam);
    await kapidanGec(t);
    expect(k('silme_bekliyor'), findsNothing);
    await dokun(t, 'kullanim');
    expect(k('silme_bekliyor'), findsOneWidget);
    expect(find.textContaining('sunucumuza bağlanmaz'), findsNothing);
    d.sunucu.cevrimdisi = false;
    await t.runAsync(d.kullanim.silmeleriGonder);
    await bekle(t);
    expect(k('silme_bekliyor'), findsNothing);
    await bitir(t, d);
  });

  testWidgets('şifremi unuttum', (t) async {
    final d = await duzenek(t);
    await kur(t, const HesapFormu(kayit: false), durum: d.durum, yasam: d.yasam);
    await t.enterText(k('form_eposta'), 'veli@example.com');
    await goruntuAl(t, 'hesap_giris');
    await dokun(t, 'form_unuttum');
    await dokun(t, 'unuttum_gonder');
    expect(k('unuttum_gitti'), findsOneWidget);
    await goruntuAl(t, 'hesap_unuttum');
    await bitir(t, d);
  });

  testWidgets('hizmetler yokken ebeveyn bölümü çalışır', (t) async {
    final d = (await t.runAsync(testDurumu))!;
    await kur(t, const EbeveynEkrani(), durum: d);
    await kapidanGec(t);
    expect(k('hatirlatma'), findsNothing);
    expect(k('hesap_ac'), findsNothing);
    await kapat(t);
  });

  group('izin daveti', () {
    Future<Duzenek> oduldenDon(WidgetTester t, {Size boyut = telefon}) async {
      final d = await duzenek(t);
      await kur(t, const ProfillerEkrani(), durum: d.durum, boyut: boyut, yasam: d.yasam);
      final n = t.state<NavigatorState>(find.byType(Navigator).first);
      n.push(gecis<void>(const HaritaEkrani()));
      await bekle(t, 1000);
      n.push(gecis<void>(OdulEkrani(sonuc: TurSonucu(ada: adaBul('2-oruntu'), yildiz: 3, cikartma: null, acilanAda: null))));
      await bekle(t, 1000);
      n.pop();
      await bekle(t, 1000);
      expect(k('davet_evet'), findsNothing, reason: 'haritadaki yürüyüş bitmeden çıkmaz');
      await bekle(t, 3000);
      return d;
    }

    for (final (ad, boyut) in boyutlar) {
      testWidgets('ilk turdan sonra kapı ardında sorulur: $ad', (t) async {
        final d = await oduldenDon(t, boyut: boyut);
        expect(k('davet_evet'), findsOneWidget);
        expect(d.katman.sorulan, 0);
        await goruntuAl(t, 'davet_$ad');
        await t.tap(k('davet_evet'));
        await bekle(t, 1000);
        expect(d.katman.sorulan, 0, reason: 'sistem penceresi kapıdan önce çıkmaz');
        await goruntuAl(t, 'davet_kapi_$ad');
        await kapidanGec(t);
        await bekle(t, 1000);
        expect(d.katman.sorulan, 1);
        expect(d.bildirimler.durum, HatirlatmaDurumu.acik);
        await goruntuAl(t, 'davet_sonra_$ad');
        await t.tap(k('davet_tamam'));
        await bekle(t, 1000);
        expect(find.byType(HaritaEkrani), findsOneWidget);
        expect(t.takeException(), isNull);
        await bitir(t, d);
      });
    }

    testWidgets('hayır denirse izin penceresi hiç çıkmaz', (t) async {
      final d = await oduldenDon(t);
      await t.tap(k('davet_hayir'));
      await bekle(t, 1000);
      expect((d.katman.sorulan, d.bildirimler.sorulsun), (0, false));
      await bitir(t, d);
    });
  });

  group('dokunulan hatırlatma', () {
    Future<Duzenek> ac(WidgetTester t, Hedef h, {void Function(Duzenek)? once, Widget ekran = const ProfillerEkrani()}) async {
      final d = await duzenek(t);
      once?.call(d);
      await kur(t, ekran, durum: d.durum, yasam: d.yasam);
      d.katman.dokun(hatirlatma(d, h).yuk);
      await bekle(t, 1200);
      return d;
    }

    testWidgets('bulmaca açılır, geri haritaya döner', (t) async {
      final d = await ac(t, Hedef.bulmaca);
      expect(find.byType(BulmacaEkrani), findsOneWidget);
      await t.tap(k('bulmaca_geri'));
      await bekle(t, 1200);
      expect(find.byType(HaritaEkrani), findsOneWidget);
      await bitir(t, d);
    });

    testWidgets('harita ve çıkartma sayfası', (t) async {
      final d = await ac(t, Hedef.harita);
      expect(find.byType(HaritaEkrani), findsOneWidget);
      d.katman.dokun(hatirlatma(d, Hedef.cikartma).yuk);
      await bekle(t, 1200);
      expect(find.byType(CikartmalarEkrani), findsOneWidget);
      await bitir(t, d);
    });

    testWidgets('süre dolduysa uyku ekranı gelir', (t) async {
      final d = await ac(t, Hedef.bulmaca, once: (d) => d.durum
        ..sureSiniriAyarla(15)
        ..sureEkle(900));
      expect(find.byType(SureDolduEkrani), findsOneWidget);
      expect(find.byType(BulmacaEkrani), findsNothing);
      await bitir(t, d);
    });

    testWidgets('profil yoksa açılış ekranı kalır', (t) async {
      final d = await ac(t, Hedef.bulmaca, once: (d) => d.durum.profilSil(d.durum.profiller.first.id));
      expect(find.byType(ProfillerEkrani), findsOneWidget);
      await bitir(t, d);
    });

    testWidgets('ebeveyn bölümü bölünmez', (t) async {
      final d = await duzenek(t);
      await kur(t, const HaritaEkrani(), durum: d.durum, yasam: d.yasam);
      t.state<NavigatorState>(find.byType(Navigator).first).push(gecis<void>(const EbeveynEkrani()));
      await bekle(t, 1000);
      d.katman.dokun(hatirlatma(d, Hedef.bulmaca).yuk);
      await bekle(t, 1000);
      expect(find.byType(EbeveynEkrani), findsOneWidget);
      expect(find.byType(BulmacaEkrani), findsNothing);
      await bitir(t, d);
    });
  });
}
