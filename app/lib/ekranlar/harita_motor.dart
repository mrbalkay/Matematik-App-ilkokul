// Haritanın hareket motoru: tek saat, sürprizler, durak tepkileri, parçacıklar ve karakterin yolculuğu.
// Ölçüler "sanal birim"dir: telefon genişliği 390 birim; ekrana [Yerlesim.s] ile büyütülür.

import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../cekirdek/mufredat.dart';
import '../cekirdek/ses.dart';
import 'harita_cizim.dart';

/// Durakların ve yolun yerleri
class Yerlesim {
  Yerlesim(this.genislik, this.gorunenBoy, this.sinif) : s = (genislik / 390).clamp(.9, 1.5), w = genislik / (genislik / 390).clamp(.9, 1.5) {
    final v = gorunenBoy / s;
    final ust = sinif == 3 ? 150.0 : 112.0, alt = sinif == 2 ? 184.0 : 168.0;
    aralik = max(const [126.0, 132.0, 148.0, 148.0][sinif - 1], (v - alt - ust) / (adet - 1));
    h = alt + ust + aralik * (adet - 1);
    duraklar = [for (var i = 0; i < adet; i++) Offset(w * _x[i % 6], h - alt - aralik * i)];
    for (var i = 0; i < adet - 1; i++) {
      final a = duraklar[i], b = duraklar[i + 1], dx = b.dx - a.dx;
      final parca = Path()
        ..moveTo(a.dx, a.dy)
        ..cubicTo(a.dx + dx * .9, a.dy - 2, b.dx + dx * .06, a.dy - aralik * .42, b.dx, b.dy);
      final m = parca.computeMetrics().first;
      final n = (m.length / 21).round();
      noktalar.add([for (var k = 1; k < n; k++) m.getTangentForOffset(m.length * k / n)!.position]);
      acilar.add([for (var k = 1; k < n; k++) m.getTangentForOffset(m.length * k / n)!.vector.direction]);
    }
  }

  static const _x = [.3, .7, .29, .71, .3, .69];

  final double genislik, gorunenBoy;
  final int sinif;

  /// Haritadaki durak sayısı
  late final int adet = dunyaBul(sinif).adalar.length;

  /// Sanal birimden ekrana çarpan; sanal genişlik ve yükseklik
  final double s, w;
  late final double aralik, h;
  late final List<Offset> duraklar;

  /// i. duraktan i+1. durağa giden noktalar (duraklar hariç) ve yönleri
  final List<List<Offset>> noktalar = [];
  final List<List<double>> acilar = [];

  /// Boş taraf: i. durağın karşısındaki sürpriz yeri
  Offset bosYer(int i) => Offset(i.isEven ? w - max(60, w * .15) : max(58, w * .15), duraklar[i].dy + (sinif == 4 ? 15 : (i.isEven ? 8 : (sinif == 3 ? -24 : -14))));

  /// Karakterin durakta bastığı nokta
  Offset basilan(int i) => duraklar[i] + Offset(22, zeminY);

  double get zeminY => switch (sinif) {
    3 => -34,
    4 => -6,
    _ => 0,
  };
}

/// Dokununca tepki veren harita canlısı ya da nesnesi
class Surpriz {
  Surpriz(this.etiket, this.ev, this.ciz, {this.r = 42, this.ses = Efekt.hop, this.sure = 1.6, this.konum, this.pufRenk, this.cizAlani = 90});

  final String etiket;
  final Offset ev;

  /// (tuval, ortam saati, dokunmadan beri geçen süre ya da -1); tuval ev/konum noktasına taşınmıştır
  final void Function(Canvas c, double t, double y) ciz;
  final double r, sure, cizAlani;
  final Efekt ses;
  final Color? pufRenk;

  /// Gezen nesnelerde o anki yer
  final Offset Function(double t)? konum;
  double _bas = -1;

  Offset yer(double t) => konum?.call(t) ?? ev;
  double yas(double simdi) => _bas < 0 || simdi - _bas > sure ? -1 : simdi - _bas;

  /// Tepkiyi başlatır. Hızlı dokunuşlarda hareket baştan başlayıp sıçramasın diye arası çok kısaysa false
  bool basla(double simdi) {
    final y = yas(simdi);
    if (y >= 0 && y < .35) return false;
    _bas = simdi;
    Ses.cal(ses);
    return true;
  }
}

enum PufTuru { toz, damla, yildiz }

class _Puf {
  _Puf(this.p, this.bas, this.renk, this.tur, this.adet, this.boy, this.tohum);
  final Offset p;
  final double bas, boy;
  final Color renk;
  final PufTuru tur;
  final int adet, tohum;
}

class Motor extends ChangeNotifier {
  Motor(this.yer, this.surprizler, {required this.az, required this.durak});

  final Yerlesim yer;
  final List<Surpriz> surprizler;
  bool az;

  /// Ortam saati: "hareketi azalt" açıkken bu anda donar (bütün çizimler bu anda güzel görünür)
  double t = 10;
  double simdi = 0;
  double _bitis = 0;

  /// Karakterin durduğu durak
  int durak;

  late final _durakBas = List.filled(yer.adet, -9.0);
  late final _acilisBas = List.filled(yer.adet, -9.0);
  final _pufler = <_Puf>[];

  // Yolculuk
  List<Offset>? _adimlar;
  double _yolBas = 0, _adimSure = .28;
  int _basilanAdim = 0;
  VoidCallback? _varinca;
  bool yuruyor = false;
  double _inis = -9;

  bool get canli => !az || simdi < _bitis || yuruyor;
  VoidCallback? uyandir;

  void _surdur(double sure) {
    _bitis = max(_bitis, simdi + sure);
    uyandir?.call();
  }

  void ilerle(double dt) {
    simdi += dt;
    if (!az) t += dt;
    _pufler.removeWhere((p) => simdi - p.bas > .9);
    if (_gecikmeli.isNotEmpty) {
      for (final g in _gecikmeli.where((g) => simdi >= g.$1).toList()) {
        _gecikmeli.remove(g);
        puf(yer.basilan(g.$2) + const Offset(0, -16), renk: const Color(0xFFFFC928), tur: PufTuru.yildiz, adet: 14, boy: 78);
        Ses.cal(Efekt.yildiz);
      }
    }
    if (yuruyor) _yuru();
    notifyListeners();
  }

  // --- Giriş: duraklar sırayla büyür
  double girisOlcek(int i) {
    if (az) return 1;
    final v = ((simdi - .1 - i * .05) / .5).clamp(0.0, 1.0);
    return Curves.easeOutBack.transform(v);
  }

  double durakYas(int i) => simdi - _durakBas[i] > 2 ? -1 : simdi - _durakBas[i];
  double acilisYas(int i) => simdi - _acilisBas[i];

  void durakTepki(int i) {
    _durakBas[i] = simdi;
    _surdur(1.4);
  }

  void acilis(int i, double gecikme) {
    _acilisBas[i] = simdi + gecikme;
    _surdur(gecikme + 1.6);
    _gecikmeli.add((simdi + gecikme + .25, i));
  }

  final _gecikmeli = <(double, int)>[];

  void puf(Offset p, {Color renk = Colors.white, PufTuru tur = PufTuru.toz, int adet = 7, double boy = 30}) {
    if (_pufler.length > 24) _pufler.removeAt(0);
    _pufler.add(_Puf(p, simdi, renk, tur, adet, boy, _pufler.length + adet));
    _surdur(1);
  }

  /// Dokunulan yerdeki sürprizi bulur ve oynatır
  Surpriz? dokun(Offset p) {
    Surpriz? en;
    var uzak = double.infinity;
    for (final x in surprizler) {
      final d = (x.yer(t) - p).distance;
      if (d < x.r && d < uzak) {
        en = x;
        uzak = d;
      }
    }
    if (en != null) oynat(en);
    return en;
  }

  void oynat(Surpriz x) {
    if (!x.basla(simdi)) return;
    if (x.pufRenk != null) puf(x.yer(t), renk: x.pufRenk!, tur: PufTuru.yildiz, adet: 8, boy: 44);
    _surdur(x.sure);
  }

  // --- Yolculuk
  /// [hedef] durağına sekerek gider; zaten oradaysa yerinde sevinç zıplaması yapar
  void git(int hedef, VoidCallback varinca) {
    final a = yer.basilan(durak), b = yer.basilan(hedef);
    final ara = <Offset>[];
    if (hedef > durak) {
      for (var i = durak; i < hedef; i++) {
        ara.addAll(yer.noktalar[i]);
        if (i + 1 < hedef) ara.add(yer.basilan(i + 1));
      }
    } else {
      for (var i = durak - 1; i >= hedef; i--) {
        ara.addAll(yer.noktalar[i].reversed);
        if (i > hedef) ara.add(yer.basilan(i));
      }
    }
    _varinca = varinca;
    _basilanAdim = 0;
    _yolBas = simdi;
    yuruyor = true;
    if (az) {
      _adimlar = [a, b];
      _adimSure = .3;
    } else {
      // Duraklara çok yakın noktalar atlanır, uzun yolda adımlar büyür
      ara.removeWhere((p) => (p - a).distance < 34 || (p - b).distance < 34);
      final n = (ara.length / 2).ceil().clamp(0, 9);
      _adimlar = [a, for (var k = 0; k < n; k++) ara[((k + .5) * ara.length / n).floor()], b];
      _adimSure = hedef == durak ? .42 : max(.2, .3 - n * .01);
    }
    durak = hedef;
    uyandir?.call();
  }

  void _yuru() {
    final l = _adimlar!, v = (simdi - _yolBas) / _adimSure, k = v.floor();
    while (_basilanAdim < min(k, l.length - 1)) {
      _basilanAdim++;
      _inis = simdi;
      final son = _basilanAdim == l.length - 1, p = l[_basilanAdim];
      if (!az) {
        puf(p, renk: _pufRenk, tur: yer.sinif == 1 && !son ? PufTuru.damla : PufTuru.toz, adet: son ? 9 : 6, boy: son ? 42 : 26);
        Ses.cal(son ? Efekt.dus : Efekt.hop, ses: .45);
      }
    }
    if (v >= l.length - 1 + (az ? 0 : 1.1)) {
      yuruyor = false;
      _adimlar = null;
      final f = _varinca;
      _varinca = null;
      f?.call();
    }
  }

  Color get _pufRenk => switch (yer.sinif) {
    1 => const Color(0xFFD9F6FF),
    2 => const Color(0xFFFFF0C4),
    3 => const Color(0xFFFFE48A),
    _ => Colors.white,
  };

  /// Karakterin ayak noktası, yerden yüksekliği, esnemesi ve eğimi
  ({Offset p, double yukari, double esne, double egim}) get karakter {
    final l = _adimlar;
    final inis = simdi - _inis;
    var esne = inis < .6 ? .2 * exp(-7 * inis) * cos(18 * inis) : 0.0;
    if (!yuruyor || l == null) {
      final d = durakYas(durak);
      final giris = az ? 1.0 : ((simdi - .35) / .45).clamp(0.0, 1.0);
      if (giris < 1) return (p: yer.basilan(durak) + _durakKayma(durak), yukari: 190 * (1 - giris * giris), esne: -.12 * (1 - giris), egim: 0);
      if (!az && simdi - .8 < .6) esne += .2 * exp(-7 * max(0.0, simdi - .8)) * cos(18 * max(0.0, simdi - .8));
      return (p: yer.basilan(durak) + _durakKayma(durak), yukari: 0, esne: esne + .05 * sal(d), egim: 0);
    }
    final v = (simdi - _yolBas) / _adimSure, k = v.floor();
    if (k >= l.length - 1) return (p: l.last, yukari: 0, esne: esne, egim: 0);
    final u = v - k, a = l[k], b = l[k + 1];
    if (az) return (p: Offset.lerp(a, b, yumusak(u))!, yukari: 0, esne: 0, egim: 0);
    final dx = b.dx - a.dx;
    final boy = k == l.length - 2 ? 44.0 : 26.0;
    return (p: Offset.lerp(a, b, u)!, yukari: boy * 4 * u * (1 - u), esne: -.13 * sin(pi * u) + (u < .15 ? .1 * (1 - u / .15) : 0), egim: (dx / 60).clamp(-1.0, 1.0) * .16 * sin(pi * u));
  }

  Offset _durakKayma(int i) => durakKayma(i);

  /// Durakların kendi küçük salınımı (sudaki ada, uzaydaki gezegen)
  Offset durakKayma(int i) => switch (yer.sinif) {
    1 => Offset(0, 2.2 * sin(t * 1.5 + i * 1.7)),
    3 => Offset(1.5 * sin(t * .9 + i), 3.2 * sin(t * 1.1 + i * 2)),
    _ => Offset.zero,
  };

  void pufleriCiz(Canvas c) {
    for (final p in _pufler) {
      final v = (simdi - p.bas) / .9;
      if (v < 0 || v >= 1) continue;
      final r = Random(p.tohum), yolu = Curves.easeOutCubic.transform(v);
      for (var i = 0; i < p.adet; i++) {
        final a = p.tur == PufTuru.yildiz ? 2 * pi * (i + r.nextDouble() * .6) / p.adet : pi + pi * (i + .5) / p.adet;
        final h = p.boy * (.6 + .5 * r.nextDouble());
        final q = p.p + Offset(cos(a) * h * yolu, sin(a) * h * (p.tur == PufTuru.toz ? .35 : .9) * yolu + (p.tur == PufTuru.damla ? 46 * v * v : 0));
        switch (p.tur) {
          case PufTuru.toz:
            c.da(q.dx, q.dy, 6.5 * (1 - v), p.renk);
          case PufTuru.damla:
            c.da(q.dx, q.dy, 3.8 * (1 - v * v), p.renk);
          case PufTuru.yildiz:
            c.yildiz(q.dx, q.dy, 7 * (1 - v * v) + .1, p.renk);
        }
      }
    }
  }
}
