// Çarpım roketi: çarpmada yıldız sıraları (ya da onluk-birlik blokları) yakıttır, bölmede yıldızlar
// roketlere eşit paylaştırılır. Çizim roket_cizim.dart içindedir.

import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../cekirdek/ses.dart';
import '../cekirdek/sorular.dart';
import '../cekirdek/tema.dart';
import '../karakterler/karakter.dart';
import 'sahne.dart';
import 'tren_hayvan.dart';
import 'tren_ortak.dart';

part 'roket_cizim.dart';

class RoketSahnesi extends Sahne {
  const RoketSahnesi({super.key, required super.soru, required super.onYanit, required super.ipucu, required super.tur, required super.kiyafet});

  @override
  State<RoketSahnesi> createState() => _RoketSahnesiState();
}

enum _Yakit { yildiz, onluk, birlik, paket }

/// Bir yerden depoya ya da rokete uçan yakıt
class _Ucus {
  _Ucus(this.tip, this.p0, this.p1, this.basla, this.sure, this.boyut, {this.sonBoyut = .6, this.metin, this.varinca, this.kavis = 1});
  final _Yakit tip;
  final Offset p0, p1;
  final double basla, sure, boyut, sonBoyut, kavis;
  final String? metin;
  final VoidCallback? varinca;
}

/// Yıldız sırası ya da onluk/birlik bloğu
class _Sira {
  _Sira(this.deger, this.parca);

  /// Depoya kattığı sayı ve uçan parça sayısı
  final int deger, parca;
  double? gidis;
  int? toplam;
  final zip = Yay(sertlik: 300, sonum: 11);
}

class _Bidon {
  _Bidon(this.deger);
  final int deger;
  final zip = Yay(sertlik: 320, sonum: 12);
  final egim = Yay(sertlik: 240, sonum: 8);
  final calkanti = Yay(sertlik: 90, sonum: 3);
}

/// Bölmedeki küçük roket
class _Mini {
  int aldi = 0;
  final zip = Yay(sertlik: 300, sonum: 10);
  final bas = Yay(sertlik: 190, sonum: 13);
}

class _ROlcu {
  _ROlcu(this.boy, Soru s, this.sutun, this.satir, this.rafSatir, this.rafSutun) {
    final w = boy.width, h = boy.height;
    bidonH = (h * .21).clamp(70.0, 150.0);
    bidonUst = h - bidonH - max(10, h * .025);
    serit = h * .14;
    final alan = bidonUst - serit;
    rs = min((alan + serit * .22) / 306, w * .37 / 136);
    roket = Offset(max(8 + 68 * rs, w * .19), bidonUst - 20 * rs - 262 * rs);
    final sol = roket.dx + 68 * rs + w * .025;
    panel = Rect.fromLTRB(sol, serit + 4, w - w * .03, bidonUst - 12);
    final a = max(1, s.a), b = max(1, s.b);
    siraAdim = min(panel.height / a, panel.height * .27);
    yildizAdim = min((panel.width - siraAdim * .3) / b, siraAdim * .88);
    yildizR = min(yildizAdim * .4, siraAdim * .29);
    // Bölme: yığın üstte, roketler altta
    yigin = Rect.fromLTRB(w * .05, serit + 2, w * .95, serit + alan * .32);
    final bolge = Rect.fromLTRB(w * .02, yigin.bottom + alan * .035, w * .98, bidonUst - 8);
    hucre = Size(min(bolge.width / sutun, w * .34), bolge.height / satir);
    bolgeUst = bolge.top;
    rafR = min(hucre.width * .94 / 5 / 2.15, hucre.height * .13);
    ms = min((hucre.height * .97 - rafSatir * rafR * 2.1) / 96, hucre.width * .8 / 64);
  }
  final Size boy;
  final int sutun, satir, rafSatir, rafSutun;
  late final double bidonH, bidonUst, serit, rs, siraAdim, yildizAdim, yildizR, bolgeUst, rafR, ms;

  /// Roketin burun ucu
  late final Offset roket;
  late final Rect panel, yigin;
  late final Size hucre;

  Rect bidon(int i, int n) {
    final pay = boy.width * .03, en = (boy.width - pay * (n + 1)) / n;
    return Rect.fromLTWH(pay + i * (en + pay), bidonUst, en, bidonH);
  }

  Offset get depo => roket + Offset(0, 181 * rs);
  Offset get cam => roket + Offset(0, 112 * rs);
  Offset get egzoz => roket + Offset(0, 268 * rs);
  Offset get ay => Offset(max(30.0, boy.width * .085), serit * .5);
  Offset get gezegen => Offset(boy.width * .87, serit * .5);
  double get gokR => min(serit * .34, boy.width * .085);

  Rect sira(int i, int a, int b) {
    final ust = panel.center.dy - siraAdim * a / 2;
    return Rect.fromCenter(center: Offset(panel.center.dx, ust + siraAdim * (i + .5)), width: b * yildizAdim + siraAdim * .3, height: siraAdim * .86);
  }

  Offset yildiz(int i, int j, int a, int b) {
    final r = sira(i, a, b);
    return Offset(r.center.dx + (j - (b - 1) / 2) * yildizAdim, r.center.dy);
  }

  /// Mini roketin tabanı (rafın üstü)
  Offset mini(int j, int b) {
    final sat = j ~/ sutun, satirdaki = sat == satir - 1 ? b - sutun * (satir - 1) : sutun;
    return Offset(boy.width / 2 + (j % sutun - (satirdaki - 1) / 2) * hucre.width, bolgeUst + hucre.height * (sat + 1) - rafSatir * rafR * 2.1 - hucre.height * .03 - max(0, hucre.height * .97 - rafSatir * rafR * 2.1 - 96 * ms) * .5);
  }

  Offset raf(int j, int k, int b) => mini(j, b) + Offset((k % rafSutun - (rafSutun - 1) / 2) * rafR * 2.15, rafR * (1.2 + 2.1 * (k ~/ rafSutun)));
}

class _RoketSahnesiState extends State<RoketSahnesi> with SingleTickerProviderStateMixin, SahneDongusu {
  // Kutlamanın anları (saniye)
  static const _sayimBas = .82, _sayimAdim = .27, _kalkis = 1.63;

  _ROlcu? _o;
  final _r = Random();
  final _parca = Parcaciklar(150);
  final _ucuslar = <_Ucus>[];

  late final List<_Bidon> _bidonlar = [for (final s in widget.soru.secenekler) _Bidon(s)];
  late final bool _bolme = widget.soru.bolme;

  /// Çarpmada b > 10: onluk ve birlik blokları
  late final bool _blok = !_bolme && widget.soru.b > 10;

  /// Bölmede a <= 40: tek tek yıldız; değilse çubuk modeli
  late final bool _tekTek = widget.soru.a <= 40;

  /// Tek onluk bloğu (8 × 30): blok cevabın kendisidir. Bu yüzden onluklar sayılır, sıfırı çocuk koyar.
  late final bool _tekBlok = _blok && widget.soru.b % 10 == 0;
  String get _blokYazi => '${widget.soru.a * (widget.soru.b ~/ 10)} onluk';
  late final List<_Sira> _siralar;
  late final List<_Mini> _miniler;
  late final List<Hayvan> _yolcular;

  final _roketZip = Yay(sertlik: 260, sonum: 9), _roketEgim = Yay(sertlik: 170, sonum: 7);
  final _seviye = Yay(sertlik: 90, sonum: 12), _sayiNabiz = Yay(sertlik: 260, sonum: 11), _yiginZip = Yay(sertlik: 280, sonum: 10);
  final _tavsan = Yay(sertlik: 190, sonum: 11), _ufoZip = Yay(sertlik: 200, sonum: 9);

  bool _kilit = false;
  double? _dogruAn, _elAn;
  int _secilen = -1;

  /// Depodaki ara toplam
  int _toplam = 0;
  int _yiginda = 0, _planlanan = 0;
  double _dagitimSonu = 0;
  double _halka = 0, _halkaHiz = .5, _isinAn = -9, _kayanAn = 2.5, _tuttu = 0, _puf = 1;
  Offset _kayanYer = Offset.zero;

  @override
  void initState() {
    super.initState();
    final s = widget.soru, onlar = s.b ~/ 10 * 10;
    _siralar = _bolme
        ? []
        : _blok
            ? [_Sira(s.a * onlar, s.a), if (s.b > onlar) _Sira(s.a * (s.b - onlar), s.a)]
            : [for (var i = 0; i < s.a; i++) _Sira(s.b, s.b)];
    _miniler = [for (var i = 0; i < (_bolme ? s.b : 0); i++) _Mini()];
    _yiginda = _planlanan = _bolme ? s.a : 0;
    final surucu = hayvanOlarak(widget.tur);
    _yolcular = [surucu, ...Hayvan.values.where((e) => e != surucu)];
    if (widget.ipucu) _yardim();
  }

  @override
  void didUpdateWidget(RoketSahnesi eski) {
    super.didUpdateWidget(eski);
    if (widget.ipucu && !eski.ipucu) _yardim();
  }

  /// İlk adımı gösterir, kalanı çocuğa bırakır: el nereye dokunulacağını işaret eder
  void _yardim() {
    sonra(1.0, () {
      if (_kilit) return;
      if (_tekBlok) {
        // Başlık "8 × 3 onluk" olmuştur: blok zıplayıp göze çarpar
        _siralar.first.zip.it(4);
        uyandir();
      } else if (_bolme) {
        if (_planlanan == widget.soru.a) _dagit(kendiliginden: true);
      } else if (_siralar.every((s) => s.gidis == null)) {
        _siraUcur(0, kendiliginden: true);
      }
    });
    sonra(2.1, () => _elAn = t);
  }

  void _yerlestir(Size s) {
    if (_o?.boy == s) return;
    final q = widget.soru, b = max(1, q.b), satir = b <= 5 ? 1 : 2;
    final enCok = q.secenekler.fold(q.cevap, max);
    _o = _ROlcu(s, q, (b / satir).ceil(), satir, _bolme && _tekTek ? (enCok / 5).ceil() : 0, min(5, max(1, enCok)));
  }

  @override
  bool get suruyor =>
      _ucuslar.isNotEmpty ||
      !_parca.bos ||
      (_dogruAn != null && t < _dogruAn! + 2.6) ||
      t - _isinAn < 2.4 ||
      [_roketZip, _roketEgim, _seviye, _sayiNabiz, _yiginZip, _tavsan, _ufoZip].any((y) => !y.sakin) ||
      _bidonlar.any((b) => !b.zip.sakin || !b.egim.sakin || !b.calkanti.sakin) ||
      _siralar.any((s) => !s.zip.sakin) ||
      _miniler.any((m) => !m.zip.sakin || !m.bas.sakin);

  /// Kalkış oranı; 0 yerde
  double get _yukselme {
    final d = _dogruAn;
    if (d == null) return 0;
    final k = oran(t, d + _kalkis, .9);
    return az ? Curves.easeOut.transform(k) * .1 : pow(k, 2.3) * 1.25;
  }

  double _miniYukselme(int j) {
    final d = _dogruAn;
    if (d == null) return 0;
    final k = oran(t, d + _kalkis - .12 + (j % 3) * .09 + (j ~/ 3) * .04, .8);
    return az ? Curves.easeOut.transform(k) * .03 : pow(k, 2.2) * 1.2;
  }

  double get _alev {
    final d = _dogruAn;
    return d == null ? 0 : oran(t, d + _kalkis - .42, .4);
  }

  @override
  void adim(double dt) {
    final o = _o;
    if (o == null) return;
    for (final y in [_roketZip, _roketEgim, _seviye, _sayiNabiz, _yiginZip, _tavsan, _ufoZip]) {
      y.adim(dt);
    }
    for (final b in _bidonlar) {
      b.zip.adim(dt);
      b.egim.adim(dt);
      b.calkanti.adim(dt);
    }
    for (final s in _siralar) {
      s.zip.adim(dt);
    }
    for (final m in _miniler) {
      m.zip.adim(dt);
      m.bas.adim(dt);
    }
    _parca.adim(dt);
    for (var i = 0; i < _ucuslar.length;) {
      final u = _ucuslar[i];
      if (t >= u.basla + u.sure) {
        _ucuslar.removeAt(i);
        u.varinca?.call();
      } else {
        i++;
      }
    }
    if (az) {
      _halka += _halkaHiz.abs() > .6 ? _halkaHiz * dt : 0;
      _halkaHiz *= 1 - dt * 2;
      return;
    }
    _halka += _halkaHiz * dt;
    _halkaHiz += (.5 * (_halkaHiz < 0 ? -1 : 1) - _halkaHiz) * dt * .9;
    if (t > _kayanAn + 1) {
      _kayanAn = t + 2.5 + 4 * _r.nextDouble();
      _kayanYer = Offset(o.boy.width * (.35 + .6 * _r.nextDouble()), o.serit * (.1 + .9 * _r.nextDouble()));
    }
    // Yerdeyken egzozdan arada bir duman çıkar
    _puf -= dt;
    final d = _dogruAn;
    if (_puf <= 0 && d == null) {
      _puf = 1.3 + _r.nextDouble();
      if (!_bolme) _duman(o.egzoz, o.rs, 2, guc: .7);
    }
    if (d != null && _alev > 0 && _puf <= 0) {
      _puf = .035;
      if (_bolme) {
        for (var j = 0; j < _miniler.length; j++) {
          final y = _miniYukselme(j);
          if (y < 1 && (_r.nextInt(3) == 0 || _miniler.length < 4)) _egzozAt(o.mini(j, _miniler.length) - Offset(0, y * o.boy.height), o.ms * .55);
        }
      } else if (_yukselme < 1) {
        _egzozAt(o.egzoz - Offset(0, _yukselme * o.boy.height - 30 * o.rs * _alev), o.rs);
        if (_yukselme < .25) _duman(o.egzoz, o.rs, 2, guc: 1.5);
      }
    }
  }

  void _egzozAt(Offset m, double k) {
    for (var i = 0; i < 2; i++) {
      _parca.ekle(Parcacik(m.dx + (_r.nextDouble() - .5) * 26 * k, m.dy, (_r.nextDouble() - .5) * 90 * k, (170 + 140 * _r.nextDouble()) * k, (8 + 7 * _r.nextDouble()) * k, .3 + .3 * _r.nextDouble(), const [Renk.gunes, Color(0xFFFF9A3D), Renk.nar, Colors.white][_r.nextInt(4)], surtunme: 1));
    }
  }

  void _duman(Offset m, double k, int adet, {double guc = 1, Color renk = const Color(0xFFD9D3F7)}) {
    for (var i = 0; i < adet; i++) {
      final y = i.isEven ? 1.0 : -1.0;
      _parca.ekle(Parcacik(m.dx + y * 12 * k, m.dy + 4 * k, y * (30 + 60 * _r.nextDouble()) * k * guc, -(4 + 22 * _r.nextDouble()) * k, (7 + 5 * _r.nextDouble()) * k * guc, .7 + .4 * _r.nextDouble(), renk, buyume: 12 * k * guc, surtunme: 2.2, saydam: .9));
    }
  }

  // ---- Sayma yardımcıları ----

  /// Yardımın kendi attığı adım, okunmakta olan ipucunu bölmez
  void _sayiSoyle(int n, bool kendiliginden) {
    if (!kendiliginden || !Ses.konusuyor.value) Ses.konus('$n');
  }

  /// Sıranın yıldızları art arda depoya uçar; sonuncusu varınca ara toplam artar
  void _siraUcur(int i, {double gecikme = 0, double aralik = .07, bool kendiliginden = false}) {
    final s = _siralar[i], o = _o;
    if (s.gidis != null || o == null) return;
    final bas = t + gecikme, q = widget.soru, yuk = _siralar.fold(0, (x, e) => x + e.parca);
    s.gidis = bas;
    if (!_kilit) s.zip.it(3);
    for (var j = 0; j < s.parca; j++) {
      final p0 = _blok ? _blokSatir(i, j) : o.yildiz(i, j, q.a, q.b);
      _ucuslar.add(_Ucus(_blok ? (i == 0 ? _Yakit.onluk : _Yakit.birlik) : _Yakit.yildiz, p0, o.depo, bas + j * aralik, .42, _blok ? o.rs * 16 : o.yildizR, kavis: .6 + .8 * ((i + j) % 3) / 2, varinca: () {
        _seviye.hedef = min(1, _seviye.hedef + 1 / yuk);
        _roketZip.it(.7);
        if (!_kilit && j.isEven) Ses.cal(Efekt.yildiz, ses: .25);
        if (j == s.parca - 1 && !_kilit) {
          _toplam += s.deger;
          s.toplam = _toplam;
          s.zip.it(4);
          _sayiNabiz.it(6);
          _tekBlok ? Ses.konus(_blokYazi) : _sayiSoyle(_toplam, kendiliginden);
        }
      }));
    }
    uyandir();
  }

  void _siraDokun(int i) {
    if (_kilit) return;
    _elAn = null;
    if (_siralar[i].gidis != null) {
      // Dolmuş sıra sayısını yeniden söyler
      _siralar[i].zip.it(3.4);
      if (_siralar[i].toplam case final v?) Ses.konus(_tekBlok ? _blokYazi : '$v');
      uyandir();
      return;
    }
    Ses.cal(Efekt.hop, ses: .5);
    _siraUcur(i);
    if (widget.ipucu) sonra(1.6, () => _elAn ??= t);
  }

  /// Blok modelinde bloğun yeri: solda onluklar, sağda birlikler
  Rect _blokAlan(int i) {
    final p = _o!.panel;
    if (_siralar.length == 1) return Rect.fromLTRB(p.left + p.width * .1, p.top, p.right - p.width * .1, p.bottom);
    final x = p.left + p.width * .555;
    return i == 0 ? Rect.fromLTRB(p.left, p.top, x - 3, p.bottom) : Rect.fromLTRB(x + 3, p.top, p.right, p.bottom);
  }

  double get _blokBaslik => min(_o!.panel.height * .17, 64);
  double get _blokAdim => min((_o!.panel.height - _blokBaslik - 16) / widget.soru.a, _o!.panel.height * .115);

  Offset _blokSatir(int i, int j) {
    final a = _blokAlan(i), bos = a.height - _blokBaslik - _blokAdim * widget.soru.a;
    return Offset(a.center.dx, a.top + _blokBaslik + bos * .5 + _blokAdim * (j + .5) - 2);
  }

  /// Her rokete sırayla birer yıldız (ya da büyük sayılarda eşit paket) verir
  void _dagit({bool kendiliginden = false}) {
    final o = _o, b = widget.soru.b;
    if (o == null || _planlanan < b) return;
    final herBiri = _planlanan ~/ b, paket = _tekTek ? 1 : (herBiri >= 10 ? 10 : (herBiri >= 5 ? 5 : 1));
    _planlanan -= paket * b;
    final bas = max(0.0, _dagitimSonu - t);
    _dagitimSonu = t + bas + b * .06;
    _yiginZip.it(-3);
    for (var j = 0; j < b; j++) {
      sonra(bas + j * .06, () {
        if (!_kilit) _ver(j, paket, .44, kendiliginden: kendiliginden);
      });
    }
    if (_planlanan == 0) _elAn = null;
    uyandir();
  }

  void _ver(int j, int paket, double sure, {bool kendiliginden = false}) {
    final o = _o!, m = _miniler[j], b = widget.soru.b, sira = m.aldi;
    final p0 = _tekTek ? _yiginYildiz(max(0, _yiginda - 1)) : Offset(_cubuk.left + _cubuk.width * (j + .5) / b, _cubuk.center.dy);
    _yiginda = max(0, _yiginda - paket);
    m.aldi += paket;
    final p1 = _tekTek ? o.raf(j, sira, b) : o.mini(j, b) - Offset(0, 30 * o.ms);
    _ucuslar.add(_Ucus(_tekTek ? _Yakit.yildiz : _Yakit.paket, p0, p1, t, sure, _tekTek ? _yiginR : 16 * o.ms.clamp(.8, 1.8), sonBoyut: _tekTek ? o.rafR * .86 / _yiginR : .8, metin: '$paket', kavis: .5, varinca: () {
      _gelen[j] += paket;
      m.zip.it(3);
      m.bas.hedef = 1;
      if (!_kilit) Ses.cal(Efekt.yildiz, ses: .25);
      if (j == b - 1 && !_kilit) _sayiSoyle(_gelen[j], kendiliginden);
    }));
  }

  /// Rokete ulaşan yıldızlar (yoldakiler sayılmaz)
  late final _gelen = List.filled(_miniler.length, 0);

  void _yiginDokun() {
    if (_kilit) return;
    _elAn = null;
    _yiginZip.it(3);
    if (_planlanan >= widget.soru.b) {
      Ses.cal(Efekt.hop, ses: .5);
      _dagit();
      if (widget.ipucu) sonra(1.6, () => _planlanan > 0 ? _elAn ??= t : null);
    }
    uyandir();
  }

  Rect get _cubuk {
    final y = _o!.yigin;
    return Rect.fromLTRB(y.left, y.bottom - y.height * .44, y.right, y.bottom - 4);
  }

  /// Yığının tabanındaki yıldız sayısı ve yarıçapı
  late final int _taban = () {
    for (var n = 1;; n++) {
      var top = 0;
      for (var r = 0; r < 4 && n - r > 0; r++) {
        top += n - r;
      }
      if (top >= widget.soru.a) return n;
    }
  }();
  double get _yiginR => min(_o!.yigin.height / 4 / 1.95, _o!.yigin.width * .66 / _taban / 2.05);

  Offset _yiginYildiz(int i) {
    var sat = 0, k = i;
    while (k >= _taban - sat) {
      k -= _taban - sat;
      sat++;
    }
    final y = _o!.yigin, r = _yiginR;
    // Tek satırda kalan yığın da ortalanır
    return Offset(y.left + y.width * .38 + (k - (_taban - sat - 1) / 2) * r * 2.05, y.bottom - r * 1.25 - sat * r * 1.75);
  }

  // ---- Yanıt ----

  void _sec(int i) {
    if (_kilit || _o == null) return;
    final o = _o!, b = _bidonlar[i];
    b.zip.it(3.5);
    b.calkanti.it(4);
    uyandir();
    if (b.deger != widget.soru.cevap) {
      b.egim.it(i.isEven ? 7 : -7);
      // Roket öksürür ve hıçkırır
      _roketZip.it(-3);
      _roketEgim.it(1.6);
      for (final g in const [.12, .5]) {
        sonra(g, () {
          if (_kilit) return;
          _roketZip.it(5);
          _roketEgim.it(g < .3 ? -2.2 : 1.8);
          if (_bolme) {
            for (final (j, m) in _miniler.indexed) {
              m.zip.it(j.isEven ? 3.4 : -3.4);
              _duman(o.mini(j, _miniler.length), o.ms * .6, 2, renk: const Color(0xFF9E96C8));
            }
          } else {
            _duman(o.egzoz, o.rs, 5, guc: 1.25, renk: const Color(0xFF9E96C8));
          }
        });
      }
      Ses.cal(Efekt.hop, ses: .35);
      widget.onYanit(false);
      return;
    }
    _kilit = true;
    _secilen = i;
    _dogruAn = t;
    _elAn = null;
    _puf = 0;
    if (_bolme) {
      _kalaniDagit();
      _parca.sacil(o.bidon(i, _bidonlar.length).center, o.bidonH * .6, adet: 16);
      for (final (j, m) in _miniler.indexed) {
        sonra(.35 + j * .05, () {
          m.bas.hedef = 1;
          m.zip.it(4);
        });
      }
    } else {
      var n = 0;
      for (var j = 0; j < _siralar.length; j++) {
        if (_siralar[j].gidis == null) _siraUcur(j, gecikme: .05 + .045 * n++, aralik: .018);
      }
      sonra(.62, () {
        // Kalan sıralar da sayıma katılır: 4, 8, 12
        for (final e in _siralar.where((e) => e.toplam == null)) {
          _toplam += e.deger;
          e.toplam = _toplam;
          e.zip.it(4);
        }
        _toplam = widget.soru.cevap;
        _seviye.hedef = 1;
        _sayiNabiz.it(8);
        _roketZip.it(4);
        _parca.sacil(o.depo, 52 * o.rs, adet: 14);
      });
    }
    for (var s = 0; s < 3; s++) {
      sonra(_sayimBas + s * _sayimAdim, () => Ses.cal(Efekt.dokun, ses: .6));
    }
    sonra(_kalkis - .35, () => Ses.cal(Efekt.roket));
    widget.onYanit(true);
    setState(() {});
  }

  void _kalaniDagit() {
    final b = widget.soru.b, y = widget.soru.cevap, tum = <(int, int)>[];
    if (_tekTek) {
      for (var k = _miniler.map((m) => m.aldi).reduce(min); k < y; k++) {
        for (var j = 0; j < b; j++) {
          if (_miniler[j].aldi <= k) tum.add((j, 1));
        }
      }
    } else {
      for (var j = 0; j < b; j++) {
        if (_miniler[j].aldi < y) tum.add((j, y - _miniler[j].aldi));
      }
    }
    _planlanan = 0;
    for (final (n, (j, p)) in tum.indexed) {
      sonra(.5 * n / tum.length, () => _ver(j, p, .3));
    }
  }

  // ---- Gökyüzü ----

  void _roketDokun() {
    _roketZip.it(6);
    _roketEgim.it(_r.nextBool() ? 1.5 : -1.5);
    _duman(_o!.egzoz, _o!.rs, 4);
    Ses.cal(Efekt.hop, ses: .5);
    uyandir();
  }

  void _miniDokun(int j) {
    _miniler[j].zip.it(5.5);
    _miniler[j].bas.hedef = 1;
    if (!_kilit) sonra(1.4, () => _miniler[j].bas.hedef = _gelen[j] > 0 || _kilit ? 1 : 0);
    _duman(_o!.mini(j, _miniler.length), _o!.ms * .5, 3);
    Ses.cal(Efekt.hop, ses: .4);
    if (!_kilit && _gelen[j] > 0) Ses.konus('${_gelen[j]}');
    uyandir();
  }

  void _ufoDokun() {
    _ufoZip.it(5);
    if (t - _isinAn > 2.3) _isinAn = t;
    Ses.cal(Efekt.yildiz, ses: .4);
    uyandir();
  }

  void _ayDokun() {
    _tavsan.it(8);
    sonra(.35, () => _tavsan.it(5));
    Ses.cal(Efekt.hop, ses: .4);
    uyandir();
  }

  void _halkaCevir(double hiz) {
    _halkaHiz = hiz.clamp(-12, 12);
    uyandir();
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, k) {
          final s = k.biggest;
          if (s.width < 10 || s.height < 10) return const SizedBox.shrink();
          _yerlestir(s);
          final o = _o!, n = _bidonlar.length, q = widget.soru;
          return Stack(
            fit: StackFit.expand,
            clipBehavior: Clip.none,
            children: [
              RepaintBoundary(child: CustomPaint(size: s, painter: _UzayCizer(o), isComplex: true)),
              RepaintBoundary(child: CustomPaint(size: s, painter: _RoketCizer(this))),
              DokunmaAlani(key: const ValueKey('ay'), alan: Rect.fromCircle(center: o.ay, radius: o.gokR), etiket: 'Aydaki tavşan', onTap: _ayDokun),
              DokunmaAlani(key: const ValueKey('ufo'), alan: Rect.fromCenter(center: Offset(s.width * .5, o.serit * .5), width: o.serit * 1.5, height: o.serit * .9), etiket: 'Uçan daire', onTap: _ufoDokun),
              DokunmaAlani(
                key: const ValueKey('gezegen'),
                alan: Rect.fromCenter(center: o.gezegen, width: o.gokR * 3, height: o.gokR * 2),
                etiket: 'Halkalı gezegen',
                onTap: () {
                  _halkaCevir(_halkaHiz < 0 ? -9 : 9);
                  Ses.cal(Efekt.hop, ses: .4);
                },
                surukle: SurukleIsleri(basla: (p) => _tuttu = p.dx, tasi: (p) {
                  final d = p.dx - _tuttu;
                  _tuttu = p.dx;
                  if (d != 0) _halkaCevir(_halkaHiz + d * .35);
                }, birak: () {}),
              ),
              if (_bolme) ...[
                DokunmaAlani(key: const ValueKey('yildiz_yigini'), alan: o.yigin, etiket: 'Yıldız yığını, ${q.a} yıldız', ipucu: 'Her rokete eşit yıldız vermek için dokun', acik: !_kilit, onTap: _yiginDokun),
                for (var j = 0; j < q.b; j++) DokunmaAlani(key: ValueKey('mini_$j'), alan: Rect.fromLTRB(o.mini(j, q.b).dx - 30 * o.ms, o.mini(j, q.b).dy - 88 * o.ms, o.mini(j, q.b).dx + 30 * o.ms, o.mini(j, q.b).dy), etiket: '${j + 1}. roket', onTap: () => _miniDokun(j)),
              ] else ...[
                DokunmaAlani(key: const ValueKey('roket'), alan: Rect.fromLTRB(o.roket.dx - 50 * o.rs, max(o.serit, o.roket.dy), o.roket.dx + 50 * o.rs, o.egzoz.dy), etiket: 'Roket', onTap: _roketDokun),
                for (var i = 0; i < _siralar.length; i++)
                  DokunmaAlani(
                    key: ValueKey('sira_$i'),
                    alan: _blok ? _blokAlan(i) : o.sira(i, q.a, q.b),
                    etiket: _blok ? (i == 0 ? 'Onluklar: ${q.a} çarpı ${_tekBlok && widget.ipucu ? '${q.b ~/ 10} onluk' : q.b ~/ 10 * 10}' : 'Birlikler: ${q.a} çarpı ${q.b % 10}') : '${i + 1}. sıra, ${q.b} yıldız',
                    ipucu: 'Yakıt deposuna göndermek için dokun',
                    acik: !_kilit,
                    onTap: () => _siraDokun(i),
                  ),
              ],
              for (var i = 0; i < n; i++)
                DokunmaAlani(
                  key: ValueKey('secenek_$i'),
                  alan: o.bidon(i, n),
                  etiket: 'Yakıt bidonu ${_bidonlar[i].deger}',
                  acik: !_kilit,
                  onBas: () {
                    _bidonlar[i].zip.it(-3);
                    uyandir();
                  },
                  onTap: () => _sec(i),
                ),
              if (_kilit) IgnorePointer(child: _Astronot(this)),
            ],
          );
        },
      );
}

/// Doğru yanıttan sonra beliren astronot: zıplayıp rokete biner, bölmede el sallayıp roketlerle yükselir
class _Astronot extends StatelessWidget {
  const _Astronot(this.s);
  final _RoketSahnesiState s;

  @override
  Widget build(BuildContext context) {
    final o = s._o!, boyut = s._bolme ? min(o.yigin.height / 1.05, o.boy.width * .3) : 96 * o.rs;
    return AnimatedBuilder(
      animation: s.kare,
      child: RepaintBoundary(child: Karakter(tur: s.widget.tur, kiyafet: Kiyafet.astronot, ruh: Ruh.mutlu, boyut: boyut, dokunulur: false)),
      builder: (_, child) {
        final d = s.t - (s._dogruAn ?? s.t);
        Offset m;
        double olcek, aci = 0;
        if (s._bolme) {
          final bas = oran(d, .5, .4);
          olcek = s.az ? 1 : Curves.elasticOut.transform(bas).clamp(0, 1.3);
          if (bas <= 0) olcek = 0;
          m = o.yigin.center - Offset(0, s.az ? 0 : pow(oran(d, _RoketSahnesiState._kalkis - .3, .75), 2) * o.boy.height * .9 - sin(s.t * 3) * 3);
        } else {
          // Bidondan çıkar, kavisle cama atlar
          final cik = oran(d, .05, .3), atla = s.az ? 0.0 : oran(d, .46, .36);
          final yer = Offset(o.roket.dx + 108 * o.rs, o.bidonUst - boyut * .5);
          final q = Curves.easeInOut.transform(atla);
          m = Offset(ara(yer.dx, o.cam.dx, q), ara(yer.dy, o.cam.dy, q) - sin(pi * atla) * 90 * o.rs);
          olcek = (cik <= 0 ? 0 : (s.az ? 1 : Curves.easeOutBack.transform(cik))) * ara(1, .36, Curves.easeIn.transform(atla));
          aci = atla * 2 * pi;
          if (atla >= 1 || (s.az && d > .9)) olcek = 0;
        }
        if (olcek <= .01) return const SizedBox.shrink();
        return Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned(
              left: m.dx - boyut / 2,
              top: m.dy - boyut * .575,
              child: Transform.rotate(angle: aci, child: Transform.scale(scale: olcek, child: child)),
            ),
          ],
        );
      },
    );
  }
}
