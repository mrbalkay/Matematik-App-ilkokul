// Elif Öğretmen'in kayıtları: assets/konusma/elif.bin (art arda MP3 parçaları) ve elif.json (parça -> [yer, boy]).
// Parçalar sabit hızlı ve bağımsız karelerden oluştuğu için uç uca eklenince tek bir kayıt olur.

import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/services.dart';

import 'konusma.dart';

class KonusmaPaketi {
  KonusmaPaketi(this._ses, this._yerler);
  final ByteData _ses;
  final Map<String, (int, int)> _yerler;

  static const _kok = 'assets/konusma/elif';

  /// 48 kbit/sn sabit hız, 24 kHz: 24 ms süren 144 baytlık kareler
  static const kareBayt = 144, kareMs = 24;
  static Duration sure(int bayt) => Duration(milliseconds: bayt ~/ kareBayt * kareMs);

  static const _cumleArasiKare = 11;

  static Future<KonusmaPaketi> yukle() async {
    final j = jsonDecode(await rootBundle.loadString('$_kok.json', cache: false)) as Map<String, dynamic>;
    return KonusmaPaketi(await rootBundle.load('$_kok.bin'), {
      for (final e in j.entries) e.key: ((e.value as List)[0] as int, (e.value as List)[1] as int),
    });
  }

  bool varMi(String parca) => _yerler.containsKey(parca);

  Uint8List _al(String parca) {
    final (yer, boy) = _yerler[parca]!;
    return _ses.buffer.asUint8List(_ses.offsetInBytes + yer, boy);
  }

  /// Metnin kaydı; hiçbir cümlesi kayıtlı değilse null
  Uint8List? birlestir(String metin) {
    final plan = konusmaPlani(metin, varMi);
    if (plan.isEmpty) return null;
    final b = BytesBuilder(copy: false), es = Uint8List.sublistView(_al(sessizlik), 0, _cumleArasiKare * kareBayt);
    for (final (i, c) in plan.indexed) {
      if (i > 0) b.add(es);
      c.map(_al).forEach(b.add);
    }
    return b.takeBytes();
  }
}
