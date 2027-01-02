// Uygulamanın açılıp kapanmasıyla yürüyen işler: kullanım kaydı, hatırlatma takvimi, yedek.
// Hiçbiri beklenmez; internet ya da sunucu yoksa oyun aynen sürer.

import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'bildirim_katmani.dart';
import 'bildirimler.dart';
import 'durum.dart';
import 'hesap.dart';
import 'kullanim.dart';
import 'sunucu.dart';
import 'uyelik.dart';

class Yasam {
  Yasam({required this.durum, required this.kullanim, required this.hesap, required this.bildirimler, required this.sunucu, Uyelik? uyelik, DateTime Function()? saat})
      : uyelik = uyelik ?? Uyelik(durum),
        _saat = saat ?? DateTime.now;

  final Durum durum;
  final Kullanim kullanim;
  final Hesap hesap;
  final Bildirimler bildirimler;
  final Sunucu sunucu;
  final Uyelik uyelik;
  final DateTime Function() _saat;

  /// Bu kadar kısa ayrılık yeni açılış sayılmaz
  static const _kisaAra = Duration(seconds: 60);

  AppLifecycleListener? _dinleyici;
  DateTime? _basladi, _ayrildi;
  Timer? _acilis;
  bool _kapandi = false;

  /// Arayüzün [Bildirimler], [Hesap] ve [Kullanim] nesnelerine ulaştığı yer
  List<SingleChildWidget> get saglayicilar => [
        ChangeNotifierProvider<Durum>.value(value: durum),
        ChangeNotifierProvider<Kullanim?>.value(value: kullanim),
        ChangeNotifierProvider<Hesap?>.value(value: hesap),
        ChangeNotifierProvider<Bildirimler?>.value(value: bildirimler),
        Provider<Sunucu?>.value(value: sunucu),
        ChangeNotifierProvider<Uyelik?>.value(value: uyelik),
      ];

  static Future<Yasam> kur(SharedPreferences kayit, Durum durum) async {
    final sunucu = Sunucu();
    final kullanim = Kullanim(kayit, sunucu, cihaz: await cihazBilgisi());
    final hesap = Hesap(kayit, sunucu, durum);
    return Yasam(durum: durum, kullanim: kullanim, hesap: hesap, sunucu: sunucu, uyelik: Uyelik(durum, TelefonMagazasi.destekli ? TelefonMagazasi() : null), bildirimler: Bildirimler(kayit, durum, TelefonBildirimleri(), uzak: () => kullanim.uzak));
  }

  Future<void> baslat() async {
    Kullanim.etkin = kullanim;
    kullanim.uyeJetonu = () => hesap.jeton;
    hesap
      ..oturumBitti = kullanim.uyelikBitti
      ..kurulumJetonu = () => kullanim.kurulumJetonu;
    _dinleyici = AppLifecycleListener(onStateChange: _degisti);
    _basladi = _saat();
    unawaited(uyelik.baslat());
    // Oturum açılıştan önce okunur ki açılış kaydı üyelik durumunu bilsin
    await hesap.yukle();
    final bildirimden = await bildirimler.baslat();
    if (_kapandi) return;
    _acilisYaz(bildirimden);
    unawaited(_ag());
  }

  void _acilisYaz(bool bildirimden) => Kullanim.olay('acilis', {'kaynak': bildirimden ? 'bildirim' : 'simge'});

  Future<void> _ag() async {
    unawaited(kullanim.silmeleriGonder());
    // Önce çıkış: sunucu, üyeyken oynanıp sonra gönderilenleri bitmiş üyeliğin tarihlerinden tanır
    unawaited(hesap.bekleyenCikislar().then((_) => kullanim.gonder()));
    final yeniMetin = await kullanim.ayarCek();
    if (yeniMetin && !_kapandi) await bildirimler.yenile();
    if (hesap.acik && !_kapandi) {
      await hesap.yenile().catchError((Object h) => debugPrint('Hesap tazelenemedi: $h'), test: (h) => h is SunucuHatasi);
    }
  }

  void _degisti(AppLifecycleState s) {
    if (s == AppLifecycleState.hidden && _basladi != null) _ayril();
    if (s == AppLifecycleState.resumed && _basladi == null) _don();
  }

  void _ayril() {
    final saniye = _saat().difference(_basladi!).inSeconds;
    _acilis?.cancel();
    _basladi = null;
    _ayrildi = _saat();
    if (saniye > 0) Kullanim.olay('oturum', {'saniye': min(saniye, 86400)});
    unawaited(kullanim.gonder());
    unawaited(bildirimler.yenile());
    unawaited(hesap.kendiligindenYedekle());
  }

  void _don() {
    _basladi = _saat();
    final yeni = _basladi!.difference(_ayrildi ?? _basladi!) >= _kisaAra;
    unawaited(bildirimler.yenile(acilis: true));
    if (!yeni) return;
    unawaited(uyelik.denetle());
    final ayrildi = _ayrildi!;
    // Dokunulan bildirim uygulama öne gelirken ya da hemen sonra bildirilir
    _acilis = Timer(const Duration(milliseconds: 900), () {
      if (_kapandi) return;
      _acilisYaz(bildirimler.sonDokunus?.isAfter(ayrildi) ?? false);
      unawaited(_ag());
    });
  }

  void kapat() {
    _kapandi = true;
    _acilis?.cancel();
    _dinleyici?.dispose();
    bildirimler.dispose();
    hesap.dispose();
    uyelik.dispose();
    kullanim.dispose();
    sunucu.kapat();
  }
}

/// Yalnızca platform, ana sürüm ve telefon/tablet ayrımı: cihaz kimliği ve model adı okunmaz
Future<CihazBilgisi> cihazBilgisi() async {
  String surum;
  try {
    final p = await PackageInfo.fromPlatform();
    surum = '${p.version}+${p.buildNumber}';
  } catch (_) {
    surum = '0.0.0+0';
  }
  var isletim = '0';
  if (!kIsWeb) {
    try {
      final s = await const MethodChannel('matematik/cihaz').invokeMethod<String>('surum');
      isletim = RegExp(r'\d+').firstMatch(s ?? '')?[0] ?? '0';
    } catch (_) {}
  }
  final g = WidgetsBinding.instance.platformDispatcher.views.firstOrNull;
  final tablet = g != null && g.physicalSize.shortestSide / g.devicePixelRatio >= 600;
  return CihazBilgisi(
    platform: kIsWeb ? 'web' : (defaultTargetPlatform == TargetPlatform.iOS ? 'ios' : 'android'),
    surum: surum,
    isletim: isletim,
    modelTuru: kIsWeb ? 'web' : (tablet ? 'tablet' : 'telefon'),
  );
}
