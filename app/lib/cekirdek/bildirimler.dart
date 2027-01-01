// Oyun hatırlatmaları: izin, ebeveyn ayarları ve iki haftalık takvimin telefona kurulması.

import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tz_veri;
import 'package:timezone/timezone.dart' as tz;

import 'bildirim_katmani.dart';
import 'bildirim_plan.dart';
import 'durum.dart';
import 'kullanim.dart';

enum HatirlatmaDurumu {
  /// Web ve masaüstü
  desteklenmiyor,
  kapali,
  acik,

  /// Ebeveyn açtı ama telefon ayarlarından izin yok
  telefondaKapali,
}

class Bildirimler extends ChangeNotifier {
  Bildirimler(this._kayit, this._durum, this._katman, {DateTime Function()? saat, this.uzak = _bosUzak}) : _saat = saat ?? DateTime.now {
    _yukle();
  }

  static const _anahtar = 'bildirim_v1';
  static UzakAyar _bosUzak() => const UzakAyar();

  final SharedPreferences _kayit;
  final Durum _durum;
  final BildirimKatmani _katman;
  final DateTime Function() _saat;

  /// Sunucudan gelen metinler ve genel açma kapama
  final UzakAyar Function() uzak;

  bool _acik = false, _izinli = false, _hazir = false, _kapandi = false;
  int adet = 3;
  List<int> _haftaIci = varsayilanSaatler(3, haftaSonu: false), _haftaSonu = varsayilanSaatler(3, haftaSonu: true);

  /// Takma ad kilit ekranında görünür; ebeveyn açmadıkça kullanılmaz
  bool takmaAdli = false;

  /// Çocuğa kaç kez soruldu ve en son ne zaman
  int _soruldu = 0;
  DateTime? _sonSoru;

  List<PlanliBildirim> _plan = const [];
  String? _dilim;
  List<Kalip> _yerlesik = const [];

  /// Dokunulan hatırlatma; uygulama doğru yeri açınca boşaltır
  final ValueNotifier<PlanliBildirim?> dokunulan = ValueNotifier(null);
  DateTime? sonDokunus;

  HatirlatmaDurumu get durum => !_katman.destekli ? HatirlatmaDurumu.desteklenmiyor : (!_acik ? HatirlatmaDurumu.kapali : (_izinli ? HatirlatmaDurumu.acik : HatirlatmaDurumu.telefondaKapali));
  bool get acik => durum == HatirlatmaDurumu.acik;
  List<int> saatler({required bool haftaSonu}) => haftaSonu ? _haftaSonu : _haftaIci;
  List<PlanliBildirim> get plan => _plan;

  void _yukle() {
    try {
      final j = jsonDecode(_kayit.getString(_anahtar) ?? '{}') as Map;
      _acik = j['acik'] as bool? ?? false;
      adet = (j['adet'] as int? ?? 3).clamp(1, enCokGunluk);
      _haftaIci = saatleriDogrula((j['haftaIci'] as List? ?? const []).cast<int>().toList(), adet, haftaSonu: false);
      _haftaSonu = saatleriDogrula((j['haftaSonu'] as List? ?? const []).cast<int>().toList(), adet, haftaSonu: true);
      takmaAdli = j['takmaAdli'] as bool? ?? false;
      _soruldu = j['soruldu'] as int? ?? 0;
      _sonSoru = DateTime.tryParse(j['sonSoru'] as String? ?? '');
      _dilim = j['dilim'] as String?;
      _plan = [for (final p in j['plan'] as List? ?? const []) ?PlanliBildirim.coz(p)];
    } catch (e) {
      debugPrint('Hatırlatma kaydı okunamadı: $e');
    }
  }

  void _kaydet() => unawaited(_kayit.setString(
      _anahtar,
      jsonEncode({
        'acik': _acik,
        'adet': adet,
        'haftaIci': _haftaIci,
        'haftaSonu': _haftaSonu,
        'takmaAdli': takmaAdli,
        'soruldu': _soruldu,
        'sonSoru': _sonSoru?.toIso8601String(),
        'dilim': _dilim,
        'plan': [for (final p in _plan) p.toJson()],
      })));

  /// Açılışta bir kez. Uygulama bir hatırlatmayla açıldıysa true.
  Future<bool> baslat() async {
    if (!_katman.destekli) return false;
    try {
      tz_veri.initializeTimeZones();
      _yerlesik = Kalip.listeCoz(await rootBundle.loadString('assets/bildirimler.json'));
      final ilk = await _katman.hazirla(_dokunuldu);
      _hazir = true;
      await yenile(acilis: true);
      if (ilk == null) return false;
      _dokunuldu(ilk);
      return sonDokunus != null;
    } catch (e) {
      debugPrint('Bildirimler açılamadı: $e');
      return false;
    }
  }

  void _dokunuldu(String yuk) {
    final p = PlanliBildirim.coz(yuk);
    if (p == null || _kapandi) return;
    sonDokunus = _saat();
    Kullanim.olay('bildirim_acildi', {'kalip': p.kod});
    dokunulan.value = p;
  }

  // --- İzin
  /// İlk turu bitiren çocuğa sorulur. "Şimdi değil" denirse bir hafta sonra bir kez daha.
  bool get sorulsun {
    if (!_katman.destekli || !_hazir || _acik || !uzak().bildirimAcik) return false;
    final bitirdi = _durum.profiller.any((p) => p.adalar.isNotEmpty);
    return bitirdi && (_soruldu == 0 || (_soruldu == 1 && _sonSoru != null && _saat().difference(_sonSoru!) >= const Duration(days: 7)));
  }

  void soruldu() {
    _soruldu++;
    _sonSoru = _saat();
    _kaydet();
  }

  /// Ebeveyn kapısından geçildikten sonra çağrılır
  Future<bool> ac() async {
    if (!_katman.destekli) return false;
    try {
      _izinli = await _katman.izinli() || await _katman.izinIste();
    } catch (e) {
      debugPrint('Bildirim izni istenemedi: $e');
      _izinli = false;
    }
    _acik = true;
    _soruldu = max(_soruldu, 2);
    _kaydet();
    Kullanim.olay('bildirim_izni', {'durum': _izinli ? 'verildi' : 'reddedildi'});
    _bildir();
    await yenile();
    return _izinli;
  }

  Future<void> kapat() {
    _acik = false;
    _kaydet();
    Kullanim.olay('bildirim_izni', {'durum': 'kapatildi'});
    _bildir();
    return yenile();
  }

  Future<void> telefonAyarlari() async {
    try {
      await _katman.ayarlariAc();
    } catch (e) {
      debugPrint('Ayarlar açılamadı: $e');
    }
  }

  // --- Ebeveyn ayarları
  void adetAyarla(int n) {
    adet = n.clamp(1, enCokGunluk);
    _haftaIci = varsayilanSaatler(adet, haftaSonu: false);
    _haftaSonu = varsayilanSaatler(adet, haftaSonu: true);
    _degisti();
  }

  /// [yon] adım ileri ya da geri; sınırdaysa değişmez
  void saatKaydir(int i, int yon, {required bool haftaSonu}) {
    final l = [...saatler(haftaSonu: haftaSonu)], s = saatSiniri(l, i, haftaSonu: haftaSonu);
    l[i] = (l[i] + yon * saatAdimi).clamp(s.ilk, s.son);
    haftaSonu ? _haftaSonu = l : _haftaIci = l;
    _degisti();
  }

  void takmaAdAyarla(bool v) {
    takmaAdli = v;
    _degisti();
  }

  Timer? _gecikmeli;

  /// Ardışık dokunuşlarda takvim bir kez kurulur
  void _degisti() {
    _kaydet();
    _bildir();
    _gecikmeli?.cancel();
    _gecikmeli = Timer(const Duration(milliseconds: 700), () => unawaited(yenile()));
  }

  void _bildir() {
    if (!_kapandi) notifyListeners();
  }

  // --- Takvim
  Future<void>? _suren;
  bool _yeniden = false;

  /// Takvimi baştan hesaplar, telefondakiyle farkını kurar. Her açılış ve kapanışta çağrılır.
  Future<void> yenile({bool acilis = false}) async {
    if (!_hazir || _kapandi) return;
    _gecikmeli?.cancel();
    _gecikmeli = null;
    if (_suren != null) {
      _yeniden = true;
      return _suren;
    }
    _suren = () async {
      do {
        _yeniden = false;
        try {
          await _kur(acilis);
        } catch (e) {
          debugPrint('Hatırlatmalar kurulamadı: $e');
        }
      } while (_yeniden && !_kapandi);
    }();
    await _suren;
    _suren = null;
  }

  Future<void> _kur(bool acilis) async {
    final onceki = _izinli;
    _izinli = await _katman.izinli();
    if (onceki != _izinli) _bildir();
    if (acilis) await _katman.gosterilenleriTemizle();
    final ad = await _katman.saatDilimi().catchError((Object _) => '');
    final yer = tz.timeZoneDatabase.locations[ad] ?? tz.getLocation('Europe/Istanbul');
    final t = tz.TZDateTime.from(_saat(), yer), simdi = DateTime.utc(t.year, t.month, t.day, t.hour, t.minute);
    final bekleyen = await _katman.bekleyenler();
    final calis = acik && uzak().bildirimAcik && _durum.profiller.isNotEmpty;
    final yeni = calis
        ? planla(
            simdi: simdi,
            ayar: HatirlatmaAyari(haftaIci: _haftaIci, haftaSonu: _haftaSonu),
            kaliplar: Kalip.birlestir(_yerlesik, uzak().kaliplar),
            baglam: _baglam(),
            gecmis: _plan,
            bugunEnCok: _bugunEnCok(),
          )
        : const <PlanliBildirim>[];
    final kurulu = {for (final p in _plan) p.id: p}, dilimDegisti = _dilim != yer.name;
    final istenen = {for (final p in yeni) p.id};
    // Önce yeni plan yazılır: yarıda kesilirse eksikler sonraki açılışta bekleyenlerden anlaşılır
    _plan = gecmisiGuncelle(_plan, yeni, simdi);
    _dilim = yer.name;
    _kaydet();
    for (final id in bekleyen) {
      if (!istenen.contains(id)) await _katman.iptal(id);
    }
    for (final p in yeni) {
      if (!dilimDegisti && bekleyen.contains(p.id) && kurulu[p.id] == p) continue;
      final z = p.zaman;
      await _katman.kur(p, tz.TZDateTime(yer, z.year, z.month, z.day, z.hour, z.minute));
    }
  }

  /// Herkes oynadıysa ya da süre dolduysa bugün susulur. Kardeşlerden biri oynamadıysa yalnızca günün sonuncusu kalır.
  int _bugunEnCok() {
    final oynayan = _durum.bugunOynayanlar.length;
    if (oynayan == 0) return enCokGunluk;
    return oynayan < _durum.profiller.length && !_durum.sureDoldu ? 1 : 0;
  }

  Baglam _baglam() {
    final p = _durum.profil ?? _durum.profiller.first;
    final ada = _durum.siradaki(p.sinif);
    final sayfa = _cikartmaSayfasi, bos = sayfa - p.cikartmalar.length % sayfa;
    return Baglam(
      sinif: p.sinif,
      ada: p.adalar.containsKey(ada.id) ? null : ada.ad,
      kalan: bos <= 2 && p.cikartmalar.length < tumCikartmalar.length ? bos : null,
      takmaAd: takmaAdli ? p.ad : null,
    );
  }

  /// Albüm telefonda 6'lı, tablette 9'lu sayfalıdır
  int get _cikartmaSayfasi {
    final g = WidgetsBinding.instance.platformDispatcher.views.firstOrNull;
    return g != null && g.physicalSize.width / g.devicePixelRatio >= 600 ? 9 : 6;
  }

  @override
  void dispose() {
    _kapandi = true;
    _gecikmeli?.cancel();
    dokunulan.dispose();
    super.dispose();
  }
}
