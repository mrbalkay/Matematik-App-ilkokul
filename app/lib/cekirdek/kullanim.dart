// Kullanım bilgisi: açılış, oyun ve ekran kayıtları. İnternet yokken telefonda birikir, sonra topluca gider.
// Çocuğun takma adı, cihaz ya da reklam kimliği hiçbir zaman yazılmaz. Ebeveyn kapatabilir.

import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'sunucu.dart';

/// Cihazdan sunucuya giden tek cihaz bilgisi
class CihazBilgisi {
  const CihazBilgisi({required this.platform, required this.surum, required this.isletim, required this.modelTuru});
  final String platform, surum;

  /// Yalnızca ana sürüm: "17"
  final String isletim;
  final String modelTuru;
}

/// GET /ayar yanıtı
class UzakAyar {
  const UzakAyar({this.bildirimAcik = true, this.kaliplar = const [], this.duyuru, this.enDusukSurum});
  final bool bildirimAcik;
  final List<dynamic> kaliplar;
  final ({String baslik, String metin})? duyuru;
  final String? enDusukSurum;

  factory UzakAyar.coz(Map<String, dynamic> j) {
    final b = j['bildirimler'] is Map ? j['bildirimler'] as Map : const {}, d = j['duyuru'];
    return UzakAyar(
      bildirimAcik: b['etkin'] != false,
      kaliplar: b['kaliplar'] is List ? b['kaliplar'] as List : const [],
      duyuru: d is Map && d['baslik'] is String && d['metin'] is String ? (baslik: d['baslik'] as String, metin: d['metin'] as String) : null,
      enDusukSurum: j['en_dusuk_surum'] is String ? j['en_dusuk_surum'] as String : null,
    );
  }
}

/// "0.2.0+5" ile "0.3.0" karşılaştırılır
bool surumEski(String bu, String enDusuk) {
  List<int> ayir(String s) => [for (final p in s.split('+').first.split('.')) int.tryParse(p) ?? 0];
  final a = ayir(bu), b = ayir(enDusuk);
  for (var i = 0; i < 3; i++) {
    final x = i < a.length ? a[i] : 0, y = i < b.length ? b[i] : 0;
    if (x != y) return x < y;
  }
  return false;
}

String yeniUuid([Random? r]) {
  final g = r ?? Random.secure(), b = [for (var i = 0; i < 16; i++) g.nextInt(256)];
  b[6] = b[6] & 0x0f | 0x40;
  b[8] = b[8] & 0x3f | 0x80;
  final h = [for (final x in b) x.toRadixString(16).padLeft(2, '0')].join();
  return '${h.substring(0, 8)}-${h.substring(8, 12)}-${h.substring(12, 16)}-${h.substring(16, 20)}-${h.substring(20)}';
}

class Kullanim extends ChangeNotifier {
  Kullanim(this._kayit, this._sunucu, {required this.cihaz, DateTime Function()? saat}) : _saat = saat ?? DateTime.now {
    _yukle();
  }

  /// Oyunlar ve ekranlar buradan yazar. Testlerde ve kurulmadıysa boştur, yazılanlar yok sayılır.
  static Kullanim? etkin;
  static void olay(String tur, [Map<String, Object> veri = const {}]) => etkin?.yaz(tur, veri);

  static const enCokOlay = 2000, _paket = 100;
  static const _ayarAnahtari = 'kullanim_v1', _kuyrukAnahtari = 'kullanim_kuyruk_v1', _uzakAnahtari = 'uzak_ayar_v1';

  final SharedPreferences _kayit;
  final Sunucu _sunucu;
  final CihazBilgisi cihaz;
  final DateTime Function() _saat;

  /// Oturum açıksa üyenin jetonu
  String? Function() uyeJetonu = () => null;

  bool _acik = true;
  bool get acik => _acik;
  String? _kurulum, _jeton, _bildirilenSurum;

  /// Sunucudan silinmesi istenen kurulumların jetonları. Sunucu sildiğini bildirene kadar saklanır ve yinelenir.
  final List<String> _silinecek = [];
  bool get silmeBekliyor => _silinecek.isNotEmpty;

  /// {no, tur, zaman, veri, uye}: uye olay anındaki durumdur, sunucuya X-Uye başlığıyla bildirilir
  final List<Map<String, dynamic>> _kuyruk = [];
  @visibleForTesting
  List<Map<String, dynamic>> get kuyruk => _kuyruk;
  @visibleForTesting
  String? get kurulum => _kurulum;

  UzakAyar uzak = const UzakAyar();
  String? _etag;
  DateTime? _uzakZaman;

  Timer? _yazma, _gonderme;
  Future<void>? _suren, _silme;
  int _basarisiz = 0;
  DateTime? _beklenen;
  bool _kapandi = false;

  void _yukle() {
    try {
      final j = jsonDecode(_kayit.getString(_ayarAnahtari) ?? '{}') as Map;
      _acik = j['acik'] as bool? ?? true;
      _kurulum = j['kurulum'] as String?;
      _jeton = j['jeton'] as String?;
      _bildirilenSurum = j['surum'] as String?;
      _silinecek.addAll([...?(j['silinecek'] as List?)?.whereType<String>()]);
      for (final o in jsonDecode(_kayit.getString(_kuyrukAnahtari) ?? '[]') as List) {
        _kuyruk.add((o as Map).cast<String, dynamic>());
      }
    } catch (e) {
      debugPrint('Kullanım kaydı okunamadı: $e');
      _kuyruk.clear();
    }
    try {
      final j = jsonDecode(_kayit.getString(_uzakAnahtari) ?? '{}') as Map;
      if (j['govde'] is Map) {
        uzak = UzakAyar.coz((j['govde'] as Map).cast<String, dynamic>());
        _etag = j['etag'] as String?;
      }
    } catch (_) {}
  }

  void _ayarYaz() => unawaited(_kayit.setString(_ayarAnahtari, jsonEncode({'acik': _acik, 'kurulum': _kurulum, 'jeton': _jeton, 'surum': _bildirilenSurum, 'silinecek': _silinecek})));

  void _kuyrukYaz() {
    _yazma?.cancel();
    _yazma = null;
    unawaited(_kayit.setString(_kuyrukAnahtari, jsonEncode(_kuyruk)));
  }

  /// Açıksa kurulum jetonu: hesap açılırken gönderilir, kurulum hesaba hemen bağlanır
  String? get kurulumJetonu => _acik ? _jeton : null;

  /// Kapatılınca bekleyen kayıtlar ve kurulum numarası silinir, sunucudaki kayıtların da silinmesi istenir.
  /// Sunucuya ulaşılamazsa istek saklanır, sonraki açılışlarda yinelenir.
  void acikAyarla(bool v) {
    if (v == _acik) return;
    _acik = v;
    if (!v) {
      if (_jeton case final j?) _silinecek.add(j);
      _gonderme?.cancel();
      _gonderme = null;
      _kuyruk.clear();
      _kurulum = _jeton = _bildirilenSurum = null;
      _kuyrukYaz();
    }
    _ayarYaz();
    notifyListeners();
    unawaited(silmeleriGonder());
  }

  /// Bekleyen silme isteklerini yollar; kullanım bilgisi kapalıyken de çalışır
  Future<void> silmeleriGonder() => _silme ??= _silmeleriGonder().whenComplete(() => _silme = null);

  Future<void> _silmeleriGonder() async {
    while (_silinecek.isNotEmpty && !_kapandi) {
      final j = _silinecek.first;
      try {
        await _sunucu.iste('DELETE', '/kurulum', jeton: j);
      } on SunucuHatasi catch (h) {
        // 401: kurulum sunucuda zaten yok
        if (!h.yetkisiz) {
          debugPrint('Sunucudaki kayıtlar silinemedi, yinelenecek: $h');
          return;
        }
      }
      _silinecek.remove(j);
      _ayarYaz();
      if (!_kapandi) notifyListeners();
    }
  }

  void yaz(String tur, Map<String, Object> veri) {
    if (!_acik || _kapandi) return;
    _kuyruk.add({'no': yeniUuid(), 'tur': tur, 'zaman': _saat().toUtc().toIso8601String(), 'veri': veri, 'uye': uyeJetonu() != null});
    if (_kuyruk.length > enCokOlay) _kuyruk.removeRange(0, _kuyruk.length - enCokOlay);
    _yazma ??= Timer(const Duration(seconds: 2), _kuyrukYaz);
    _gonderme ??= Timer(const Duration(seconds: 20), () => unawaited(gonder()));
  }

  /// Oturum kapanınca: bekleyen kayıtlar sonradan girilen başka bir hesaba yazılmasın.
  /// Hesap silindiyse hesapla oynananlar hiç gönderilmez: sunucudaki eşleri de silinmiştir.
  void uyelikBitti({bool silindi = false}) {
    if (silindi) _kuyruk.removeWhere((o) => o['uye'] == true);
    for (final o in _kuyruk) {
      o['uye'] = false;
    }
    _kuyrukYaz();
  }

  /// Biriken kayıtları yollar. Hata çıkarsa kayıtlar durur, giderek uzayan aralıklarla yeniden denenir.
  Future<void> gonder() => _suren ??= _gonder().whenComplete(() => _suren = null);

  Future<void> _gonder() async {
    _gonderme?.cancel();
    _gonderme = null;
    if (!_acik || _kapandi) return;
    if (_yazma != null) _kuyrukYaz();
    if (_beklenen != null && _saat().isBefore(_beklenen!)) return;
    final sinir = _saat().toUtc().subtract(const Duration(days: 30)), once = _kuyruk.length;
    _kuyruk.removeWhere((o) => DateTime.tryParse('${o['zaman']}')?.isBefore(sinir) ?? true);
    if (_kuyruk.length != once) _kuyrukYaz();
    try {
      await _kurulumYap();
      while (_kuyruk.isNotEmpty && _acik && _jeton != null) {
        final uye = _kuyruk.first['uye'] == true;
        final paket = _kuyruk.takeWhile((o) => (o['uye'] == true) == uye).take(_paket).toList();
        await _paketYolla(paket, uye ? uyeJetonu() : null);
        final nolar = {for (final o in paket) o['no']};
        _kuyruk.removeWhere((o) => nolar.contains(o['no']));
        _kuyrukYaz();
      }
      _basarisiz = 0;
      _beklenen = null;
    } on SunucuHatasi catch (h) {
      debugPrint('Kullanım bilgisi gönderilemedi: $h');
      final s = h.bekle ?? Duration(seconds: min(6 * 3600, 30 * pow(2, _basarisiz++).toInt()));
      _beklenen = _saat().add(s);
    }
  }

  Future<void> _paketYolla(List<Map<String, dynamic>> paket, String? uye) async {
    final govde = {
      'olaylar': [
        for (final o in paket) {'no': o['no'], 'tur': o['tur'], 'zaman': o['zaman'], 'veri': o['veri']},
      ],
    };
    final jeton = _jeton;
    try {
      await _sunucu.iste('POST', '/olay', govde: govde, jeton: jeton, basliklar: {'X-Uye': ?uye});
    } on SunucuHatasi catch (h) {
      if (h.yetkisiz) {
        // Önce üye oturumu düşmüş olabilir; değilse kurulum jetonu geçersizdir ve yeni kurulum açılır
        // Yanıt beklenirken ebeveyn kapattıysa yeni kurulum açılmaz
        if (_jeton == null || _jeton != jeton) return;
        if (uye != null) return _paketYolla(paket, null);
        _kurulum = _jeton = null;
        _ayarYaz();
        await _kurulumYap();
        if (_jeton == null) return;
        await _sunucu.iste('POST', '/olay', govde: govde, jeton: _jeton);
        return;
      }
      // Sunucunun hiç kabul etmeyeceği paket kuyruğu sonsuza kadar tıkamasın
      if (h.durum == 400 || h.durum == 413 || h.durum == 422) return;
      rethrow;
    }
  }

  Future<void> _kurulumYap() async {
    if (_jeton != null && _bildirilenSurum == cihaz.surum) return;
    final eski = _jeton;
    for (var i = 0; i < 2 && _acik; i++) {
      final no = _kurulum ??= yeniUuid();
      _ayarYaz();
      try {
        final y = await _sunucu.iste('POST', '/kurulum', jeton: _jeton, govde: {'kurulum': no, 'platform': cihaz.platform, 'surum': cihaz.surum, 'dil': 'tr', 'isletim': cihaz.isletim, 'model_turu': cihaz.modelTuru});
        final j = y.govde['jeton'];
        // Yanıt beklenirken ebeveyn kapattıysa saklanmaz, sunucuda açılan kayıt da silinir
        if (_kurulum != no) {
          if (j is String && j.isNotEmpty && !_silinecek.contains(j)) {
            _silinecek.add(j);
            _ayarYaz();
            unawaited(silmeleriGonder());
          }
          return;
        }
        if (j is String && j.isNotEmpty) _jeton = j;
        _bildirilenSurum = cihaz.surum;
        _ayarYaz();
        return;
      } on SunucuHatasi catch (h) {
        // 409: yanıtı bize ulaşmamış bir kurulum. 401: jeton geçersiz. İkisinde de yeni numara alınır.
        if (_kurulum != no) return;
        if (i == 0 && (h.durum == 409 || h.yetkisiz)) {
          _kurulum = _jeton = null;
          continue;
        }
        // Sürüm bildirimi başarısız olsa da kayıtlar eski jetonla gider
        if (eski != null && _jeton != null && !h.agHatasi) return;
        rethrow;
      }
    }
  }

  /// Hatırlatma metinleri ve duyuru. Kişiye ya da kuruluma özel bilgi göndermez. Değiştiyse true.
  Future<bool> ayarCek({bool zorla = false}) async {
    if (!_acik || _kapandi) return false;
    final t = _uzakZaman;
    if (!zorla && t != null && _saat().difference(t) < const Duration(hours: 6)) return false;
    try {
      final y = await _sunucu.iste('GET', '/ayar', basliklar: {'If-None-Match': ?_etag});
      _uzakZaman = _saat();
      if (y.durum == 304) return false;
      uzak = UzakAyar.coz(y.govde);
      _etag = y.basliklar['etag'];
      unawaited(_kayit.setString(_uzakAnahtari, jsonEncode({'etag': _etag, 'govde': y.govde})));
      if (!_kapandi) notifyListeners();
      return true;
    } on SunucuHatasi catch (h) {
      debugPrint('Ayarlar alınamadı: $h');
      return false;
    }
  }

  @override
  void dispose() {
    _kapandi = true;
    _yazma?.cancel();
    _gonderme?.cancel();
    if (etkin == this) etkin = null;
    super.dispose();
  }
}
