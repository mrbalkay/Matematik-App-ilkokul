// Uygulama ile sunucunun (../sunucu) aynı adları kullandığını denetler: biri değişip öteki unutulursa kayıtlar sessizce reddedilirdi.

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:matematik/cekirdek/hesap.dart';
import 'package:matematik/cekirdek/mufredat.dart';
import 'package:matematik/karakterler/karakter.dart';

String oku(String yol) => File(yol).readAsStringSync();

/// PHP sabit dizisinin anahtarları: public const AD = ['x' => …];
Set<String> anahtarlar(String php, String ad) => {for (final m in RegExp("'([^']+)' =>").allMatches(RegExp('const $ad = \\[(.*?)\\];', dotAll: true).firstMatch(php)![1]!)) m[1]!};

void main() {
  test('sunucu bütün oyunları, konuları ve karakterleri tanır', () {
    final php = oku('../sunucu/src/Hizmet/Mufredat.php');
    expect(anahtarlar(php, 'OYUNLAR'), {for (final o in OyunTuru.values) o.name});
    expect(anahtarlar(php, 'KONULAR'), {for (final k in Konu.values) k.name});
    expect(anahtarlar(php, 'KARAKTERLER'), {for (final k in KarakterTuru.values) k.name});
  });

  test('ada kimlikleri sunucunun beklediği biçimdedir', () {
    for (final a in dunyalar.expand((d) => d.adalar)) {
      expect(a.id, '${a.sinif}-${a.konu.name}');
    }
  });

  test('onaylanan metin sürümü yayındaki gizlilik metniyle aynıdır', () {
    expect(oku('../sunucu/src/Site/Sayfalar/gizlilik.php'), contains('Metin sürümü: $onayMetniSurumu<'));
  });

  test('uygulamadaki her hatırlatma metni panelde de vardır', () {
    Map<String, String> metinler(String yol) => {for (final k in (jsonDecode(oku(yol)) as List).cast<Map<String, dynamic>>()) k['kod'] as String: '${k['baslik']}|${k['metin']}|${k['dilim']}'};
    final panel = metinler('../sunucu/database/bildirimler.json');
    metinler('assets/bildirimler.json').forEach((kod, metin) => expect(panel[kod], metin, reason: kod));
  });
}
