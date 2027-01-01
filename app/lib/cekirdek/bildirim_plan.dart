// Hatırlatmaların metni ve takvimi. Saf hesaptır: telefona dokunmaz, zamanları "duvar saati" olarak tutar.

import 'dart:convert';
import 'dart:math';

import '../karakterler/karakter.dart';

/// Duvar saati: saat diliminden bağımsız "o günün o saati". UTC DateTime yalnızca kap olarak kullanılır.
typedef DuvarSaati = DateTime;

const planGunu = 14;

/// iOS en çok 64 bekleyen bildirim tutar; pay bırakılır
const enCokBekleyen = 60;
const enCokGunluk = 4;

/// Çocuk uygulamadayken ya da yeni çıkmışken çağrılmaz
const enYakinDakika = 60;

/// Saatler gece yarısından dakika olarak tutulur
const saatAdimi = 15, enAzAra = 45;
const _sonSaat = 19 * 60 + 30;

/// Hafta içi okul saatlerinde, her gün 20.00 ile 09.00 arasında bildirim yoktur.
/// Son saat 19.30: Android tam zamanlı alarm olmadan bildirimi biraz geciktirebilir.
({int ilk, int son}) saatAraligi({required bool haftaSonu}) => (ilk: haftaSonu ? 9 * 60 : 15 * 60 + 30, son: _sonSaat);

List<int> varsayilanSaatler(int adet, {required bool haftaSonu}) => switch ((adet.clamp(1, enCokGunluk), haftaSonu)) {
      (1, false) => [17 * 60],
      (2, false) => [16 * 60, 18 * 60 + 30],
      (3, false) => [15 * 60 + 45, 17 * 60 + 15, 18 * 60 + 45],
      (_, false) => [15 * 60 + 45, 17 * 60, 18 * 60 + 15, 19 * 60 + 15],
      (1, true) => [10 * 60 + 30],
      (2, true) => [10 * 60 + 30, 17 * 60],
      (3, true) => [10 * 60 + 30, 14 * 60, 18 * 60],
      (_, true) => [10 * 60, 13 * 60, 16 * 60, 18 * 60 + 30],
    };

/// [i] numaralı saatin gidebileceği en erken ve en geç değer: komşularıyla arası [enAzAra] dakikadan az olmaz
({int ilk, int son}) saatSiniri(List<int> saatler, int i, {required bool haftaSonu}) {
  final a = saatAraligi(haftaSonu: haftaSonu);
  return (ilk: i == 0 ? a.ilk : max(a.ilk, saatler[i - 1] + enAzAra), son: i == saatler.length - 1 ? a.son : min(a.son, saatler[i + 1] - enAzAra));
}

/// Kayıttan gelen saatler kurallara uymuyorsa varsayılanlara dönülür
List<int> saatleriDogrula(List<int> s, int adet, {required bool haftaSonu}) {
  final a = saatAraligi(haftaSonu: haftaSonu);
  final uygun = s.length == adet && s.every((d) => d >= a.ilk && d <= a.son) && [for (var i = 1; i < s.length; i++) s[i] - s[i - 1]].every((f) => f >= enAzAra);
  return uygun ? s : varsayilanSaatler(adet, haftaSonu: haftaSonu);
}

String saatYazi(int dakika) => '${(dakika ~/ 60).toString().padLeft(2, '0')}.${(dakika % 60).toString().padLeft(2, '0')}';

bool haftaSonuMu(DuvarSaati g) => g.weekday >= DateTime.saturday;

String gunYazi(DuvarSaati g) => '${g.year}-${g.month.toString().padLeft(2, '0')}-${g.day.toString().padLeft(2, '0')}';

enum Dilim {
  sabah,
  ogledenSonra,
  aksam,
  herhangi;

  static Dilim? coz(Object? s) => switch (s) { 'sabah' => sabah, 'ogleden_sonra' => ogledenSonra, 'aksam' => aksam, 'herhangi' => herhangi, _ => null };
  static Dilim saatten(int dakika) => dakika < 12 * 60 ? sabah : (dakika < 17 * 60 ? ogledenSonra : aksam);
}

/// Bildirime dokununca açılacak yer
enum Hedef { harita, bulmaca, cikartma }

class Kalip {
  const Kalip({required this.kod, required this.baslik, required this.metin, this.dilim = Dilim.herhangi, this.karakter = KarakterTuru.kedi, this.hedef = Hedef.harita, this.islem, this.haftaSonu, this.sunucudan = false});
  final String kod, baslik, metin;
  final Dilim dilim;
  final KarakterTuru karakter;
  final Hedef hedef;

  /// Bulmacanın işlemi: + - x
  final String? islem;

  /// true: yalnızca hafta sonu, false: yalnızca hafta içi, null: her gün
  final bool? haftaSonu;
  final bool sunucudan;

  static final _kod = RegExp(r'^[a-z0-9_-]{1,40}$'), _yer = RegExp(r'\{([^}]*)\}');
  static const _izinli = {'a', 'b', 'ada', 'kalan'};

  /// Geçersizse null. [esas]: aynı kodlu yerleşik metin; sunucunun bilmediği alanlar ondan tamamlanır.
  static Kalip? coz(Object? ham, {Kalip? esas, bool sunucudan = false}) {
    if (ham is! Map) return null;
    final kod = ham['kod'], baslik = _temiz(ham['baslik'], 60), metin = _temiz(ham['metin'], 180), dilim = Dilim.coz(ham['dilim']);
    if (kod is! String || !_kod.hasMatch(kod) || baslik == null || metin == null || dilim == null) return null;
    final yerler = {for (final m in _yer.allMatches('$baslik $metin')) m[1]!};
    if (!_izinli.containsAll(yerler) || '$baslik $metin'.replaceAll(_yer, '').contains(RegExp('[{}]'))) return null;
    final bulmaca = yerler.contains('a') && yerler.contains('b');
    if (!bulmaca && (yerler.contains('a') || yerler.contains('b'))) return null;
    final islem = ham['islem'] ?? esas?.islem;
    if (bulmaca && !const {'+', '-', 'x'}.contains(islem)) return null;
    final istenen = Hedef.values.asNameMap()[ham['hedef']] ?? esas?.hedef ?? Hedef.harita;
    return Kalip(
      kod: kod,
      baslik: baslik,
      metin: metin,
      dilim: dilim,
      karakter: KarakterTuru.values.asNameMap()[ham['karakter']] ?? esas?.karakter ?? KarakterTuru.kedi,
      hedef: bulmaca ? Hedef.bulmaca : (istenen == Hedef.bulmaca ? Hedef.harita : istenen),
      islem: bulmaca ? islem as String : null,
      haftaSonu: switch (ham['gun']) { 'hafta_sonu' => true, 'hafta_ici' => false, _ => esas?.haftaSonu },
      sunucudan: sunucudan,
    );
  }

  static String? _temiz(Object? s, int enCok) {
    if (s is! String) return null;
    final t = s.replaceAll(RegExp(r'[\x00-\x1f\x7f]+'), ' ').trim();
    // Çocuğa giden metinde bağlantı olmaz
    return t.isEmpty || t.length > enCok || RegExp(r'https?:|www\.', caseSensitive: false).hasMatch(t) ? null : t;
  }

  /// Sunucudakiler aynı kodlu yerleşik metnin yerini alır, yenileri eklenir. Sunucu tek başına yetecek kadar metin
  /// (30, en az 8'i bulmaca) gönderdiyse yalnızca onlar kullanılır: panelde kapatılan metin yerleşikten geri gelmesin.
  static List<Kalip> birlestir(List<Kalip> yerlesik, Object? sunucu) {
    final l = {for (final k in yerlesik) k.kod: k}, gelen = <String, Kalip>{};
    if (sunucu is List) {
      for (final h in sunucu.take(300)) {
        final k = coz(h, esas: h is Map ? l[h['kod']] : null, sunucudan: true);
        if (k != null) gelen[k.kod] = k;
      }
    }
    final yeter = gelen.length >= 30 && gelen.values.where((k) => k.hedef == Hedef.bulmaca).length >= 8;
    return [...(yeter ? gelen : {...l, ...gelen}).values];
  }

  static List<Kalip> listeCoz(String json) => [for (final h in jsonDecode(json) as List) ?coz(h)];

  /// Bu bağlamda söylenebilir mi?
  bool uygun(Baglam b) {
    final t = '$baslik $metin';
    return !(t.contains('{ada}') && b.ada == null) && !((t.contains('{kalan}') || hedef == Hedef.cikartma) && b.kalan == null) && !(islem == 'x' && b.sinif < 2);
  }
}

/// Metinlerin doldurulduğu bilgiler. Telefondan çıkmaz.
class Baglam {
  const Baglam({this.sinif = 1, this.ada, this.kalan, this.takmaAd});
  final int sinif;

  /// Bitirilmemiş sıradaki durak; hepsi bittiyse null
  final String? ada;

  /// Çıkartma sayfası dolmak üzereyse (1 ya da 2 boş yer) kalan yer
  final int? kalan;

  /// Yalnızca ebeveyn açtıysa dolu; kilit ekranında görünür
  final String? takmaAd;
}

class PlanliBildirim {
  const PlanliBildirim({required this.zaman, required this.sira, required this.kod, required this.baslik, required this.metin, this.hedef = Hedef.harita, this.karakter = KarakterTuru.kedi, this.islem, this.a, this.b});
  final DuvarSaati zaman;

  /// O günün kaçıncı hatırlatması
  final int sira;
  final String kod, baslik, metin;
  final Hedef hedef;
  final KarakterTuru karakter;
  final String? islem;
  final int? a, b;

  String get gun => gunYazi(zaman);

  /// Gün ve sıradan türer: yeniden planlanınca aynı bildirimin üstüne yazılır
  int get id => gunNo(zaman) * 10 + sira;
  static int gunNo(DuvarSaati z) => DateTime.utc(z.year, z.month, z.day).millisecondsSinceEpoch ~/ Duration.millisecondsPerDay;

  int? get cevap => switch (islem) { '+' => a! + b!, '-' => a! - b!, 'x' => a! * b!, _ => null };

  Map<String, dynamic> toJson() => {'z': zaman.toIso8601String(), 's': sira, 'k': kod, 'bs': baslik, 'm': metin, 'h': hedef.name, 'kr': karakter.name, if (islem != null) ...{'i': islem, 'a': a, 'b': b}};
  String get yuk => jsonEncode(toJson());

  /// Bozuk ya da eski biçimli yük null olur
  static PlanliBildirim? coz(Object? j) {
    try {
      final m = j is String ? jsonDecode(j) as Map : j! as Map;
      final z = DateTime.parse(m['z'] as String);
      final p = PlanliBildirim(
        zaman: DateTime.utc(z.year, z.month, z.day, z.hour, z.minute),
        sira: m['s'] as int,
        kod: m['k'] as String,
        baslik: m['bs'] as String,
        metin: m['m'] as String,
        hedef: Hedef.values.byName(m['h'] as String),
        karakter: KarakterTuru.values.byName(m['kr'] as String),
        islem: m['i'] as String?,
        a: m['a'] as int?,
        b: m['b'] as int?,
      );
      return p.hedef == Hedef.bulmaca && p.cevap == null ? null : p;
    } catch (_) {
      return null;
    }
  }

  @override
  bool operator ==(Object other) => other is PlanliBildirim && other.yuk == yuk;
  @override
  int get hashCode => yuk.hashCode;
}

/// Bulmacanın sayıları: cevap sınıfın düzeyinde ve sıfırdan büyüktür
(int, int) bulmacaSayilari(String islem, int sinif, Random r) {
  final ust = const [10, 20, 50, 100][sinif.clamp(1, 4) - 1];
  switch (islem) {
    case 'x':
      final u = const [3, 5, 6, 9][sinif.clamp(1, 4) - 1];
      return (2 + r.nextInt(u - 1), 2 + r.nextInt(u - 1));
    case '-':
      final a = ust ~/ 2 + r.nextInt(ust ~/ 2 + 1);
      return (a, 2 + r.nextInt(min(a - 3, ust ~/ 2)));
    default:
      final a = max(2, ust ~/ 5) + r.nextInt(ust ~/ 2 - 1), b = 2 + r.nextInt(max(1, min(ust ~/ 2, ust - a) - 1));
      return (min(a, ust - b), b);
  }
}

class HatirlatmaAyari {
  const HatirlatmaAyari({required this.haftaIci, required this.haftaSonu});
  final List<int> haftaIci, haftaSonu;
}

/// Önümüzdeki [planGunu] günün hatırlatmaları.
///
/// [gecmis]: önceki plan. Geçmişte kalanlar gönderilmiş sayılır ve metinleri iki hafta yinelenmez;
/// gelecektekiler, hâlâ geçerliyse aynı metinle korunur.
/// [bugunEnCok]: bugün en çok kaç hatırlatma kalsın (çocuk oynadıysa 0; kardeşi oynamadıysa 1: günün sonuncusu).
List<PlanliBildirim> planla({
  required DuvarSaati simdi,
  required HatirlatmaAyari ayar,
  required List<Kalip> kaliplar,
  required Baglam baglam,
  List<PlanliBildirim> gecmis = const [],
  int bugunEnCok = enCokGunluk,
}) {
  final bugun = DateTime.utc(simdi.year, simdi.month, simdi.day), bugunNo = PlanliBildirim.gunNo(simdi);
  final sinir = simdi.add(const Duration(minutes: enYakinDakika));
  final yerler = <({DuvarSaati zaman, int sira})>[];
  for (var g = 0; g < planGunu; g++) {
    final gun = bugun.add(Duration(days: g)), hs = haftaSonuMu(gun), aralik = saatAraligi(haftaSonu: hs);
    final gunluk = [
      for (final (i, d) in (hs ? ayar.haftaSonu : ayar.haftaIci).take(enCokGunluk).indexed)
        if (d >= aralik.ilk && d <= aralik.son && !gun.add(Duration(minutes: d)).isBefore(sinir)) (zaman: gun.add(Duration(minutes: d)), sira: i),
    ];
    yerler.addAll(g > 0 ? gunluk : gunluk.skip(max(0, gunluk.length - bugunEnCok)));
  }
  if (yerler.length > enCokBekleyen) yerler.length = enCokBekleyen;

  final koda = {for (final k in kaliplar) k.kod: k};
  // Söylenmiş ve söylenecek metinler ile günleri
  final metinGunleri = <String, List<int>>{}, kodGunleri = <String, List<int>>{};
  void isle(PlanliBildirim p) {
    final n = PlanliBildirim.gunNo(p.zaman);
    (metinGunleri[_sade(p.metin)] ??= []).add(n);
    (kodGunleri[p.kod] ??= []).add(n);
  }

  bool uzak(List<int>? gunler, int n, int enAz) => gunler == null || gunler.every((g) => (g - n).abs() >= enAz);

  for (final p in gecmis) {
    if (!p.zaman.isAfter(simdi) && bugunNo - PlanliBildirim.gunNo(p.zaman) < planGunu) isle(p);
  }
  final eski = {
    for (final p in gecmis)
      if (p.zaman.isAfter(simdi)) p.id: p,
  };
  final sonuc = <int, PlanliBildirim>{};
  for (final y in yerler) {
    final e = eski[PlanliBildirim.gunNo(y.zaman) * 10 + y.sira], k = koda[e?.kod];
    if (e == null || k == null || e.zaman != y.zaman || !_gunuUygun(k, y.zaman) || !k.uygun(baglam) || k.islem != e.islem) continue;
    final p = _doldur(k, y.zaman, y.sira, baglam, e.a, e.b), n = PlanliBildirim.gunNo(p.zaman);
    if (!uzak(metinGunleri[_sade(p.metin)], n, planGunu) || (k.islem != null && !_duzeyde(p, baglam.sinif))) continue;
    isle(p);
    sonuc[p.id] = p;
  }

  for (final y in yerler) {
    final n = PlanliBildirim.gunNo(y.zaman), id = n * 10 + y.sira;
    if (sonuc.containsKey(id)) continue;
    // Gün ve sıradan türeyen tohum: aynı girdiyle hep aynı plan çıkar
    final r = Random(id);
    final dilim = Dilim.saatten(y.zaman.hour * 60 + y.zaman.minute);
    final ayniGun = [for (final p in [...sonuc.values, ...gecmis]) if (PlanliBildirim.gunNo(p.zaman) == n) p];
    final bulmacaVar = ayniGun.any((p) => p.hedef == Hedef.bulmaca);
    PlanliBildirim? secilen;
    var enIyi = double.negativeInfinity;
    for (final k in kaliplar) {
      if (!k.uygun(baglam) || !_gunuUygun(k, y.zaman) || (k.dilim != Dilim.herhangi && k.dilim != dilim)) continue;
      // Aynı bulmaca bir hafta sonra başka sayılarla sorulabilir; öteki metinler iki hafta beklenir
      final taze = uzak(kodGunleri[k.kod], n, planGunu);
      if (!taze && (k.islem == null || !uzak(kodGunleri[k.kod], n, 7))) continue;
      final (a, b) = k.islem == null ? (null, null) : bulmacaSayilari(k.islem!, baglam.sinif, r);
      final p = _doldur(k, y.zaman, y.sira, baglam, a, b);
      if (!uzak(metinGunleri[_sade(p.metin)], n, planGunu)) continue;
      final puan = r.nextDouble() +
          (taze ? 1.8 : 0) +
          (k.sunucudan ? 1.5 : 0) +
          (k.dilim == dilim ? .6 : 0) +
          (k.haftaSonu != null ? .8 : 0) +
          // Günde bir bulmaca; kalanı davet, ada ya da çıkartma
          ((k.hedef == Hedef.bulmaca) != bulmacaVar ? 2.4 : 0) +
          (ayniGun.any((e) => e.karakter == k.karakter) ? 0 : .5);
      if (puan > enIyi) {
        enIyi = puan;
        secilen = p;
      }
    }
    // Söylenecek yeni bir şey kalmadıysa yinelemek yerine susulur
    if (secilen == null) continue;
    isle(secilen);
    sonuc[id] = secilen;
  }
  return sonuc.values.toList()..sort((x, y) => x.zaman.compareTo(y.zaman));
}

/// Sonraki planlama için saklanacak geçmiş
List<PlanliBildirim> gecmisiGuncelle(List<PlanliBildirim> gecmis, List<PlanliBildirim> plan, DuvarSaati simdi) => [
      for (final p in gecmis)
        if (!p.zaman.isAfter(simdi) && PlanliBildirim.gunNo(simdi) - PlanliBildirim.gunNo(p.zaman) < planGunu) p,
      ...plan,
    ];

bool _gunuUygun(Kalip k, DuvarSaati g) => k.haftaSonu == null || k.haftaSonu == haftaSonuMu(g);

/// Çocuk sınıf değiştirdiyse eski bulmacanın sayıları da yenilenir
bool _duzeyde(PlanliBildirim p, int sinif) => p.islem == 'x' ? max(p.a!, p.b!) <= const [3, 5, 6, 9][sinif.clamp(1, 4) - 1] : max(p.a!, p.cevap!) <= const [10, 20, 50, 100][sinif.clamp(1, 4) - 1];

String _sade(String s) => s.toLowerCase().replaceAll(RegExp(r'\s+'), ' ').trim();

PlanliBildirim _doldur(Kalip k, DuvarSaati z, int sira, Baglam b, int? sa, int? sb) {
  String yaz(String s) => s.replaceAll('{a}', '$sa').replaceAll('{b}', '$sb').replaceAll('{ada}', b.ada ?? '').replaceAll('{kalan}', '${b.kalan}');
  final metin = yaz(k.metin);
  return PlanliBildirim(
    zaman: z,
    sira: sira,
    kod: k.kod,
    baslik: yaz(k.baslik),
    metin: b.takmaAd == null ? metin : 'Merhaba ${b.takmaAd}! $metin',
    hedef: k.hedef,
    karakter: k.karakter,
    islem: k.islem,
    a: sa,
    b: sb,
  );
}
