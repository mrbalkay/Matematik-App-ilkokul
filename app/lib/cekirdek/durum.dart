// Çocuk profilleri, ilerleme ve ayarlar. Cihazda saklanır; ebeveyn isterse hesabına yedekler (hesap.dart).

import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../karakterler/karakter.dart';
import 'derleme.dart';
import 'mufredat.dart';
import 'sorular.dart';

class KonuIstatistik {
  KonuIstatistik({this.dogru = 0, this.toplam = 0, this.seviye = 0});
  int dogru, toplam, seviye;

  /// 0..1, henüz oynanmadıysa null
  double? get basari => toplam == 0 ? null : dogru / toplam;

  Map<String, dynamic> toJson() => {'d': dogru, 't': toplam, 's': seviye};
  factory KonuIstatistik.fromJson(Map<String, dynamic> j) => KonuIstatistik(dogru: j['d'] as int, toplam: j['t'] as int, seviye: j['s'] as int);
}

class Profil {
  Profil({
    required this.id,
    required this.ad,
    required this.sinif,
    this.tur = KarakterTuru.kedi,
    this.kiyafet = Kiyafet.yok,
    this.yildiz = 0,
    Map<String, int>? adalar,
    Map<String, KonuIstatistik>? konular,
    Set<String>? cikartmalar,
    Set<Kiyafet>? dolap,
    Map<String, int>? saniyeler,
    this.ekGun,
    this.ekSaniye = 0,
  })  : adalar = adalar ?? {},
        konular = konular ?? {},
        cikartmalar = cikartmalar ?? {},
        dolap = dolap ?? {Kiyafet.yok, Kiyafet.atki},
        saniyeler = saniyeler ?? {};

  final String id;
  String ad;
  int sinif;
  KarakterTuru tur;
  Kiyafet kiyafet;

  /// Harcanabilir yıldız (kıyafet almak için)
  int yildiz;

  /// Ada kimliği -> en iyi yıldız (1..3)
  final Map<String, int> adalar;

  /// "sınıf-konu" (ör. "1-toplama") -> istatistik
  final Map<String, KonuIstatistik> konular;
  final Set<String> cikartmalar;
  final Set<Kiyafet> dolap;

  /// "2027-01-31" -> o gün oynanan saniye
  final Map<String, int> saniyeler;

  /// Ebeveynin [ekGun] günü için verdiği ek süre; oynanan süre sayılmaz
  String? ekGun;
  int ekSaniye;

  Map<String, dynamic> toJson() => {
        'id': id,
        'ad': ad,
        'sinif': sinif,
        'tur': tur.name,
        'kiyafet': kiyafet.name,
        'yildiz': yildiz,
        'adalar': adalar,
        'konular': konular.map((k, v) => MapEntry(k, v.toJson())),
        'cikartmalar': cikartmalar.toList(),
        'dolap': dolap.map((e) => e.name).toList(),
        'saniyeler': saniyeler,
        if (ekGun != null) ...{'ekGun': ekGun, 'ekSaniye': ekSaniye},
      };

  factory Profil.fromJson(Map<String, dynamic> j) {
    final saniyeler = (j['saniyeler'] as Map).cast<String, int>();
    // Eski kayıt ek süreyi oynanan günlerin arasına "ek-2027-01-31" anahtarıyla yazardı
    final eski = (saniyeler.keys.where((k) => k.startsWith('ek-')).toList()..sort()).lastOrNull;
    return Profil(
      id: j['id'] as String,
      ad: j['ad'] as String,
      sinif: j['sinif'] as int,
      tur: KarakterTuru.values.asNameMap()[j['tur']] ?? KarakterTuru.kedi,
      kiyafet: Kiyafet.values.asNameMap()[j['kiyafet']] ?? Kiyafet.yok,
      yildiz: j['yildiz'] as int,
      adalar: (j['adalar'] as Map).cast<String, int>(),
      konular: (j['konular'] as Map).map((k, v) => MapEntry(k as String, KonuIstatistik.fromJson((v as Map).cast<String, dynamic>()))),
      cikartmalar: (j['cikartmalar'] as List).cast<String>().toSet(),
      dolap: {Kiyafet.yok, for (final e in j['dolap'] as List) ?Kiyafet.values.asNameMap()[e]},
      saniyeler: {...saniyeler}..removeWhere((k, _) => k.startsWith('ek-')),
      ekGun: j['ekGun'] as String? ?? eski?.substring(3),
      ekSaniye: j['ekSaniye'] as int? ?? saniyeler[eski] ?? 0,
    );
  }
}

/// Bir turun sonucu (oyun sonu ekranı için)
class TurSonucu {
  const TurSonucu({required this.ada, required this.yildiz, required this.cikartma, required this.acilanAda});
  final Ada ada;
  final int yildiz;

  /// Yeni kazanılan çıkartma; yoksa null
  final String? cikartma;

  /// Bu turla ilk kez açılan ada; yoksa null
  final Ada? acilanAda;
}

const enCokProfil = 4;
const ekSureSaniye = 15 * 60;

/// Yeni ek süre toplamı. Sınır oynanan sürenin altına çekilmiş olsa da çocuk tam 15 dakika kazanır.
int yeniEkSaniye(int sinirDakika, int bugunSaniye, int ekSaniye) => max(ekSaniye, bugunSaniye - sinirDakika * 60) + ekSureSaniye;

class Durum extends ChangeNotifier {
  Durum(this._kayit, {DateTime Function()? saat}) : _saat = saat ?? DateTime.now {
    _yukle();
  }

  static const _anahtar = 'matematik_macerasi_v1';
  final SharedPreferences _kayit;
  final DateTime Function() _saat;

  final List<Profil> profiller = [];
  String? _secili;

  /// Günlük süre sınırı, dakika. 0: sınırsız
  int sureSiniri = 0;
  bool sesAcik = true;

  /// Arka plan müziği; her ekrandaki düğmeyle açılıp kapanır
  bool muzikAcik = true;

  /// Yalnızca deneme sürümünde: ebeveyn bütün adaları açabilir. Mağaza sürümünde yoktur ([Derleme.magaza]).
  bool demoAcik = false;

  /// Ebeveyn hesabından gelen Pro. Bitiş tarihine kadar internetsiz de geçerlidir; null süresizdir.
  bool _pro = false;
  DateTime? proBitis;
  bool get hesapPro => _pro && (proBitis == null || _saat().isBefore(proBitis!));

  /// Mağazadan alınan üyeliğin süren olarak son görüldüğü an. Mağazaya ulaşılamazsa [_magazaGuven] kadar geçerlidir.
  DateTime? _magazaGorulme;
  static const _magazaGuven = Duration(days: 30);
  bool get magazaUyesi => _magazaGorulme != null && _saat().difference(_magazaGorulme!) < _magazaGuven;

  /// Hesaptaki ya da mağazadaki üyelik bütün adaları açar
  bool get proEtkin => hesapPro || magazaUyesi;

  Profil? get profil => profiller.where((p) => p.id == _secili).firstOrNull;

  void _yukle() {
    final ham = _kayit.getString(_anahtar);
    if (ham == null) return;
    try {
      final j = jsonDecode(ham) as Map<String, dynamic>;
      profiller.addAll([for (final p in j['profiller'] as List) Profil.fromJson((p as Map).cast<String, dynamic>())]);
      _secili = j['secili'] as String?;
      sureSiniri = j['sureSiniri'] as int? ?? 0;
      sesAcik = j['sesAcik'] as bool? ?? true;
      muzikAcik = j['muzikAcik'] as bool? ?? true;
      // Deneme sürümünden mağaza sürümüne geçen telefonda da kapalıdır
      demoAcik = !Derleme.magaza && (j['demoAcik'] as bool? ?? false);
      _pro = j['pro'] as bool? ?? false;
      proBitis = DateTime.tryParse(j['proBitis'] as String? ?? '');
      _magazaGorulme = DateTime.tryParse(j['magaza'] as String? ?? '');
    } catch (e) {
      // Bozuk kayıt uygulamayı kilitlemesin; ham metin yedeklenir, baştan başlanır
      debugPrint('Kayıt okunamadı: $e');
      profiller.clear();
      _secili = null;
      unawaited(_kayit.setString('${_anahtar}_bozuk', ham));
    }
  }

  void _kaydet() {
    unawaited(_kayit.setString(
        _anahtar,
        jsonEncode({
          'profiller': [for (final p in profiller) p.toJson()],
          'secili': _secili,
          'sureSiniri': sureSiniri,
          'sesAcik': sesAcik,
          'muzikAcik': muzikAcik,
          'demoAcik': demoAcik,
          'magaza': ?_magazaGorulme?.toIso8601String(),
          if (_pro) ...{'pro': true, 'proBitis': proBitis?.toIso8601String()},
        })));
    notifyListeners();
  }

  // --- Profiller
  Profil? profilEkle(String ad, int sinif, KarakterTuru tur) {
    final temiz = ad.trim();
    if (temiz.isEmpty || profiller.length >= enCokProfil) return null;
    var no = profiller.length + 1;
    while (profiller.any((p) => p.id == 'p$no')) {
      no++;
    }
    final p = Profil(id: 'p$no', ad: temiz.characters.take(12).toString(), sinif: sinif, tur: tur);
    profiller.add(p);
    _secili = p.id;
    _kaydet();
    return p;
  }

  void profilSec(String id) {
    _secili = id;
    _kaydet();
  }

  void profilSil(String id) {
    profiller.removeWhere((p) => p.id == id);
    if (_secili == id) _secili = profiller.firstOrNull?.id;
    _kaydet();
  }

  void sinifDegistir(int sinif) {
    profil?.sinif = sinif;
    _kaydet();
  }

  void turSec(KarakterTuru tur) {
    profil?.tur = tur;
    _kaydet();
  }

  // --- Adalar
  /// Ücretsiz değilse üyelik gerekir
  bool proGerekli(Ada ada) => !ada.ucretsiz && !demoAcik && !proEtkin;

  /// Ücretsiz adalar baştan açıktır; ötekiler önceki ada bitirilmeden açılmaz
  bool sirasiGeldi(Ada ada) {
    final l = dunyaBul(ada.sinif).adalar;
    final i = l.indexWhere((a) => a.id == ada.id);
    return ada.ucretsiz || i == 0 || (profil?.adalar.containsKey(l[i - 1].id) ?? false);
  }

  /// Demoda bütün adalar sıra beklemeden açılır
  bool acikMi(Ada ada) => demoAcik || (!proGerekli(ada) && sirasiGeldi(ada));

  /// Haritada Mırnav'ın durduğu ada: açık olup bitirilmemiş ilk ada, yoksa son açık ada
  Ada siradaki(int sinif) {
    final l = dunyaBul(sinif).adalar;
    return l.where((a) => acikMi(a) && !(profil?.adalar.containsKey(a.id) ?? false)).firstOrNull ?? l.where(acikMi).lastOrNull ?? l.first;
  }

  KonuIstatistik konu(Ada ada) => profil!.konular.putIfAbsent('${ada.sinif}-${ada.konu.name}', KonuIstatistik.new);

  void soruIsle(Ada ada, {required bool ilkDenemedeDogru, required int yeniSeviye}) {
    if (profil == null) return;
    final k = konu(ada)
      ..toplam += 1
      ..seviye = yeniSeviye;
    if (ilkDenemedeDogru) k.dogru++;
    _kaydet();
  }

  TurSonucu turBitir(Ada ada, int ilkDenemedeDogru) {
    final p = profil!;
    final y = yildizHesapla(ilkDenemedeDogru);
    final ilk = !p.adalar.containsKey(ada.id);
    final l = dunyaBul(ada.sinif).adalar;
    final i = l.indexWhere((a) => a.id == ada.id);
    final sonraki = i + 1 < l.length ? l[i + 1] : null;
    final onceAcik = sonraki != null && acikMi(sonraki);
    if (y > (p.adalar[ada.id] ?? 0)) p.adalar[ada.id] = y;
    p.yildiz += y * 5;
    final cikartma = tumCikartmalar.where((c) => !p.cikartmalar.contains(c)).firstOrNull;
    if (cikartma != null && (ilk || y == 3)) p.cikartmalar.add(cikartma);
    final kazanilan = cikartma != null && p.cikartmalar.contains(cikartma) ? cikartma : null;
    _kaydet();
    return TurSonucu(ada: ada, yildiz: y, cikartma: kazanilan, acilanAda: sonraki != null && !onceAcik && acikMi(sonraki) ? sonraki : null);
  }

  // --- Dolap
  bool kiyafetAl(Kiyafet k) {
    final p = profil;
    if (p == null) return false;
    if (!p.dolap.contains(k)) {
      if (p.yildiz < k.fiyat) return false;
      p.yildiz -= k.fiyat;
      p.dolap.add(k);
    }
    p.kiyafet = k;
    _kaydet();
    return true;
  }

  // --- Süre
  String gunAnahtari([DateTime? t]) {
    final d = t ?? _saat();
    return '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
  }

  DateTime get simdi => _saat();
  int get bugunSaniye => profil?.saniyeler[gunAnahtari()] ?? 0;
  /// Ebeveynin seçili çocuğa bugün verdiği ek süre
  int get bugunEkSaniye => profil?.ekGun == gunAnahtari() ? profil!.ekSaniye : 0;
  bool get sureDoldu => sureSiniri > 0 && bugunSaniye >= sureSiniri * 60 + bugunEkSaniye;

  /// Yalnızca bugüne ve seçili çocuğa yazılır; süre sınırı ayarı değişmez
  void bugunEkSureVer() {
    final p = profil;
    if (p == null) return;
    p
      ..ekSaniye = yeniEkSaniye(sureSiniri, bugunSaniye, bugunEkSaniye)
      ..ekGun = gunAnahtari();
    _kaydet();
  }

  void sureEkle(int saniye) {
    final p = profil;
    if (p == null || saniye <= 0) return;
    final g = gunAnahtari();
    p.saniyeler[g] = (p.saniyeler[g] ?? 0) + saniye;
    _kaydet();
  }

  // --- Ayarlar
  void sureSiniriAyarla(int dakika) {
    sureSiniri = dakika.clamp(0, 120);
    _kaydet();
  }

  void sesAyarla(bool v) {
    sesAcik = v;
    _kaydet();
  }

  void muzikAyarla(bool v) {
    muzikAcik = v;
    _kaydet();
  }

  void demoAyarla(bool v) {
    demoAcik = v;
    _kaydet();
  }

  void proAyarla(bool pro, DateTime? bitis) {
    if (_pro == pro && proBitis == bitis) return;
    _pro = pro;
    proBitis = pro ? bitis : null;
    _kaydet();
  }

  void magazaUyeligiAyarla(bool etkin) {
    if (!etkin && _magazaGorulme == null) return;
    _magazaGorulme = etkin ? _saat() : null;
    _kaydet();
  }

  // --- Yedek
  /// Bugün herhangi bir çocuk bir dakikadan uzun oynadıysa o profiller
  Iterable<Profil> get bugunOynayanlar => profiller.where((p) => (p.saniyeler[gunAnahtari()] ?? 0) >= 60);

  /// Hesaba yedeklenen kısım: profiller ve süre sınırı. Ses, müzik, demo ve üyelik cihazda kalır. Dakikaların son 60 günü yeter.
  Map<String, dynamic> disaAktar() {
    final sinir = gunAnahtari(_saat().subtract(const Duration(days: 60)));
    return {
      'bicim': 1,
      'profiller': [
        for (final p in profiller)
          p.toJson()
            ..['saniyeler'] = {
              for (final e in p.saniyeler.entries)
                if (e.key.compareTo(sinir) >= 0) e.key: e.value,
            },
      ],
      'sureSiniri': sureSiniri,
    };
  }

  /// Yedekteki profiller buradakilerin yerine geçer. Okunamayan yedekte false döner, hiçbir şey değişmez.
  bool iceAktar(Map<String, dynamic> j) {
    final yeni = yedekProfilleri(j);
    if (yeni == null) return false;
    profiller
      ..clear()
      ..addAll(yeni);
    if (profil == null) _secili = profiller.firstOrNull?.id;
    if (j['sureSiniri'] case final int s) sureSiniri = s.clamp(0, 120);
    _kaydet();
    return true;
  }

  static List<Profil>? yedekProfilleri(Map<String, dynamic> j) {
    try {
      final l = [for (final p in j['profiller'] as List) Profil.fromJson((p as Map).cast<String, dynamic>())];
      final gecerli = l.length <= enCokProfil && {for (final p in l) p.id}.length == l.length && l.every((p) => p.ad.trim().isNotEmpty && p.sinif >= 1 && p.sinif <= 4);
      return gecerli ? l : null;
    } catch (_) {
      return null;
    }
  }
}

/// Kazanılma sırasıyla. Her kimliğin çizimi karakterler/cikartma.dart içindedir.
const tumCikartmalar = [
  'elma', 'balon', 'lokomotif', 'roket', 'pizza', 'simit', //
  'muz', 'gokkusagi', 'kelebek', 'gunes', 'dondurma', 'kaplumbaga',
  'gezegen', 'cilek', 'yelkenli', 'robot', 'balik', 'kupa',
];
