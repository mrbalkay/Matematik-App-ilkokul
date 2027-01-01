// Sunucu, bildirim sistemi ve gizli kasa için sahteler. Testler gerçek ağa ve telefona çıkmaz.

import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:matematik/cekirdek/bildirim_katmani.dart';
import 'package:matematik/cekirdek/bildirim_plan.dart';
import 'package:matematik/cekirdek/bildirimler.dart';
import 'package:matematik/cekirdek/durum.dart';
import 'package:matematik/cekirdek/hesap.dart';
import 'package:matematik/cekirdek/kullanim.dart';
import 'package:matematik/cekirdek/sunucu.dart';
import 'package:matematik/cekirdek/yasam.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/timezone.dart' as tz;

class SahteKatman implements BildirimKatmani {
  bool izin = false, izinVerilecek = true, ayarAcildi = false;
  int sorulan = 0, temizlenen = 0, kurulan = 0;
  String dilim = 'Europe/Istanbul';
  String? acanYuk;
  final bekleyen = <int, (PlanliBildirim, tz.TZDateTime)>{};
  late ValueChanged<String> dokun;

  @override
  bool destekli = true;
  @override
  Future<String?> hazirla(ValueChanged<String> dokunuldu) async {
    dokun = dokunuldu;
    return acanYuk;
  }

  @override
  Future<bool> izinli() async => izin;
  @override
  Future<bool> izinIste() async {
    sorulan++;
    return izin = izinVerilecek;
  }

  @override
  Future<void> ayarlariAc() async => ayarAcildi = true;
  @override
  Future<String> saatDilimi() async => dilim;
  @override
  Future<Set<int>> bekleyenler() async => bekleyen.keys.toSet();
  @override
  Future<void> kur(PlanliBildirim b, tz.TZDateTime zaman) async {
    kurulan++;
    bekleyen[b.id] = (b, zaman);
  }

  @override
  Future<void> iptal(int id) async => bekleyen.remove(id);
  @override
  Future<void> gosterilenleriTemizle() async => temizlenen++;
}

class SahteKasa implements GizliKasa {
  final veri = <String, String>{};
  bool bozuk = false;
  @override
  Future<String?> oku(String anahtar) async => bozuk ? throw StateError('kasa açılamadı') : veri[anahtar];
  @override
  Future<void> yaz(String anahtar, String? deger) async => deger == null ? veri.remove(anahtar) : veri[anahtar] = deger;
}

const sahteCihaz = CihazBilgisi(platform: 'android', surum: '0.2.0+2', isletim: '14', modelTuru: 'telefon');

/// Sözleşmedeki davranışın bellekteki karşılığı
class SahteSunucu {
  bool cevrimdisi = false;

  /// true dönen istek işlenir ama yanıtı telefona ulaşmaz
  bool Function(http.Request)? yanitKaybi;

  /// İstek bekletilir; testte sırayı belirlemek için
  Future<void>? Function(http.Request)? beklet;

  /// Sıradaki isteklere verilecek hazır yanıtlar
  final zorla = <http.Response>[];
  final istekler = <http.Request>[];
  final kurulumlar = <String, String>{};
  final olaylar = <String, Map<String, dynamic>>{};
  final uyeler = <String, String>{};
  final oturumlar = <String, String>{};
  final yedekler = <String, (int, Object?)>{};
  bool dogrulandi = false;
  String? proBitis;
  Map<String, dynamic> ayar = {
    'bildirimler': {'etkin': true, 'kaliplar': <Object>[]},
    'duyuru': null,
    'en_dusuk_surum': null,
  };
  int _no = 0;

  late final http.Client istemci = MockClient(_yanit);

  Iterable<http.Request> yol(String y) => istekler.where((i) => i.url.path == '/api/v1$y');

  http.Response _ok(Map<String, dynamic> j, [Map<String, String> b = const {}]) => http.Response.bytes(utf8.encode(jsonEncode({'ok': true, ...j})), 200, headers: {'content-type': 'application/json', ...b});
  static http.Response hata(int durum, String kod, String mesaj, [Map<String, dynamic> ek = const {}, Map<String, String> b = const {}]) =>
      http.Response.bytes(utf8.encode(jsonEncode({'ok': false, 'hata': {'kod': kod, 'mesaj': mesaj}, ...ek})), durum, headers: b);

  Map<String, dynamic> _uye(String e) => {'eposta': e, 'dogrulandi': dogrulandi, 'plan': proBitis == null ? 'ucretsiz' : 'pro', 'pro_bitis': proBitis};
  Map<String, dynamic> _yedek(String e) => {'surum': yedekler[e]?.$1 ?? 0, 'veri': yedekler[e]?.$2};

  Future<http.Response> _yanit(http.Request i) async {
    final y = await _isle(i);
    await beklet?.call(i);
    if (yanitKaybi?.call(i) ?? false) throw http.ClientException('bağlantı koptu');
    return y;
  }

  Future<http.Response> _isle(http.Request i) async {
    if (cevrimdisi) throw http.ClientException('ağ yok');
    istekler.add(i);
    if (zorla.isNotEmpty) return zorla.removeAt(0);
    final yol = i.url.path.replaceFirst('/api/v1', ''), g = i.body.isEmpty ? const <String, dynamic>{} : jsonDecode(i.body) as Map<String, dynamic>;
    final jeton = i.headers['Authorization']?.replaceFirst('Bearer ', '');
    final eposta = oturumlar[jeton];
    http.Response ac(String e) {
      final j = 'uye-jetonu-${++_no}';
      oturumlar[j] = e;
      return _ok({'jeton': j, 'uye': _uye(e)});
    }

    switch ('${i.method} $yol') {
      case 'POST /kurulum':
        final no = g['kurulum'] as String;
        if (kurulumlar.containsKey(no)) return kurulumlar[no] == jeton ? _ok({'jeton': jeton}) : hata(409, 'kurulum_var', 'var');
        return _ok({'jeton': kurulumlar[no] = 'kurulum-jetonu-${++_no}'});
      case 'DELETE /kurulum':
        kurulumlar.removeWhere((_, j) => j == jeton);
        return _ok({});
      case 'POST /olay':
        if (!kurulumlar.containsValue(jeton)) return hata(401, 'kurulum_gecersiz', 'x');
        for (final o in g['olaylar'] as List) {
          olaylar[(o as Map)['no'] as String] = {...o.cast<String, dynamic>(), 'uye': oturumlar.containsKey(i.headers['X-Uye'])};
        }
        return _ok({'kabul': (g['olaylar'] as List).length});
      case 'GET /ayar':
        final etag = '"${ayar.toString().hashCode}"';
        return i.headers['If-None-Match'] == etag ? http.Response('', 304) : _ok(ayar, {'etag': etag});
      case 'POST /uye/kayit':
        final e = g['eposta'] as String;
        if (uyeler.containsKey(e)) return hata(409, 'eposta_kullanimda', 'Bu e-posta adresiyle bir hesap var.');
        uyeler[e] = g['sifre'] as String;
        return ac(e);
      case 'POST /uye/giris':
        return uyeler[g['eposta']] == g['sifre'] ? ac(g['eposta'] as String) : hata(401, 'giris_hatali', 'E-posta adresi ya da şifre hatalı.');
      case 'POST /uye/sifre-unuttum':
        return _ok({});
    }
    if (eposta == null) return hata(401, 'yetkisiz', 'Oturum açmanız gerekiyor.');
    switch ('${i.method} $yol') {
      case 'POST /uye/cikis':
        oturumlar.remove(jeton);
        return _ok({});
      case 'GET /uye':
        return _ok({'uye': _uye(eposta)});
      case 'DELETE /uye':
        if (uyeler[eposta] != g['sifre']) return hata(403, 'sifre_hatali', 'Şifre hatalı.');
        uyeler.remove(eposta);
        yedekler.remove(eposta);
        oturumlar.removeWhere((_, e) => e == eposta);
        return _ok({});
      case 'POST /uye/sifre':
        if (uyeler[eposta] != g['eski']) return hata(403, 'sifre_hatali', 'Şifre hatalı.');
        uyeler[eposta] = g['yeni'] as String;
        return _ok({});
      case 'POST /uye/dogrulama':
        return _ok({});
      case 'POST /uye/kod':
        if (g['kod'] != 'MMAB-2345') return hata(404, 'kod_gecersiz', 'Bu kod geçerli değil ya da süresi dolmuş.');
        proBitis = '2027-02-04T10:00:00Z';
        return _ok({'gun': 30, 'uye': _uye(eposta)});
      case 'GET /yedek':
        return _ok(_yedek(eposta));
      case 'PUT /yedek':
        if (g['surum'] != (yedekler[eposta]?.$1 ?? 0)) return hata(409, 'yedek_cakismasi', 'Yedek başka bir cihazda değişmiş.', _yedek(eposta));
        yedekler[eposta] = ((g['surum'] as int) + 1, g['veri']);
        return _ok({'surum': yedekler[eposta]!.$1});
    }
    return hata(404, 'bulunamadi', 'yok');
  }
}

/// Bütün hizmetler sahtelerle; saat [an] ile ilerletilir
class Duzenek {
  Duzenek._(this.kayit, this.an);
  final SharedPreferences kayit;
  DateTime an;
  final sunucu = SahteSunucu();
  final katman = SahteKatman();
  final kasa = SahteKasa();
  late Durum durum;
  late Kullanim kullanim;
  late Hesap hesap;
  late Bildirimler bildirimler;
  late Yasam yasam;

  static Future<Duzenek> kur({Map<String, Object> ilk = const {}, DateTime? an}) async {
    SharedPreferences.setMockInitialValues(ilk);
    return Duzenek._(await SharedPreferences.getInstance(), an ?? DateTime(2027, 1, 5, 10))..yeniden();
  }

  /// Uygulama kapatılıp açılmış gibi: nesneler kayıttan yeniden kurulur
  void yeniden() {
    DateTime saat() => an;
    durum = Durum(kayit, saat: saat);
    final s = Sunucu(istemci: sunucu.istemci);
    kullanim = Kullanim(kayit, s, cihaz: sahteCihaz, saat: saat);
    hesap = Hesap(kayit, s, durum, kasa: kasa, saat: saat);
    bildirimler = Bildirimler(kayit, durum, katman, saat: saat, uzak: () => kullanim.uzak);
    kullanim.uyeJetonu = () => hesap.jeton;
    hesap
      ..oturumBitti = kullanim.uyelikBitti
      ..kurulumJetonu = () => kullanim.kurulumJetonu;
    yasam = Yasam(durum: durum, kullanim: kullanim, hesap: hesap, bildirimler: bildirimler, sunucu: s, saat: saat);
  }
}
