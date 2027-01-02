import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/widgets.dart' show AppLifecycleState;
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:matematik/cekirdek/durum.dart';
import 'package:matematik/cekirdek/hesap.dart';
import 'package:matematik/cekirdek/kullanim.dart';
import 'package:matematik/cekirdek/mufredat.dart';
import 'package:matematik/cekirdek/sunucu.dart';
import 'package:matematik/karakterler/karakter.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'araclar/sahte.dart';

Future<SunucuHatasi> hataBekle(Future<Object?> f) async {
  try {
    await f;
  } on SunucuHatasi catch (h) {
    return h;
  }
  fail('hata beklenirdi');
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('kullanım', () {
    test('kayıtlar sözleşmedeki biçimde gider, takma ad içermez', () async {
      final d = await Duzenek.kur();
      d.durum.profilEkle('Zeynepnur', 1, KarakterTuru.kedi);
      d.kullanim
        ..yaz('acilis', {'kaynak': 'simge'})
        ..yaz('sayfa', {'ad': 'harita'});
      await d.kullanim.gonder();
      expect(d.kullanim.kuyruk, isEmpty);
      final k = jsonDecode(d.sunucu.yol('/kurulum').single.body) as Map;
      expect(k.keys, unorderedEquals(['kurulum', 'platform', 'surum', 'dil', 'isletim', 'model_turu']));
      expect(k['kurulum'], matches(RegExp(r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$')));
      final o = (jsonDecode(d.sunucu.yol('/olay').single.body) as Map)['olaylar'] as List;
      expect(o.length, 2);
      expect((o.first as Map).keys, unorderedEquals(['no', 'tur', 'zaman', 'veri']));
      expect((o.first as Map)['zaman'], endsWith('Z'));
      expect(d.sunucu.yol('/olay').single.headers.containsKey('X-Uye'), isFalse);
      for (final i in d.sunucu.istekler) {
        expect('${i.url}${i.headers}${i.body}', isNot(contains('Zeynepnur')));
      }
    });

    test('internetsiz birikir, kayıttan geri gelir, sonra yüzer yüzer gider', () async {
      final d = await Duzenek.kur();
      d.sunucu.cevrimdisi = true;
      for (var i = 0; i < 250; i++) {
        d.kullanim.yaz('oturum', {'saniye': i});
      }
      await d.kullanim.gonder();
      expect(d.kullanim.kuyruk.length, 250);
      d.yeniden();
      expect(d.kullanim.kuyruk.length, 250);
      d.sunucu.cevrimdisi = false;
      await d.kullanim.gonder();
      expect(d.sunucu.olaylar.length, 250);
      expect(d.sunucu.yol('/olay').length, 3);
      d.yeniden();
      expect(d.kullanim.kuyruk, isEmpty);
    });

    test('en çok 2000 kayıt; en eskiler düşer. 30 günden eskiler gönderilmez', () async {
      final d = await Duzenek.kur();
      for (var i = 0; i < 2010; i++) {
        d.kullanim.yaz('oturum', {'saniye': i});
      }
      expect(d.kullanim.kuyruk.length, 2000);
      expect(d.kullanim.kuyruk.first['veri'], {'saniye': 10});
      d.an = d.an.add(const Duration(days: 31));
      d.kullanim.yaz('oturum', {'saniye': 5});
      await d.kullanim.gonder();
      expect(d.sunucu.olaylar.length, 1);
    });

    test('hatada giderek uzayan bekleme, 429 da Retry-After', () async {
      final d = await Duzenek.kur();
      d.sunucu.cevrimdisi = true;
      d.kullanim.yaz('oturum', {'saniye': 1});
      await d.kullanim.gonder();
      d.sunucu.cevrimdisi = false;
      await d.kullanim.gonder();
      expect(d.sunucu.istekler, isEmpty, reason: '30 saniye dolmadı');
      d.an = d.an.add(const Duration(seconds: 31));
      d.sunucu.zorla.add(SahteSunucu.hata(429, 'cok_fazla_istek', 'x', {}, {'retry-after': '600'}));
      await d.kullanim.gonder();
      d.an = d.an.add(const Duration(minutes: 9));
      await d.kullanim.gonder();
      expect(d.sunucu.istekler.length, 1);
      d.an = d.an.add(const Duration(minutes: 2));
      await d.kullanim.gonder();
      expect(d.sunucu.olaylar.length, 1);
    });

    test('bilinen numarada (409) yeni numara; düşen jetonda (401) yeni kurulum', () async {
      final d = await Duzenek.kur();
      d.sunucu.zorla.add(SahteSunucu.hata(409, 'kurulum_var', 'x'));
      d.kullanim.yaz('oturum', {'saniye': 1});
      await d.kullanim.gonder();
      expect(d.sunucu.yol('/kurulum').map((i) => (jsonDecode(i.body) as Map)['kurulum']).toSet().length, 2);
      final ilk = d.kullanim.kurulum;
      d.sunucu.kurulumlar.clear();
      d.kullanim.yaz('oturum', {'saniye': 2});
      await d.kullanim.gonder();
      expect(d.kullanim.kurulum, isNot(ilk));
      expect(d.sunucu.olaylar.length, 2);
    });

    test('kabul edilmeyen paket kuyruğu tıkamaz; 500 de kayıt durur', () async {
      final d = await Duzenek.kur();
      d.kullanim.yaz('oturum', {'saniye': 1});
      await d.kullanim.gonder();
      d.kullanim.yaz('oturum', {'saniye': 2});
      d.sunucu.zorla.add(http500());
      await d.kullanim.gonder();
      expect(d.kullanim.kuyruk.length, 1);
      d.an = d.an.add(const Duration(minutes: 1));
      d.sunucu.zorla.add(SahteSunucu.hata(400, 'gecersiz_istek', 'x'));
      await d.kullanim.gonder();
      expect(d.kullanim.kuyruk, isEmpty);
    });

    test('kapatılınca kuyruk ve numara silinir, sunucudan silme istenir, bir daha bağlanılmaz', () async {
      final d = await Duzenek.kur();
      d.kullanim.yaz('oturum', {'saniye': 1});
      await d.kullanim.gonder();
      final no = d.kullanim.kurulum;
      d.kullanim.yaz('oturum', {'saniye': 2});
      d.kullanim.acikAyarla(false);
      await pumpEventQueue();
      expect(d.sunucu.kurulumlar, isEmpty);
      final n = d.sunucu.istekler.length;
      d.kullanim.yaz('oturum', {'saniye': 3});
      await d.kullanim.gonder();
      expect(await d.kullanim.ayarCek(zorla: true), isFalse);
      expect(d.kullanim.kuyruk, isEmpty);
      expect(d.sunucu.istekler.length, n);
      d.yeniden();
      expect(d.kullanim.acik, isFalse);
      d.kullanim
        ..acikAyarla(true)
        ..yaz('oturum', {'saniye': 4});
      await d.kullanim.gonder();
      expect(d.kullanim.kurulum, isNot(no));
    });

    test('internetsiz kapatınca silme isteği saklanır, yeniden açılışta da sürer', () async {
      final d = await Duzenek.kur();
      d.kullanim.yaz('oturum', {'saniye': 1});
      await d.kullanim.gonder();
      d.sunucu.cevrimdisi = true;
      d.kullanim.acikAyarla(false);
      await pumpEventQueue();
      expect(d.kullanim.silmeBekliyor, isTrue);
      d.yeniden();
      expect((d.kullanim.acik, d.kullanim.silmeBekliyor), (false, true));
      d.sunucu.cevrimdisi = false;
      await d.yasam.baslat();
      await pumpEventQueue();
      expect(d.sunucu.kurulumlar, isEmpty);
      expect(d.kullanim.silmeBekliyor, isFalse);
      expect(d.sunucu.yol('/kurulum').where((i) => i.method == 'POST').length, 1, reason: 'kapalıyken yeni kurulum açılmaz');
      d.yeniden();
      expect(d.kullanim.silmeBekliyor, isFalse);
      // Sunucuda zaten yoksa bekleyen istek kalmaz
      d.kullanim.acikAyarla(true);
      await d.kullanim.gonder();
      d.sunucu.zorla.add(SahteSunucu.hata(401, 'kurulum_gecersiz', 'x'));
      d.kullanim.acikAyarla(false);
      await pumpEventQueue();
      expect(d.kullanim.silmeBekliyor, isFalse);
    });

    test('gönderim sürerken kapatılırsa kurulum yeniden açılmaz', () async {
      final d = await Duzenek.kur();
      d.kullanim.yaz('oturum', {'saniye': 1});
      await d.kullanim.gonder();
      final kapi = Completer<void>();
      // Silme olaydan önce işlenir: olayın yanıtı 401
      d.sunucu.zorla.add(SahteSunucu.hata(401, 'kurulum_gecersiz', 'x'));
      d.sunucu.beklet = (i) => i.url.path.endsWith('/olay') ? kapi.future : null;
      d.kullanim.yaz('oturum', {'saniye': 2});
      final f = d.kullanim.gonder();
      await pumpEventQueue();
      d.kullanim.acikAyarla(false);
      kapi.complete();
      await f;
      await pumpEventQueue();
      expect(d.sunucu.kurulumlar, isEmpty);
      expect(d.kullanim.kurulum, isNull);
      expect(d.sunucu.yol('/kurulum').where((i) => i.method == 'POST').length, 1);
    });

    test('kurulum açılırken kapatılırsa açılan kurulum da silinir', () async {
      final d = await Duzenek.kur();
      final kapi = Completer<void>();
      d.sunucu.beklet = (i) => i.method == 'POST' && i.url.path.endsWith('/kurulum') ? kapi.future : null;
      d.kullanim.yaz('oturum', {'saniye': 1});
      final f = d.kullanim.gonder();
      await pumpEventQueue();
      d.kullanim.acikAyarla(false);
      kapi.complete();
      await f;
      await pumpEventQueue();
      expect(d.sunucu.kurulumlar, isEmpty);
      expect((d.kullanim.kurulum, d.kullanim.silmeBekliyor), (null, false));
    });

    test('üyelik olay anındaki durumla ayrılır; çıkıştan sonra başka hesaba yazılmaz', () async {
      final d = await Duzenek.kur();
      d.kullanim.yaz('oturum', {'saniye': 1});
      await d.hesap.kayitOl('veli@example.com', 'gizli-sifre');
      d.kullanim.yaz('oturum', {'saniye': 2});
      await d.kullanim.gonder();
      final p = d.sunucu.yol('/olay').toList();
      expect(p.map((i) => i.headers['X-Uye']), [null, d.hesap.jeton]);
      expect({for (final o in d.sunucu.olaylar.values) (o['veri'] as Map)['saniye']: o['uye']}, {1: false, 2: true});
      d.kullanim.yaz('oturum', {'saniye': 3});
      await d.hesap.cikisYap();
      await d.hesap.girisYap('veli@example.com', 'gizli-sifre');
      await d.kullanim.gonder();
      expect(d.sunucu.yol('/olay').last.headers['X-Uye'], isNull);
    });

    test('düşmüş üye oturumunda kayıtlar yine gider', () async {
      final d = await Duzenek.kur();
      d.kullanim.uyeJetonu = () => 'gecersiz';
      d.kullanim.yaz('oturum', {'saniye': 1});
      await d.kullanim.gonder();
      d.sunucu.zorla.add(SahteSunucu.hata(401, 'yetkisiz', 'x'));
      d.kullanim.yaz('oturum', {'saniye': 2});
      await d.kullanim.gonder();
      expect(d.sunucu.olaylar.length, 2);
      expect(d.sunucu.yol('/kurulum').length, 1, reason: 'kurulum yenilenmedi');
    });

    test('ayar: ETag ile değişmeyen indirilmez, altı saatte bir sorulur, kayıttan okunur', () async {
      final d = await Duzenek.kur();
      d.sunucu.ayar['duyuru'] = {'baslik': 'Merhaba', 'metin': 'Yeni ada geliyor.'};
      expect(await d.kullanim.ayarCek(), isTrue);
      expect(await d.kullanim.ayarCek(), isFalse);
      expect(d.sunucu.yol('/ayar').length, 1);
      d.an = d.an.add(const Duration(hours: 7));
      expect(await d.kullanim.ayarCek(), isFalse);
      expect(d.sunucu.yol('/ayar').last.headers['If-None-Match'], isNotNull);
      d.yeniden();
      expect(d.kullanim.uzak.duyuru?.baslik, 'Merhaba');
      expect(UzakAyar.coz({'bildirimler': 3, 'duyuru': 'x', 'en_dusuk_surum': 5}).bildirimAcik, isTrue);
    });

    test('sürüm karşılaştırma', () {
      expect(surumEski('0.2.0+2', '0.3.0'), isTrue);
      expect(surumEski('0.2.0+2', '0.2.0'), isFalse);
      expect(surumEski('1.0.0', '0.9.9'), isFalse);
      expect(surumEski('0.2', '0.2.1'), isTrue);
    });
  });

  group('hesap', () {
    test('kayıt, oturumun kasadan dönmesi, çıkış', () async {
      final d = await Duzenek.kur();
      await d.hesap.yukle();
      await d.hesap.kayitOl(' veli@example.com ', 'gizli-sifre');
      final g = jsonDecode(d.sunucu.yol('/uye/kayit').single.body) as Map;
      expect(g, {'eposta': 'veli@example.com', 'sifre': 'gizli-sifre', 'onay': true, 'metin_surumu': onayMetniSurumu});
      expect(d.hesap.acik, isTrue);
      for (final k in d.kayit.getKeys()) {
        expect('${d.kayit.get(k)}', isNot(anyOf(contains('uye-jetonu'), contains('veli@'), contains('gizli-sifre'))), reason: 'düz kayıtta oturum bilgisi olmaz');
      }
      d.yeniden();
      expect(d.hesap.acik, isFalse);
      await d.hesap.yukle();
      expect(d.hesap.uye?.eposta, 'veli@example.com');
      d.sunucu.cevrimdisi = true;
      await d.hesap.cikisYap();
      expect(d.hesap.acik, isFalse);
      expect(d.kasa.veri, isNot(contains('uye_oturumu')));
      for (final k in d.kayit.getKeys()) {
        expect('${d.kayit.get(k)}', isNot(contains('uye-jetonu')), reason: 'bekleyen çıkışın jetonu da düz kayda yazılmaz');
      }
      // Bağlantı gelince sunucudaki oturum da çıkış anına göre kapanır
      await d.hesap.bekleyenCikislar();
      expect(d.kasa.veri, contains('bekleyen_cikis'));
      d.yeniden();
      d.sunucu.cevrimdisi = false;
      d.an = d.an.add(const Duration(minutes: 5));
      await d.hesap.bekleyenCikislar();
      expect(d.sunucu.oturumlar, isEmpty);
      expect(jsonDecode(d.sunucu.yol('/uye/cikis').last.body), {'gecen': 300});
      expect(d.kasa.veri, isEmpty);
    });

    test('kasadaki oturum kaybolduysa Pro kapanır ve ebeveyne söylenir', () async {
      for (final bozuk in [false, true]) {
        final d = await Duzenek.kur();
        await d.hesap.yukle();
        await d.hesap.kayitOl('veli@example.com', 'gizli-sifre');
        await d.hesap.kodGir('MMAB-2345');
        bozuk ? d.kasa.veri['uye_oturumu'] = '{bozuk' : d.kasa.veri.clear();
        d.yeniden();
        expect(d.durum.proEtkin, isTrue);
        await d.hesap.yukle();
        expect((d.hesap.acik, d.hesap.oturumDustu, d.durum.proEtkin), (false, true, false));
        expect(d.kasa.veri, isEmpty);
      }
    });

    test('kasa o an okunamıyorsa Pro kalır, sonraki açılışta oturum döner', () async {
      final d = await Duzenek.kur();
      await d.hesap.yukle();
      await d.hesap.kayitOl('veli@example.com', 'gizli-sifre');
      await d.hesap.kodGir('MMAB-2345');
      d.kasa.bozuk = true;
      d.yeniden();
      await d.hesap.yukle();
      expect((d.hesap.acik, d.hesap.oturumDustu, d.durum.proEtkin), (false, false, true));
      d.kasa.bozuk = false;
      d.yeniden();
      await d.hesap.yukle();
      expect((d.hesap.acik, d.durum.proEtkin), (true, true));
    });

    test('hesapsız açılışta oturum düştü denmez', () async {
      final d = await Duzenek.kur();
      await d.hesap.yukle();
      d.yeniden();
      await d.hesap.yukle();
      expect(d.hesap.oturumDustu, isFalse);
    });

    test('yeni kurulumda anahtar zincirinde kalan eski oturum silinir', () async {
      final d = await Duzenek.kur();
      d.kasa.veri['uye_oturumu'] = '{"jeton":"eski","uye":{"eposta":"veli@example.com"}}';
      await d.hesap.yukle();
      expect(d.hesap.acik, isFalse);
      expect(d.kasa.veri, isEmpty);
    });

    test('hatalar ebeveyne okunur gelir; yanlış şifre oturumu kapatmaz', () async {
      final d = await Duzenek.kur();
      expect((await hataBekle(d.hesap.girisYap('veli@example.com', 'x'))).mesaj, 'E-posta adresi ya da şifre hatalı.');
      await d.hesap.kayitOl('veli@example.com', 'gizli-sifre');
      expect((await hataBekle(d.hesap.sil('yanlis'))).mesaj, 'Şifre hatalı.');
      d.sunucu.zorla.add(SahteSunucu.hata(401, 'sifre_hatali', 'Şifre hatalı.'));
      await hataBekle(d.hesap.sifreDegistir('yanlis', 'yeni-sifre'));
      expect(d.hesap.acik, isTrue);
      await d.hesap.sifreDegistir('gizli-sifre', 'yeni-sifre');
      expect(d.sunucu.uyeler['veli@example.com'], 'yeni-sifre');
      d.kullanim.kuyruk.clear();
      d.kullanim.yaz('oturum', {'saniye': 1});
      d.kullanim.kuyruk.first['uye'] = false;
      d.kullanim.yaz('oturum', {'saniye': 2});
      await d.hesap.sil('yeni-sifre');
      expect(d.kullanim.kuyruk.map((o) => o['veri']), [{'saniye': 1}], reason: 'silinen hesapla oynananlar sonradan gönderilmez');
      expect(d.sunucu.uyeler, isEmpty);
      expect(d.hesap.acik, isFalse);
      d.sunucu.cevrimdisi = true;
      expect((await hataBekle(d.hesap.girisYap('veli@example.com', 'x'))).mesaj, contains('İnternet bağlantısını'));
    });

    test('oturum sunucuda düşünce cihazda da kapanır, Pro kalkar', () async {
      final d = await Duzenek.kur();
      await d.hesap.kayitOl('veli@example.com', 'gizli-sifre');
      await d.hesap.kodGir('MMAB-2345');
      expect(d.durum.proEtkin, isTrue);
      d.sunucu.oturumlar.clear();
      await hataBekle(d.hesap.yenile());
      expect((d.hesap.acik, d.hesap.oturumDustu, d.durum.proEtkin), (false, true, false));
    });

    test('Pro kodla açılır, internetsiz sürer, günü gelince biter', () async {
      final d = await Duzenek.kur();
      d.durum.profilEkle('Ela', 1, KarakterTuru.kedi);
      final ada = adaBul('1-cikarma');
      expect(d.durum.proGerekli(ada), isTrue);
      await d.hesap.kayitOl('veli@example.com', 'gizli-sifre');
      expect((await hataBekle(d.hesap.kodGir('YANLIS'))).mesaj, contains('geçerli değil'));
      await d.hesap.kodGir(' mmab-2345 ');
      expect(d.durum.proGerekli(ada), isFalse);
      expect(d.durum.acikMi(ada), isFalse, reason: 'Pro sırayı atlatmaz');
      d.durum.profil!.adalar['1-toplama'] = 3;
      expect(d.durum.acikMi(ada), isTrue);
      d.sunucu.cevrimdisi = true;
      d.yeniden();
      expect(d.durum.proGerekli(ada), isFalse);
      d.an = DateTime.utc(2027, 2, 4, 10, 1);
      expect(d.durum.proGerekli(ada), isTrue);
    });

    test('tarih dilimsizse UTC sayılır', () {
      Uye u(Object? b) => Uye.fromJson({'eposta': 'a', 'dogrulandi': 1, 'plan': 'pro', 'pro_bitis': b});
      expect(u('2027-02-04 10:00:00').proBitis, DateTime.utc(2027, 2, 4, 10));
      expect(u('2027-02-04T10:00:00Z').proBitis, DateTime.utc(2027, 2, 4, 10));
      expect(u(null).proBitis, isNull);
    });
  });

  group('yedek', () {
    Future<Duzenek> uyeli() async {
      final d = await Duzenek.kur();
      d.durum.profilEkle('Ela', 2, KarakterTuru.kedi)!.adalar['2-oruntu'] = 3;
      await d.hesap.yukle();
      await d.hesap.kayitOl('veli@example.com', 'gizli-sifre');
      return d;
    }

    test('yedeklenir, değişiklik yoksa yeniden gönderilmez, kapanışta yenilenir', () async {
      final d = await uyeli();
      await d.hesap.kendiligindenYedekle();
      expect(d.sunucu.yol('/yedek').where((i) => i.method == 'PUT'), isEmpty, reason: 'ebeveyn başlatmadan yedeklenmez');
      expect(await d.hesap.yedekle(), isTrue);
      await d.hesap.kendiligindenYedekle();
      expect(d.sunucu.yedekler['veli@example.com']!.$1, 1);
      d.durum.sureEkle(30);
      d.yeniden();
      await d.hesap.yukle();
      await d.hesap.kendiligindenYedekle();
      expect(d.sunucu.yedekler['veli@example.com']!.$1, 2);
    });

    test('yeni cihaza gelir', () async {
      final d = await uyeli();
      await d.hesap.yedekle();
      final y = await Duzenek.kur();
      y.sunucu.uyeler.addAll(d.sunucu.uyeler);
      y.sunucu.yedekler.addAll(d.sunucu.yedekler);
      await y.hesap.girisYap('veli@example.com', 'gizli-sifre');
      expect(y.hesap.cakisma, isNotNull);
      expect(await y.hesap.yedektenGetir(), isTrue);
      expect(y.durum.profil?.ad, 'Ela');
      expect(y.durum.profil?.adalar, {'2-oruntu': 3});
      expect(y.hesap.cakisma, isNull);
      expect(await y.hesap.yedekle(), isTrue, reason: 'sürüm sırası sürer');
    });

    test('yanıtı kaybolan yedek kendisiyle çakışmaz', () async {
      final d = await uyeli();
      await d.hesap.yedekle();
      d.durum.sureEkle(30);
      d.sunucu.yanitKaybi = (i) => i.method == 'PUT';
      await d.hesap.kendiligindenYedekle();
      expect(d.sunucu.yedekler['veli@example.com']!.$1, 2, reason: 'sunucu aldı, yanıt gelmedi');
      d.sunucu.yanitKaybi = null;
      // Uygulama kapanıp açılır, oyun sürer
      d.yeniden();
      await d.hesap.yukle();
      d.durum.sureEkle(30);
      await d.hesap.kendiligindenYedekle();
      expect(d.hesap.cakisma, isNull);
      expect(d.sunucu.yedekler['veli@example.com']!.$1, 3);
      d.durum.sureEkle(30);
      expect(await d.hesap.yedekle(), isTrue);
    });

    test('üst üste binen iki yedekleme çakışmaz', () async {
      final d = await uyeli();
      await d.hesap.yedekle();
      d.durum.sureEkle(30);
      final ilk = d.hesap.kendiligindenYedekle();
      d.durum.sureEkle(30);
      await Future.wait([ilk, d.hesap.kendiligindenYedekle(), d.hesap.yedekle()]);
      expect(d.hesap.cakisma, isNull);
      expect(jsonEncode(d.sunucu.yedekler['veli@example.com']!.$2), jsonEncode(d.durum.disaAktar()));
    });

    test('çakışmada üstüne yazılmaz; ebeveyn seçer', () async {
      final d = await uyeli();
      await d.hesap.yedekle();
      // Öteki cihaz yeniler
      final baska = {
        'bicim': 1,
        'sureSiniri': 30,
        'profiller': [Profil(id: 'p1', ad: 'Can', sinif: 3).toJson()],
      };
      d.sunucu.yedekler['veli@example.com'] = (5, baska);
      d.durum.sureEkle(60);
      expect(await d.hesap.yedekle(), isFalse);
      expect(d.hesap.cakisma?.surum, 5);
      await d.hesap.kendiligindenYedekle();
      expect(d.sunucu.yedekler['veli@example.com']!.$1, 5);
      expect(await d.hesap.uzerineYaz(), isTrue);
      expect(d.sunucu.yedekler['veli@example.com']!.$1, 6);
      d.sunucu.yedekler['veli@example.com'] = (7, baska);
      await d.hesap.yedekle();
      expect(await d.hesap.yedektenGetir(), isTrue);
      expect((d.durum.profil?.ad, d.durum.sureSiniri), ('Can', 30));
    });

    test('bozuk yedek hiçbir şeyi silmez', () async {
      final d = await uyeli();
      for (final v in <Map<String, dynamic>>[
        {'bicim': 9},
        {'profiller': [{}]},
        {'profiller': [Profil(id: 'a', ad: ' ', sinif: 1).toJson()]},
        {'profiller': [Profil(id: 'a', ad: 'x', sinif: 9).toJson()]},
        {'profiller': [for (var i = 0; i < 5; i++) Profil(id: '$i', ad: 'x', sinif: 1).toJson()]},
      ]) {
        d.sunucu.yedekler['veli@example.com'] = (3, v);
        d.hesap.cakisma = null;
        expect(await d.hesap.yedektenGetir(), isFalse);
      }
      expect(d.durum.profil?.ad, 'Ela');
    });

    test('dört dolu profil 256 KB sınırının çok altındadır; 60 günden eski dakikalar yedeğe girmez', () async {
      final d = await Duzenek.kur();
      for (var i = 0; i < 4; i++) {
        final p = d.durum.profilEkle('Muhammedcan', 4, KarakterTuru.kopek)!;
        for (var g = 0; g < 900; g++) {
          p.saniyeler[d.durum.gunAnahtari(d.an.subtract(Duration(days: g)))] = 3000;
        }
        for (final w in dunyalar) {
          for (final a in w.adalar) {
            p.adalar[a.id] = 3;
            d.durum.konu(a).toplam = 9999;
          }
        }
        p.cikartmalar.addAll(tumCikartmalar);
      }
      final v = jsonEncode(d.durum.disaAktar());
      expect(utf8.encode(v).length, lessThan(30000));
      expect(v, isNot(contains('2026-10-')));
      expect(d.durum.profil!.saniyeler.length, 900, reason: 'cihazdaki kayıt kısalmaz');
    });
  });

  test('yaşam döngüsü: açılış, oturum, kısa ayrılık, bildirimle dönüş', () async {
    final d = await Duzenek.kur();
    addTearDown(d.yasam.kapat);
    d.durum.profilEkle('Ela', 2, KarakterTuru.kedi);
    await d.yasam.baslat();
    await pumpEventQueue();
    List<(String, Object?)> gelen() => [for (final o in d.sunucu.olaylar.values) (o['tur'] as String, (o['veri'] as Map).values.first)];
    expect(gelen(), [('acilis', 'simge')]);
    final b = TestWidgetsFlutterBinding.instance;
    void git(List<AppLifecycleState> l) => l.forEach(b.handleAppLifecycleStateChanged);
    const ayril = [AppLifecycleState.inactive, AppLifecycleState.hidden, AppLifecycleState.paused];
    const don = [AppLifecycleState.hidden, AppLifecycleState.inactive, AppLifecycleState.resumed];
    d.an = d.an.add(const Duration(seconds: 90));
    git(ayril);
    await pumpEventQueue();
    expect(gelen(), [('acilis', 'simge'), ('oturum', 90)]);
    d.an = d.an.add(const Duration(seconds: 20));
    git(don);
    d.an = d.an.add(const Duration(seconds: 10));
    git(ayril);
    await pumpEventQueue();
    expect(gelen().skip(2), [('oturum', 10)], reason: 'kısa ayrılık yeni açılış değildir');
    await d.bildirimler.ac();
    d.an = d.an.add(const Duration(hours: 2));
    git(don);
    d.an = d.an.add(const Duration(milliseconds: 50));
    d.katman.dokun(d.bildirimler.plan.first.yuk);
    await Future<void>.delayed(const Duration(milliseconds: 1000));
    await d.kullanim.gonder();
    expect(gelen().where((e) => e.$1 == 'acilis').last, ('acilis', 'bildirim'));
    expect(gelen().map((e) => e.$1), containsAll(['bildirim_izni', 'bildirim_acildi']));
  });

  test('düz http ve yönlendirme kabul edilmez', () {
    expect(() => Sunucu(adres: 'http://ornek.com'), throwsArgumentError);
    expect(sunucuAdresi, startsWith('https://'));
  });

  test('yerel sunucuyla gerçek HTTP turu', () async {
    await HttpOverrides.runZoned(() async {
      final sahte = SahteSunucu();
      final s = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      // Gelen istek sahte sunucunun kurallarıyla yanıtlanır
      s.listen((i) async {
        final govde = await utf8.decodeStream(i);
        final istek = Uri.parse('https://maths.balkay.net${i.uri}');
        final r = await sahte.istemci.send(_istek(i, istek, govde));
        i.response.statusCode = r.statusCode;
        r.headers.forEach(i.response.headers.set);
        await i.response.addStream(r.stream);
        await i.response.close();
      });
      SharedPreferences.setMockInitialValues({});
      final kayit = await SharedPreferences.getInstance(), durum = Durum(kayit)..profilEkle('Ela', 1, KarakterTuru.kedi);
      final sunucu = Sunucu(adres: 'http://127.0.0.1:${s.port}');
      final k = Kullanim(kayit, sunucu, cihaz: sahteCihaz), h = Hesap(kayit, sunucu, durum, kasa: SahteKasa());
      k.uyeJetonu = () => h.jeton;
      k.yaz('acilis', {'kaynak': 'simge'});
      await k.gonder();
      expect(await k.ayarCek(), isTrue);
      await h.kayitOl('veli@example.com', 'şifre-çğıöşü');
      expect(await h.yedekle(), isTrue);
      await h.kodGir('MMAB-2345');
      k.yaz('oyun_basladi', {'ada': '1-sayma', 'sinif': 1, 'tur': 'meyve'});
      await k.gonder();
      expect(sahte.olaylar.values.map((o) => o['uye']), [false, true]);
      expect(h.uye?.pro, isTrue);
      expect(sahte.uyeler['veli@example.com'], 'şifre-çğıöşü');
      await h.sil('şifre-çğıöşü');
      expect(sahte.yedekler, isEmpty);
      await s.close(force: true);
      expect((await hataBekle(h.girisYap('a@b.co', 'x'))).agHatasi, isTrue);
      k.dispose();
    }, createHttpClient: (c) => _gercek(c));
  });
}

http.Response http500() => http.Response('<html>hata</html>', 500);

http.Request _istek(HttpRequest i, Uri u, String govde) {
  final r = http.Request(i.method, u);
  for (final (ad, kucuk) in const [('Authorization', 'authorization'), ('X-Uye', 'x-uye'), ('If-None-Match', 'if-none-match')]) {
    if (i.headers.value(kucuk) case final d?) r.headers[ad] = d;
  }
  return r..bodyBytes = utf8.encode(govde);
}

HttpClient _gercek(SecurityContext? c) => _Bos().createHttpClient(c);

class _Bos extends HttpOverrides {}
