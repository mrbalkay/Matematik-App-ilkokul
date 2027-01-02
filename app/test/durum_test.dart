import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:matematik/cekirdek/durum.dart';
import 'package:matematik/cekirdek/mufredat.dart';
import 'package:matematik/karakterler/karakter.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<Durum> kur([Map<String, Object> ilk = const {}]) async {
  SharedPreferences.setMockInitialValues(ilk);
  return Durum(await SharedPreferences.getInstance(), saat: () => DateTime(2027, 1, 5, 10));
}

void main() {
  test('profil ekleme: en çok 4, boş ad olmaz, silinen kimlik çakışmaz', () async {
    final d = await kur();
    expect(d.profilEkle('   ', 1, KarakterTuru.kedi), isNull);
    for (final ad in ['Ela', 'Kerem', 'Defne', 'Can']) {
      expect(d.profilEkle(ad, 1, KarakterTuru.kopek), isNotNull);
    }
    expect(d.profilEkle('Beş', 1, KarakterTuru.kedi), isNull);
    d.profilSil('p2');
    d.profilEkle('Yeni', 2, KarakterTuru.kedi);
    expect(d.profiller.map((p) => p.id).toSet().length, 4);
  });

  test('takma ad: emoji ortadan bölünmez, en çok 12 karakter', () async {
    final d = await kur();
    expect(d.profilEkle('Ela${'🐱' * 5}', 1, KarakterTuru.kedi)!.ad, 'Ela${'🐱' * 5}');
    expect(d.profilEkle('🐱' * 20, 1, KarakterTuru.kedi)!.ad, '🐱' * 12);
  });

  test('ilk iki ada baştan açık, sonrakiler üyelikle; demo hepsini açar', () async {
    final d = await kur();
    d.profilEkle('Ela', 1, KarakterTuru.kedi);
    expect(d.acikMi(adaBul('1-sayma')), isTrue);
    expect(d.acikMi(adaBul('1-toplama')), isTrue);
    expect(d.acikMi(adaBul('1-cikarma')), isFalse);
    expect(d.turBitir(adaBul('1-sayma'), 6).acilanAda, isNull, reason: 'toplama zaten açıktı');
    expect(d.siradaki(1).id, '1-toplama');
    expect(d.turBitir(adaBul('1-toplama'), 6).acilanAda, isNull);
    expect(d.acikMi(adaBul('1-cikarma')), isFalse, reason: 'üyelik gerekli');
    d.demoAyarla(true);
    expect(d.acikMi(adaBul('1-cikarma')), isTrue);
    expect(d.siradaki(1).id, '1-cikarma');
  });

  test('tur: en iyi yıldız korunur, çıkartma bir kez verilir', () async {
    final d = await kur();
    d.profilEkle('Ela', 1, KarakterTuru.kedi);
    final ada = adaBul('1-sayma');
    final a = d.turBitir(ada, 6);
    expect(a.yildiz, 3);
    expect(a.cikartma, tumCikartmalar.first);
    expect(d.profil!.yildiz, 15);
    final b = d.turBitir(ada, 0);
    expect(b.yildiz, 1);
    expect(b.cikartma, isNull);
    expect(d.profil!.adalar[ada.id], 3);
  });

  test('kıyafet yıldızla alınır, yetmezse alınmaz, ikinci kez ücret kesilmez', () async {
    final d = await kur();
    d.profilEkle('Ela', 1, KarakterTuru.kedi);
    expect(d.kiyafetAl(Kiyafet.kasif), isFalse);
    d.profil!.yildiz = 25;
    expect(d.kiyafetAl(Kiyafet.kasif), isTrue);
    expect(d.profil!.yildiz, 5);
    d.kiyafetAl(Kiyafet.yok);
    expect(d.kiyafetAl(Kiyafet.kasif), isTrue);
    expect(d.profil!.yildiz, 5);
  });

  test('kayıt geri okunur; bozuk kayıt açılışı engellemez', () async {
    final d = await kur();
    d.profilEkle('Ela', 3, KarakterTuru.tavsan);
    d.soruIsle(adaBul('3-carpma'), ilkDenemedeDogru: true, yeniSeviye: 2);
    d.turBitir(adaBul('3-carpma'), 4);
    d
      ..sureEkle(65)
      ..sureSiniriAyarla(1);
    expect(d.sureDoldu, isTrue);
    await Future<void>.delayed(Duration.zero);
    final y = Durum(await SharedPreferences.getInstance(), saat: () => DateTime(2027, 1, 6));
    expect(y.profil!.ad, 'Ela');
    expect(y.profil!.tur, KarakterTuru.tavsan);
    expect(y.konu(adaBul('3-carpma')).seviye, 2);
    expect(y.profil!.saniyeler['2027-01-05'], 65);
    expect(y.sureDoldu, isFalse, reason: 'yeni gün');
    final b = await kur({'matematik_macerasi_v1': '{bozuk'});
    expect(b.profiller, isEmpty);
  });

  test('eski kayıttaki ek- anahtarları ayrı alana taşınır, oynanan gün sayılmaz', () async {
    final d = await kur();
    d.profilEkle('Ela', 1, KarakterTuru.kedi);
    final p = d.profil!.toJson()..['saniyeler'] = {'2027-01-04': 60, 'ek-2027-01-03': 100, '2027-01-05': 1000, 'ek-2027-01-05': 900};
    final y = await kur({'matematik_macerasi_v1': jsonEncode({'profiller': [p], 'secili': 'p1', 'sureSiniri': 15})});
    expect(y.profil!.saniyeler, {'2027-01-04': 60, '2027-01-05': 1000});
    expect(y.bugunEkSaniye, 900);
    expect(y.sureDoldu, isFalse);
    y.sureEkle(800);
    expect(y.sureDoldu, isTrue);
    expect(Profil.fromJson(y.profil!.toJson()).ekSaniye, 900);
  });
}
