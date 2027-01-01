// maths.balkay.net ile konuşan tek yer. Yalnızca HTTPS; yanıt gelmezse çağıran sessizce yoluna devam eder.

import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

/// Başka sunucuyla denemek için: --dart-define=SUNUCU=https://...
const sunucuAdresi = String.fromEnvironment('SUNUCU', defaultValue: 'https://maths.balkay.net');

class SunucuHatasi implements Exception {
  const SunucuHatasi(this.kod, this.mesaj, {this.durum = 0, this.govde = const {}, this.bekle});

  /// "ag": sunucuya ulaşılamadı
  final String kod;

  /// Ebeveyne gösterilebilir
  final String mesaj;
  final int durum;
  final Map<String, dynamic> govde;

  /// Retry-After
  final Duration? bekle;

  bool get agHatasi => durum == 0;
  bool get yetkisiz => durum == 401;

  @override
  String toString() => 'SunucuHatasi($durum $kod)';
}

typedef Yanit = ({int durum, Map<String, dynamic> govde, Map<String, String> basliklar});

class Sunucu {
  Sunucu({http.Client? istemci, String adres = sunucuAdresi, this.sure = const Duration(seconds: 15)})
      : _istemci = istemci ?? http.Client(),
        _kok = Uri.parse(adres) {
    // Düz HTTP yalnızca geliştirme makinesindeki deneme sunucusu içindir
    if (_kok.scheme != 'https' && !const {'localhost', '127.0.0.1', '10.0.2.2'}.contains(_kok.host)) throw ArgumentError('Sunucu adresi https olmalı: $adres');
  }

  final http.Client _istemci;
  final Uri _kok;
  final Duration sure;

  Uri sayfa(String yol) => _kok.replace(path: yol);

  /// 2xx ve 304 dışındaki her yanıt [SunucuHatasi] olur
  Future<Yanit> iste(String yontem, String yol, {Map<String, dynamic>? govde, String? jeton, Map<String, String> basliklar = const {}}) async {
    final http.Response y;
    try {
      // Yönlendirme izlenmez: jeton başka bir adrese gitmesin
      final i = http.Request(yontem, _kok.replace(path: '/api/v1$yol'))..followRedirects = false;
      i.headers.addAll({'Accept': 'application/json', if (jeton != null) 'Authorization': 'Bearer $jeton', ...basliklar});
      if (govde != null) {
        i.headers['Content-Type'] = 'application/json; charset=utf-8';
        i.bodyBytes = utf8.encode(jsonEncode(govde));
      }
      y = await Future(() async => http.Response.fromStream(await _istemci.send(i))).timeout(sure);
    } catch (_) {
      throw const SunucuHatasi('ag', 'Sunucuya ulaşılamadı. İnternet bağlantısını kontrol edip yeniden deneyin.');
    }
    Map<String, dynamic> j = const {};
    try {
      if (y.bodyBytes.isNotEmpty) j = (jsonDecode(utf8.decode(y.bodyBytes)) as Map).cast<String, dynamic>();
    } catch (_) {
      // Otel girişi ya da vekil sunucu sayfası: bizim sunucumuz değildir
      if (y.statusCode < 300) throw const SunucuHatasi('ag', 'Sunucudan beklenmeyen bir yanıt geldi. Başka bir ağ deneyin.');
    }
    if (y.statusCode == 304 || (y.statusCode >= 200 && y.statusCode < 300 && j['ok'] == true)) return (durum: y.statusCode, govde: j, basliklar: y.headers);
    final hata = j['hata'] is Map ? j['hata'] as Map : const {};
    final mesaj = hata['mesaj'] is String ? hata['mesaj'] as String : '';
    throw SunucuHatasi(
      hata['kod'] is String ? hata['kod'] as String : 'http_${y.statusCode}',
      mesaj.isNotEmpty && mesaj.length <= 240
          ? mesaj
          : switch (y.statusCode) { 429 => 'Çok sık denediniz. Biraz bekleyip yeniden deneyin.', >= 500 => 'Sunucuda geçici bir sorun var. Biraz sonra yeniden deneyin.', _ => 'İşlem tamamlanamadı (${y.statusCode}).' },
      durum: y.statusCode,
      govde: j,
      bekle: switch (int.tryParse(y.headers['retry-after'] ?? '')) { final s? when s > 0 => Duration(seconds: s), _ => null },
    );
  }

  void kapat() => _istemci.close();
}
