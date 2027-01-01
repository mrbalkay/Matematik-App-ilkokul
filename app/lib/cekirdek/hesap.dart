// Ebeveyn hesabı ve ilerleme yedeği. Hesap isteğe bağlıdır; oyunlar hesapsız ve internetsiz aynen çalışır.

import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'durum.dart';
import 'sunucu.dart';

/// Onaylanan aydınlatma ve koşul metninin sürümü
const onayMetniSurumu = '2027-01-01';

/// Oturum jetonunun durduğu yer: iOS anahtar zinciri, Android Keystore
abstract class GizliKasa {
  Future<String?> oku(String anahtar);
  Future<void> yaz(String anahtar, String? deger);
}

class CihazKasasi implements GizliKasa {
  const CihazKasasi();
  static const _kasa = FlutterSecureStorage(iOptions: IOSOptions(accessibility: KeychainAccessibility.first_unlock_this_device));

  @override
  Future<String?> oku(String anahtar) => _kasa.read(key: anahtar);
  @override
  Future<void> yaz(String anahtar, String? deger) => deger == null ? _kasa.delete(key: anahtar) : _kasa.write(key: anahtar, value: deger);
}

class Uye {
  const Uye({required this.eposta, required this.dogrulandi, this.pro = false, this.proBitis});
  final String eposta;
  final bool dogrulandi, pro;

  /// Pro ve null: süresiz
  final DateTime? proBitis;

  factory Uye.fromJson(Map<String, dynamic> j) => Uye(
        eposta: j['eposta'] as String,
        dogrulandi: j['dogrulandi'] == true || j['dogrulandi'] == 1,
        pro: j['plan'] == 'pro',
        proBitis: _zaman(j['pro_bitis']),
      );

  Map<String, dynamic> toJson() => {'eposta': eposta, 'dogrulandi': dogrulandi, 'plan': pro ? 'pro' : 'ucretsiz', 'pro_bitis': proBitis?.toIso8601String()};

  /// Dilim yazmıyorsa UTC sayılır
  static DateTime? _zaman(Object? s) {
    if (s is! String || s.isEmpty) return null;
    final t = DateTime.tryParse(s);
    return t == null ? null : (t.isUtc ? t : DateTime.utc(t.year, t.month, t.day, t.hour, t.minute, t.second));
  }
}

/// Sunucudaki yedek
class Yedek {
  const Yedek(this.surum, this.veri);
  final int surum;
  final Map<String, dynamic> veri;

  /// {surum, veri} doğrudan ya da "yedek" alanının içinde gelebilir
  static Yedek? coz(Map<String, dynamic> j) {
    final y = j['yedek'] is Map ? j['yedek'] as Map : j;
    return y['surum'] is int && y['veri'] is Map && (y['veri'] as Map).isNotEmpty ? Yedek(y['surum'] as int, (y['veri'] as Map).cast<String, dynamic>()) : null;
  }
}

class Hesap extends ChangeNotifier {
  Hesap(this._kayit, this._sunucu, this._durum, {this.kasa = const CihazKasasi(), DateTime Function()? saat}) : _saat = saat ?? DateTime.now {
    try {
      final j = jsonDecode(_kayit.getString(_anahtar) ?? '{}') as Map;
      _yedekSurum = j['surum'] as int? ?? 0;
      otomatikYedek = j['otomatik'] as bool? ?? false;
      sonYedek = DateTime.tryParse(j['son'] as String? ?? '');
      _ozet = j['ozet'] as String?;
    } catch (_) {}
  }

  static const _anahtar = 'hesap_v1', _kasaAnahtari = 'uye_oturumu', _kurulduAnahtari = 'hesap_kuruldu';
  final SharedPreferences _kayit;
  final Sunucu _sunucu;
  final Durum _durum;
  final GizliKasa kasa;
  final DateTime Function() _saat;

  Uye? uye;
  String? _jeton;
  String? get jeton => _jeton;
  bool get acik => _jeton != null && uye != null;

  /// Oturum sunucuda sona erdiyse ebeveyne bir kez söylenir
  bool oturumDustu = false;

  int _yedekSurum = 0;
  bool otomatikYedek = false;
  DateTime? sonYedek;
  String? _ozet;

  /// Sunucuda bu cihazın bilmediği bir yedek var: hangisinin kalacağını ebeveyn seçer
  Yedek? cakisma;

  /// Oturum kapanmadan hemen önce (bekleyen kullanım kayıtları için)
  void Function({bool silindi})? oturumBitti;

  /// Kullanım bilgisi açıksa kurulum jetonu; girişte gönderilir, kurulum üyeye bağlanır
  String? Function() kurulumJetonu = () => null;

  Future<void> yukle() async {
    try {
      // iOS anahtar zinciri uygulama silinince de kalır: yeni kurulumda eski oturum açılmasın
      if (_kayit.getBool(_kurulduAnahtari) != true) {
        await kasa.yaz(_kasaAnahtari, null);
        await _kayit.setBool(_kurulduAnahtari, true);
        return;
      }
      final ham = await kasa.oku(_kasaAnahtari);
      if (ham == null || _jeton != null) return;
      final j = (jsonDecode(ham) as Map).cast<String, dynamic>();
      uye = Uye.fromJson((j['uye'] as Map).cast<String, dynamic>());
      _jeton = j['jeton'] as String;
      notifyListeners();
    } catch (e) {
      debugPrint('Oturum okunamadı: ${e.runtimeType}');
    }
  }

  Future<void> _sakla() async {
    try {
      await kasa.yaz(_kasaAnahtari, _jeton == null ? null : jsonEncode({'jeton': _jeton, 'uye': uye!.toJson()}));
    } catch (e) {
      // Yazılamazsa oturum bu açılışta geçerlidir, sonrakinde yeniden girilir
      debugPrint('Oturum saklanamadı: ${e.runtimeType}');
    }
  }

  void _yedekBilgisiYaz() => unawaited(_kayit.setString(_anahtar, jsonEncode({'surum': _yedekSurum, 'otomatik': otomatikYedek, 'son': sonYedek?.toIso8601String(), 'ozet': _ozet})));

  void _uyeAyarla(Map<String, dynamic> j) {
    final ham = j['uye'] is Map ? j['uye'] as Map : j;
    if (ham['eposta'] is! String) return;
    uye = Uye.fromJson(ham.cast<String, dynamic>());
    _durum.proAyarla(uye!.pro, uye!.proBitis);
  }

  /// Üye oturumuyla istek; oturum düşmüşse cihazda da kapatılır
  Future<Yanit> _iste(String yontem, String yol, {Map<String, dynamic>? govde}) async {
    final kullanilan = _jeton;
    try {
      return await _sunucu.iste(yontem, yol, govde: govde, jeton: kullanilan);
    } on SunucuHatasi catch (h) {
      // Yanlış şifre de 401 dönebilir: şifre gönderilen isteklerde oturum kapatılmaz
      if (h.yetkisiz && !(govde?.containsKey('sifre') ?? false) && !(govde?.containsKey('eski') ?? false) && kullanilan == _jeton) {
        oturumDustu = true;
        await _kapat();
      }
      rethrow;
    }
  }

  Future<void> _ac(String yol, Map<String, dynamic> govde) async {
    final y = await _sunucu.iste('POST', yol, govde: govde, jeton: kurulumJetonu());
    final j = y.govde['jeton'];
    if (j is! String || j.isEmpty || y.govde['uye'] is! Map) throw const SunucuHatasi('yanit', 'Sunucudan eksik yanıt geldi. Biraz sonra yeniden deneyin.');
    _jeton = j;
    oturumDustu = false;
    _uyeAyarla(y.govde);
    _yedekSifirla();
    await _sakla();
    notifyListeners();
    await yedekDenetle();
  }

  Future<void> kayitOl(String eposta, String sifre) => _ac('/uye/kayit', {'eposta': eposta.trim(), 'sifre': sifre, 'onay': true, 'metin_surumu': onayMetniSurumu});
  Future<void> girisYap(String eposta, String sifre) => _ac('/uye/giris', {'eposta': eposta.trim(), 'sifre': sifre});
  Future<void> sifreUnuttum(String eposta) => _sunucu.iste('POST', '/uye/sifre-unuttum', govde: {'eposta': eposta.trim()});

  Future<void> dogrulamaGonder() => _iste('POST', '/uye/dogrulama', govde: const {});

  Future<void> sifreDegistir(String eski, String yeni) async {
    final y = await _iste('POST', '/uye/sifre', govde: {'eski': eski, 'yeni': yeni});
    // Sunucu öteki oturumları kapatıp bu cihaza yeni jeton verebilir
    if (y.govde['jeton'] case final String j when j.isNotEmpty) {
      _jeton = j;
      await _sakla();
    }
  }

  /// Sunucuya ulaşılamasa da bu cihazda oturum kapanır
  Future<void> cikisYap() async {
    final j = _jeton;
    await _kapat();
    try {
      await _sunucu.iste('POST', '/uye/cikis', jeton: j, govde: const {});
    } on SunucuHatasi catch (_) {}
  }

  Future<void> sil(String sifre) async {
    await _iste('DELETE', '/uye', govde: {'sifre': sifre});
    await _kapat(silindi: true);
  }

  void _yedekSifirla() {
    _yedekSurum = 0;
    otomatikYedek = false;
    sonYedek = null;
    _ozet = null;
    cakisma = null;
    _yedekBilgisiYaz();
  }

  Future<void> _kapat({bool silindi = false}) async {
    oturumBitti?.call(silindi: silindi);
    _jeton = null;
    uye = null;
    _durum.proAyarla(false, null);
    _yedekSifirla();
    await _sakla();
    notifyListeners();
  }

  /// Doğrulama ve Pro durumunu tazeler
  Future<void> yenile() async {
    if (!acik) return;
    _uyeAyarla((await _iste('GET', '/uye')).govde);
    await _sakla();
    notifyListeners();
  }

  Future<void> kodGir(String kod) async {
    final y = await _iste('POST', '/uye/kod', govde: {'kod': kod.trim().toUpperCase()});
    if (y.govde['uye'] is! Map) return yenile();
    _uyeAyarla(y.govde);
    await _sakla();
    notifyListeners();
  }

  // --- Yedek
  Future<Yedek?> _yedekAl() async {
    try {
      return Yedek.coz((await _iste('GET', '/yedek')).govde);
    } on SunucuHatasi catch (h) {
      if (h.durum == 404) return null;
      rethrow;
    }
  }

  /// Girişten sonra: sunucuda yedek varsa ebeveyne sorulur. Ulaşılamazsa sonraki yedeklemede yakalanır.
  Future<void> yedekDenetle() async {
    try {
      final y = await _yedekAl();
      cakisma = y != null && y.surum != _yedekSurum ? y : null;
      notifyListeners();
    } on SunucuHatasi catch (h) {
      debugPrint('Yedek denetlenemedi: $h');
    }
  }

  /// Bu cihazdakini sunucuya yazar. Sunucudaki başka cihazdan yenilenmişse üstüne yazmaz: false döner, [cakisma] dolar.
  Future<bool> yedekle() => _yukle(_yedekSurum);

  /// Ebeveyn bu cihazdakini seçti
  Future<bool> uzerineYaz() => _yukle(cakisma?.surum ?? _yedekSurum);

  Future<bool> _yukle(int temel) async {
    final veri = _durum.disaAktar(), ozet = jsonEncode(veri);
    try {
      final y = await _iste('PUT', '/yedek', govde: {'surum': temel, 'veri': veri});
      final s = y.govde['surum'] ?? (y.govde['yedek'] is Map ? (y.govde['yedek'] as Map)['surum'] : null);
      _yedeklendi(s is int ? s : temel + 1, ozet);
      return true;
    } on SunucuHatasi catch (h) {
      if (h.durum != 409) rethrow;
      cakisma = Yedek.coz(h.govde) ?? await _yedekAl();
      notifyListeners();
      return false;
    }
  }

  void _yedeklendi(int surum, String ozet) {
    _yedekSurum = surum;
    _ozet = ozet;
    sonYedek = _saat();
    otomatikYedek = true;
    cakisma = null;
    _yedekBilgisiYaz();
    notifyListeners();
  }

  /// Ebeveyn yedektekini seçti: bu cihazdaki profillerin yerine geçer. Yedek okunamıyorsa false, hiçbir şey değişmez.
  Future<bool> yedektenGetir() async {
    final y = cakisma ?? await _yedekAl();
    if (y == null || !_durum.iceAktar(y.veri)) return false;
    _yedeklendi(y.surum, jsonEncode(_durum.disaAktar()));
    return true;
  }

  void otomatikAyarla(bool v) {
    otomatikYedek = v;
    _yedekBilgisiYaz();
    notifyListeners();
  }

  /// Uygulama kapanırken, açıksa ve değişiklik varsa
  Future<void> kendiligindenYedekle() async {
    if (!acik || !otomatikYedek || cakisma != null || jsonEncode(_durum.disaAktar()) == _ozet) return;
    try {
      await yedekle();
    } on SunucuHatasi catch (h) {
      debugPrint('Yedeklenemedi: $h');
    }
  }
}
