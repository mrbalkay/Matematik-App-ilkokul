import 'package:flutter_test/flutter_test.dart';
import 'package:matematik/cekirdek/bildirim_plan.dart';
import 'package:matematik/cekirdek/bildirimler.dart';
import 'package:matematik/cekirdek/durum.dart';
import 'package:matematik/karakterler/karakter.dart';

import 'araclar/sahte.dart';

Future<Duzenek> hazir({DateTime? an, bool izin = true}) async {
  final d = await Duzenek.kur(an: an ?? DateTime(2027, 1, 5, 10));
  d.katman.izinVerilecek = izin;
  d.durum.profilEkle('Ela', 2, KarakterTuru.kedi);
  await d.bildirimler.baslat();
  return d;
}

List<String> bugun(Duzenek d, [String gun = '2027-01-05']) => [
      for (final (b, _) in d.katman.bekleyen.values)
        if (b.gun == gun) '${b.zaman.hour}.${b.zaman.minute}',
    ]..sort();

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('izin verilmeden hiçbir şey kurulmaz ve sorulmaz', () async {
    final d = await hazir();
    expect(d.katman.sorulan, 0, reason: 'açılışta izin penceresi çıkmaz');
    expect(d.katman.bekleyen, isEmpty);
    expect(d.bildirimler.durum, HatirlatmaDurumu.kapali);
    expect(d.bildirimler.sorulsun, isFalse, reason: 'ilk tur bitmeden sorulmaz');
  });

  test('açılınca iki haftalık takvim kurulur, kapatılınca silinir', () async {
    final d = await hazir();
    expect(await d.bildirimler.ac(), isTrue);
    expect(d.bildirimler.durum, HatirlatmaDurumu.acik);
    expect(d.katman.bekleyen.length, 42);
    expect(bugun(d), ['15.45', '17.15', '18.45']);
    expect(d.kullanim.kuyruk, isEmpty, reason: 'etkin değilken kayıt yazılmaz');
    await d.bildirimler.kapat();
    expect(d.katman.bekleyen, isEmpty);
  });

  test('en çok 64 sınırı: günde 4', () async {
    final d = await hazir();
    await d.bildirimler.ac();
    d.bildirimler.adetAyarla(4);
    await d.bildirimler.yenile();
    expect(d.katman.bekleyen.length, 56);
  });

  test('reddedilirse telefondan kapalı görünür; ayarlardan açılınca kurulur', () async {
    final d = await hazir(izin: false);
    expect(await d.bildirimler.ac(), isFalse);
    expect(d.bildirimler.durum, HatirlatmaDurumu.telefondaKapali);
    expect(d.katman.bekleyen, isEmpty);
    await d.bildirimler.telefonAyarlari();
    expect(d.katman.ayarAcildi, isTrue);
    d.katman.izin = true;
    await d.bildirimler.yenile(acilis: true);
    expect(d.bildirimler.durum, HatirlatmaDurumu.acik);
    expect(d.katman.bekleyen.length, 42);
    d.katman.izin = false;
    await d.bildirimler.yenile();
    expect(d.bildirimler.durum, HatirlatmaDurumu.telefondaKapali);
  });

  test('bugün oynandıysa bugünküler iptal, yarınkiler durur', () async {
    final d = await hazir();
    await d.bildirimler.ac();
    final yarin = bugun(d, '2027-01-06');
    d.durum.sureEkle(59);
    await d.bildirimler.yenile();
    expect(bugun(d).length, 3, reason: 'bir dakikadan azı oynamak sayılmaz');
    d.durum.sureEkle(60);
    await d.bildirimler.yenile();
    expect(bugun(d), isEmpty);
    expect(bugun(d, '2027-01-06'), yarin);
  });

  test('kardeş oynamadıysa günün sonuncusu kalır; süre dolduysa o da kalmaz', () async {
    final d = await hazir();
    d.durum.profilEkle('Can', 1, KarakterTuru.kopek);
    await d.bildirimler.ac();
    d.durum.sureEkle(900);
    await d.bildirimler.yenile();
    expect(bugun(d), ['18.45']);
    d.durum.sureSiniriAyarla(15);
    expect(d.durum.sureDoldu, isTrue);
    await d.bildirimler.yenile();
    expect(bugun(d), isEmpty);
  });

  test('sunucudan kapatılırsa hepsi kalkar', () async {
    final d = await hazir();
    await d.bildirimler.ac();
    d.sunucu.ayar = {
      'bildirimler': {'etkin': false, 'kaliplar': <Object>[]},
    };
    expect(await d.kullanim.ayarCek(), isTrue);
    await d.bildirimler.yenile();
    expect(d.katman.bekleyen, isEmpty);
  });

  test('sunucudan gelen metin kullanılır', () async {
    final d = await hazir();
    d.sunucu.ayar = {
      'bildirimler': {
        'etkin': true,
        'kaliplar': [
          {'kod': 'sunucu_bir', 'baslik': 'Sunucudan', 'metin': 'Yepyeni bir davet', 'dilim': 'herhangi'},
        ],
      },
    };
    await d.kullanim.ayarCek();
    await d.bildirimler.ac();
    expect(d.katman.bekleyen.values.where((e) => e.$1.kod == 'sunucu_bir').length, 1);
  });

  test('değişmeyen takvim yeniden kurulmaz; telefondan silinen tamamlanır', () async {
    final d = await hazir();
    await d.bildirimler.ac();
    final n = d.katman.kurulan;
    await d.bildirimler.yenile();
    expect(d.katman.kurulan, n);
    d.katman.bekleyen.remove(d.katman.bekleyen.keys.first);
    await d.bildirimler.yenile();
    expect(d.katman.kurulan, n + 1);
    expect(d.katman.bekleyen.length, 42);
  });

  test('yaz saati: duvar saati korunur, an kayar', () async {
    // New York: 14 Mart 2027 Pazar 02.00'de saat bir ileri alınır
    final d = await Duzenek.kur(an: DateTime.utc(2027, 3, 12, 12));
    d.katman.dilim = 'America/New_York';
    d.durum.profilEkle('Ela', 1, KarakterTuru.kedi);
    await d.bildirimler.baslat();
    await d.bildirimler.ac();
    final cts = d.katman.bekleyen.values.firstWhere((e) => e.$1.zaman == DateTime.utc(2027, 3, 13, 10, 30)).$2;
    final paz = d.katman.bekleyen.values.firstWhere((e) => e.$1.zaman == DateTime.utc(2027, 3, 14, 10, 30)).$2;
    expect((cts.hour, cts.minute, paz.hour, paz.minute), (10, 30, 10, 30));
    expect(paz.difference(cts), const Duration(hours: 23));
    for (final (b, z) in d.katman.bekleyen.values) {
      expect((z.day, z.hour, z.minute), (b.zaman.day, b.zaman.hour, b.zaman.minute));
    }
  });

  test('saat dilimi değişince hepsi yeniden kurulur; bilinmeyen dilimde Türkiye saati', () async {
    final d = await hazir();
    await d.bildirimler.ac();
    final n = d.katman.kurulan;
    d.katman.dilim = 'Europe/Berlin';
    await d.bildirimler.yenile();
    expect(d.katman.kurulan, greaterThanOrEqualTo(n + 41));
    expect(d.katman.bekleyen.values.first.$2.location.name, 'Europe/Berlin');
    d.katman.dilim = 'Uydurma/Yer';
    await d.bildirimler.yenile();
    expect(d.katman.bekleyen.values.first.$2.location.name, 'Europe/Istanbul');
  });

  test('ayarlar ve geçmiş kayıttan geri gelir', () async {
    final d = await hazir();
    await d.bildirimler.ac();
    d.bildirimler
      ..adetAyarla(2)
      ..saatKaydir(0, 1, haftaSonu: false)
      ..takmaAdAyarla(true);
    await d.bildirimler.yenile();
    final plan = d.bildirimler.plan;
    expect(plan.every((b) => b.metin.startsWith('Merhaba Ela! ')), isTrue);
    d.yeniden();
    expect(d.bildirimler.adet, 2);
    expect(d.bildirimler.saatler(haftaSonu: false).first, 16 * 60 + 15);
    expect(d.bildirimler.takmaAdli, isTrue);
    expect(d.bildirimler.plan, plan);
    final n = d.katman.kurulan;
    await d.bildirimler.baslat();
    expect(d.katman.kurulan, n);
    expect(d.katman.temizlenen, 2, reason: 'çubuktaki eski hatırlatmalar açılışta kalkar');
  });

  test('çocuğa en çok iki kez, bir hafta arayla sorulur', () async {
    final d = await hazir();
    d.durum.profil!.adalar['2-oruntu'] = 2;
    expect(d.bildirimler.sorulsun, isTrue);
    d.bildirimler.soruldu();
    expect(d.bildirimler.sorulsun, isFalse);
    d.an = d.an.add(const Duration(days: 8));
    expect(d.bildirimler.sorulsun, isTrue);
    d.bildirimler.soruldu();
    d.an = d.an.add(const Duration(days: 30));
    expect(d.bildirimler.sorulsun, isFalse);
  });

  test('bildirimle açılış ve dokunma; bozuk yük yok sayılır', () async {
    final d = await hazir();
    await d.bildirimler.ac();
    final b = d.bildirimler.plan.first;
    d.yeniden();
    d.katman.acanYuk = b.yuk;
    expect(await d.bildirimler.baslat(), isTrue);
    expect(d.bildirimler.dokunulan.value, b);
    d.bildirimler.dokunulan.value = null;
    d.katman.dokun('bozuk');
    expect(d.bildirimler.dokunulan.value, isNull);
  });

  test('desteklenmeyen ortamda sessizdir', () async {
    final d = await Duzenek.kur();
    d.katman.destekli = false;
    expect(await d.bildirimler.baslat(), isFalse);
    expect(await d.bildirimler.ac(), isFalse);
    expect(d.bildirimler.durum, HatirlatmaDurumu.desteklenmiyor);
  });

  test('ek süre verilen gün de sınırla uyumludur', () async {
    final d = await hazir();
    await d.bildirimler.ac();
    d.durum
      ..sureSiniriAyarla(15)
      ..sureEkle(900)
      ..bugunEkSureVer();
    expect(d.durum.sureDoldu, isFalse);
    await d.bildirimler.yenile();
    expect(bugun(d), isEmpty, reason: 'tek çocuk oynadı');
    expect(enCokProfil, 4);
    expect(d.bildirimler.plan.every((b) => b.hedef != Hedef.cikartma), isTrue);
  });
}
