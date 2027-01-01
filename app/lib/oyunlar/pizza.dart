// Pizza kesirleri. İki görev: kalan dilimleri kesir olarak okumak ya da istenen kesri tabağa taşımak.

import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../cekirdek/ses.dart';
import '../cekirdek/sorular.dart';
import '../cekirdek/tema.dart';
import '../karakterler/karakter.dart';
import 'pizza_cizim.dart';
import 'pizza_dukkan_ortak.dart';
import 'sahne.dart';

class PizzaSahnesi extends Sahne {
  const PizzaSahnesi({super.key, required super.soru, required super.onYanit, required super.ipucu, required super.tur, required super.kiyafet});

  @override
  State<PizzaSahnesi> createState() => _PizzaSahnesiState();
}

/// Sahnenin yerleşimi; tüm ölçüler kutudan türer
class _Duzen {
  _Duzen(this.b, bool topla) {
    final w = b.width, h = b.height;
    if (topla) {
      // Solda üstte pizza, altta tabak; sağda fırın, aşçı, kesir kartı ve Tamam
      r = min(w * .33 / 1.2, (h - 34) / 4.64);
      tabakR = r * 1.2;
      final sutunG = (w - 2 * tabakR - 30).clamp(96.0, 260.0), sol = max(8.0, (w - 2 * tabakR - sutunG - 14) / 2);
      final bos = h - 34 - 4.64 * r;
      pizzaM = Offset(sol + tabakR, 8 + bos * .22 + r * 1.12);
      tabakM = Offset(sol + tabakR, h - 16 - bos * .18 - tabakR);
      tezgahY = pizzaM.dy + r * .84;
      sutun = Rect.fromLTRB(sol + 2 * tabakR + 12, 0, min(w - 10, sol + 2 * tabakR + 12 + sutunG), h - 18);
      final ag = min(sutun.width * .98, tezgahY * .6 / 1.15);
      asci = Rect.fromLTWH(sutun.center.dx - ag / 2, tezgahY + ag * .09 - ag * 1.15, ag, ag * 1.15);
      final fg = min(sutun.width * .9, tezgahY * .58);
      firin = Rect.fromLTWH(sutun.center.dx - fg / 2 + sutun.width * .04, 8, fg, min(fg * .95, asci.top + ag * .2));
      fareB = min(w * .11, r * .42);
      final ara = tabakM.dy - tabakR - pizzaM.dy - r * 1.12;
      if (ara > 40) merdane = Offset(pizzaM.dx, tabakM.dy - tabakR - ara / 2 + 4);
      fare = Offset(fareB * .5, tezgahY + 12);
    } else {
      final alt = (h * .255).clamp(118.0, 210.0);
      tezgahY = h - alt;
      tabakR = min(w * .42, (tezgahY - 2) / 2.56);
      r = tabakR * .83;
      tabakM = Offset(w / 2, tezgahY + 8 - tabakR);
      pizzaM = tabakM;
      final ust = tabakM.dy - tabakR, ag = min(tabakR * .9, (ust - 2) / (.66 * 1.15));
      asci = Rect.fromLTWH(w / 2 - ag / 2, ust - ag * 1.15 * .66, ag, ag * 1.15);
      final yan = (w - ag) / 2 - 16, fg = min(yan, tabakR * .9), ustu = max(6.0, asci.top - 8);
      firin = Rect.fromLTWH(w - 8 - yan / 2 - fg / 2, ustu, fg, fg * 1.02);
      aski = Rect.fromLTWH(8 + yan / 2 - fg / 2, ustu, fg, fg * .96);
      fareB = min(w * .13, tabakR * .38);
      fare = Offset(fareB * .52, tezgahY + 12);
      cuval = Offset(w - fareB * .58, tezgahY + 11);
      dugmeler = Rect.fromLTRB(16, tezgahY + 27, w - 16, h - 17);
      if (w > 600) dugmeler = Rect.fromCenter(center: dugmeler.center, width: min(dugmeler.width, 620), height: dugmeler.height);
    }
  }

  final Size b;
  late final double r, tabakR, tezgahY, fareB;
  late final Offset pizzaM, tabakM, fare;
  Offset? cuval, merdane;
  late final Rect asci, firin;
  Rect? aski;
  Rect dugmeler = Rect.zero, sutun = Rect.zero;

  /// Aşçının ağzı
  Offset get agiz => Offset(asci.center.dx, asci.top + asci.height * .56);
}

class _Dilim {
  _Dilim(this.i, this.yuva, this.tabakta, Offset m, double a)
      : p = Yay2(m, k: 150, c: 17),
        aci = Yay(a, k: 130, c: 15),
        olcek = Yay(0, hedef: 1, k: 260, c: 14),
        ez = Yay(0, k: 420, c: 13);
  final int i;
  int yuva;
  bool tabakta;
  final Yay2 p;
  final Yay aci, olcek, ez;
  int? parmak;
  Offset tutma = Offset.zero;
  double yol = 0;

  /// Peynir ipleri koptu mu? Yerine oturunca yeniden yapışır.
  bool koptu = false;
  bool ucuyor = false;
  int? sayi;
  double sayiAn = 0;

  /// 0..1 yenme ilerlemesi; -1 yenmiyor
  double yeme = -1;
  Offset yemeBas = Offset.zero;
  bool bitti = false;
}

class _PizzaSahnesiState extends State<PizzaSahnesi> with SingleTickerProviderStateMixin, TamamliSahne {
  late final Motor _m = Motor(this, adim: _adim, durgun: _durgun);
  final _yazi = YaziDeposu();
  final _zerre = Zerreler();
  late final List<_Dilim> _dilimler;
  DilimSeti? _set;
  _Duzen? _d;

  final _tabakEz = Yay(0, k: 380, c: 12);
  final _tabakKay = Yay(0, k: 420, c: 11, hassas: .05);
  final _asciEz = Yay(0, k: 300, c: 11);
  final _donus = Yay(0, k: 46, c: 11);
  final _kapak = Yay(1, k: 120, c: 12);
  final _harli = Yay(.8, hedef: 0, k: 18, c: 6);
  final _aski = Yay(.25, hedef: 0, k: 60, c: 1.6);
  final _cuval = Yay(0, k: 380, c: 11);
  final _merdane = Yay(0, k: 24, c: 4);
  /// Aşçının pençeleri kalkınca tabağı tutan eldivenler çekilir
  final _eldiven = Yay(1, k: 210, c: 21);
  final _fareX = Yay(-1.3, hedef: 0, k: 70, c: 13);
  final _fareZ = Yay(0, k: 320, c: 14);
  bool _fareKirinti = false, _fareKacti = false, _gezgin = false;

  bool _bitti = false;
  Ruh _asciRuh = Ruh.bosta;
  int _ruhSira = 0;
  int? _secili;
  bool _seciliYanlis = false;
  final Map<int, int> _titre = {};
  int _kartTitre = 0;
  int _fark = 0;

  /// İpucu evresi: 0 yok, 1 bütün dilimler (payda), 2 seçilen dilimler (pay)
  int _evre = 0;
  double _evreBas = 0;
  int _ipucuSira = 0;

  Soru get s => widget.soru;
  int get _b => s.b;
  bool get _topla => s.topla;
  int get _sayi => _dilimler.where((d) => d.tabakta).length;
  @override
  int get konan => _topla ? _sayi : 0;

  @override
  String get ipucuYazi => _topla ? s.dilimIpucu(_sayi) : s.ipucu;
  double _yuvaAci(int i) => (i + .5) * 2 * pi / _b;
  Offset _ev(_Dilim d) => d.tabakta ? _d!.tabakM : _d!.pizzaM;

  @override
  void initState() {
    super.initState();
    _dilimler = [
      for (var i = 0; i < (_topla ? _b : s.a); i++) _Dilim(i, _topla ? i : _b - s.a + i, !_topla, Offset.zero, _yuvaAci(_topla ? i : _b - s.a + i)),
    ];
    for (final d in _dilimler) {
      d.olcek.h = 0;
      _m.sonra(.08 + d.i * .045, () => d.olcek.h = 1);
    }
    _m.sonra(1.1, () => _kapak.h = 0);
    if (widget.ipucu) _ipucuBaslat();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _m.az = hareketAz(context);
    if (_m.az) {
      for (final d in _dilimler) {
        d.olcek.otur(1);
      }
      for (final y in [_harli, _aski, _kapak, _fareX]) {
        y.otur(0);
      }
    }
    if (!_m.az && !_gezgin) {
      _gezgin = true;
      _m.sonra(6, _fareGezsin);
    }
    _m.uyandir();
  }

  @override
  void didUpdateWidget(PizzaSahnesi o) {
    super.didUpdateWidget(o);
    if (widget.ipucu && !o.ipucu) _ipucuBaslat();
  }

  @override
  void dispose() {
    _m.dispose();
    _yazi.dispose();
    _set?.dispose();
    super.dispose();
  }

  void _yerles(Size b) {
    if (_d?.b == b) return;
    final d = _d = _Duzen(b, _topla);
    _set?.dispose();
    _set = DilimSeti(d.r, _b, (s.dizi.isEmpty ? 0 : s.dizi.first) % pizzaCesitleri.length);
    for (final x in _dilimler) {
      if (x.yeme < 0) x.p.otur(_ev(x));
      x.parmak = null;
    }
    _m.uyandir();
  }

  // ---- Hareket adımı ----

  bool _durgun() => _zerre.bos && [_eldiven, _tabakEz, _tabakKay, _asciEz, _donus, _kapak, _harli, _aski, _cuval, _merdane, _fareX, _fareZ].every((y) => y.durgun) && _dilimler.every((d) => d.p.durgun && d.aci.durgun && d.olcek.durgun && d.ez.durgun && (d.yeme < 0 || d.bitti)) && _m.t - _evreBas > 2.5;

  void _adim(double dt) {
    final az = _m.az, duzen = _d;
    for (final y in [_eldiven, _tabakEz, _tabakKay, _asciEz, _donus, _kapak, _harli, _aski, _cuval, _merdane, _fareX, _fareZ]) {
      y.adim(dt, az);
    }
    _zerre.adim(dt);
    if (duzen == null) return;
    for (final d in _dilimler) {
      d.olcek.adim(dt, az);
      d.ez.adim(dt, az);
      d.aci.adim(dt, az);
      if (d.yeme >= 0) {
        if (d.bitti) continue;
        d.yeme += dt / .3;
        if (d.yeme >= 1) {
          d.bitti = true;
          _asciEz.v += 3.4;
          Ses.cal(Efekt.yut, ses: .6);
          _zerre.sac(duzen.agiz, 5, Zerre.kirinti, hiz: duzen.r * 1.6, boy: duzen.r * .035);
        }
        continue;
      }
      d.p.adim(dt, az);
      // İpler yeterince gerilince kopar, damlalar saçılır
      if (!d.koptu && _topla && (d.p.p - _ev2(d)).distance > duzen.r * .95) {
        d.koptu = true;
        if (d.parmak != null) Ses.cal(Efekt.hop, ses: .35);
        d.ez.v += 2;
        _zerre.sac(_ev2(d) + kutup(_yuvaAci(d.i), duzen.r * .7), 5, Zerre.peynir, hiz: duzen.r * 1.5, boy: duzen.r * .028, renkler: const [Color(0xFFFFDF85), PizzaRenk.peynir]);
      }
      if (d.ucuyor && (d.p.p - d.p.hedef).distance < duzen.r * .05) {
        d.ucuyor = false;
        d.ez.v += 5;
        if (!d.tabakta) d.koptu = false;
        if (_topla) {
          final m = d.p.hedef + kutup(d.aci.h, _set!.agirlik);
          if (d.tabakta) _tabakEz.v += .9;
          _zerre
            ..sac(m, 5, Zerre.kirinti, hiz: duzen.r * 1.4, boy: duzen.r * .03)
            ..sac(m, 4, Zerre.un, hiz: duzen.r * .6, boy: duzen.r * .05, renkler: const [Colors.white]);
          Ses.cal(Efekt.dus, ses: .5);
        }
      }
    }
  }

  /// Dilimin pizzadaki ilk merkezi: ipler buraya bağlıdır
  Offset _ev2(_Dilim d) => _topla ? _d!.pizzaM : _d!.tabakM;

  // ---- Oyun kuralları ----

  void _ruhVer(Ruh r, [double? sure]) {
    final no = ++_ruhSira;
    _ruhKoy(r);
    if (sure != null) {
      _m.sonra(sure, () {
        if (mounted && no == _ruhSira) _ruhKoy(Ruh.bosta);
      });
    }
  }

  void _ruhKoy(Ruh r) {
    _eldiven.h = r == Ruh.bosta ? 1 : 0;
    _m.uyandir();
    setState(() => _asciRuh = r);
  }

  /// Tabakta istenenden çok dilim varken "taşı" ipucu işe yaramaz: sahne geri almayı söyler
  int get _fazla => _topla && widget.ipucu && !_bitti ? max(0, _sayi - s.a) : 0;

  /// İpucu açık, tabaktaki sayı doğru: tabağa (dilime de) dokunmak yanıttır
  bool get _tabakOnaylar => _topla && widget.ipucu && _sayi == s.a;

  void _dilimDokun(_Dilim d) {
    if (_bitti) return;
    _m.uyandir();
    if (_topla) {
      // Bitirmek için tabağa dokunan çocuk, dolu tabakta hep bir dilime denk gelir
      if (d.tabakta && _tabakOnaylar) return _tamam();
      _tasi(d, !d.tabakta);
      return;
    }
    d.ez.v += 7;
    d.p.it(kutup(_yuvaAci(d.yuva), _d!.r * 1.9));
    Ses.cal(Efekt.hop, ses: .5);
    if (d.sayi == null) {
      final n = _dilimler.where((x) => x.sayi != null).length + 1;
      d
        ..sayi = n
        ..sayiAn = _m.t;
      if (n == s.a) {
        for (final x in _dilimler) {
          _m.sonra(.25 + x.i * .05, () => x.ez.v += 4);
        }
      }
    } else {
      d.sayiAn = _m.t;
    }
    setState(() {});
    Ses.konus('${d.sayi}');
  }

  void _tasi(_Dilim d, bool tabaga) {
    if (d.tabakta != tabaga) {
      final dolu = _dilimler.where((x) => x != d && x.tabakta == tabaga).map((x) => x.yuva).toSet();
      d.yuva = List.generate(_b, (i) => i).firstWhere((i) => tabaga ? !dolu.contains(i) : i == d.i);
      d.tabakta = tabaga;
      Ses.cal(Efekt.dokun, ses: .5);
      if (_evre == 1) _evre = 0;
      if (_fark != 0) _fark = 0;
    }
    final hedef = _yuvaAci(d.yuva), fark = (hedef - d.aci.x + pi) % (2 * pi) - pi;
    d.aci
      ..x = hedef - fark
      ..h = hedef;
    d
      ..ucuyor = true
      ..p.hedef = _ev(d)
      ..olcek.v += 2.2;
    d.p.sertlik(120, 15);
    setState(() {});
    const KonanDegisti().dispatch(context);
  }

  void _tamam() {
    if (_bitti) return;
    _m.uyandir();
    if (_sayi == 0) {
      // Boş tabak bir deneme sayılmaz: dilimler "beni al" diye kıpırdar
      for (final d in _dilimler) {
        _m.sonra(d.i * .05, () => d.ez.v += 7);
      }
      _tabakKay.v += 260;
      return;
    }
    final dogru = _sayi == s.a;
    if (dogru) {
      _kutla();
    } else {
      setState(() {
        _fark = s.a - _sayi;
        _kartTitre++;
      });
      _yanlis();
    }
    widget.onYanit(dogru);
  }

  void _sec(int i) {
    if (_bitti) return;
    _m.uyandir();
    final dogru = s.secenekler[i] == s.a;
    setState(() {
      _secili = i;
      _seciliYanlis = !dogru;
      if (!dogru) _titre[i] = (_titre[i] ?? 0) + 1;
    });
    if (dogru) {
      _kutla();
    } else {
      _yanlis();
      final no = _ruhSira;
      _m.sonra(1.3, () {
        if (mounted && !_bitti && no == _ruhSira) setState(() => _secili = null);
      });
    }
    widget.onYanit(dogru);
  }

  void _yanlis() {
    _tabakKay.v += 330;
    _ruhVer(Ruh.dusunuyor, 2.4);
    if (widget.ipucu) _ipucuBaslat();
  }

  void _ipucuBaslat() {
    final no = ++_ipucuSira;
    void evre(double an, int e) => _m.sonra(an, () {
          if (!mounted || _bitti || no != _ipucuSira) return;
          setState(() {
            _evre = e;
            _evreBas = _m.t;
          });
          if (e == 0) return;
          for (final d in _dilimler) {
            if (e == 1 || !_topla) _m.sonra(d.i * .14, () => d.ez.v += 4);
          }
        });
    final bir = 2.0 + _b * .14;
    evre(.35, 1);
    evre(.35 + bir, 2);
    evre(.35 + bir + 3.2, 1);
    evre(.35 + 2 * bir + 3.2, 2);
  }

  void _kutla() {
    _bitti = true;
    _evre = 0;
    _fark = 0;
    for (final d in _dilimler) {
      if (d.parmak != null) d.p.hedef = _ev(d);
      d.parmak = null;
    }
    _ruhVer(Ruh.mutlu);
    final d = _d!;
    for (final x in _dilimler) {
      x.sayi = null;
    }
    _tabakEz.v += 1.4;
    _kapak.h = 1;
    _harli.v += 7;
    if (!_m.az) _donus.h = 2 * pi;
    _zerre.sac(d.tabakM, 20, Zerre.yildiz, hiz: d.r * 3.2, boy: d.r * .055, renkler: const [Renk.gunes, Colors.white, Renk.denizAcik, Renk.yaprak]);
    // Dönen pizzayı aşçı dilim dilim yer
    final yenecek = _dilimler.where((x) => x.tabakta).toList()..sort((a, b) => a.yuva.compareTo(b.yuva));
    final ara = min(.2, .9 / yenecek.length);
    for (var i = 0; i < yenecek.length; i++) {
      final x = yenecek[i];
      _m.sonra(.62 + i * ara, () {
        x
          ..yemeBas = x.p.p
          ..yeme = 0;
      });
    }
  }

  // ---- Dokunma ----

  _Dilim? _bul(Offset o) {
    final d = _d!, duzen = _topla ? [d.tabakM, d.pizzaM] : [d.tabakM];
    for (final m in duzen) {
      final f = o - m;
      if (f.distance > d.r * 1.1) continue;
      final a = atan2(f.dx, -f.dy) % (2 * pi), yuva = (a / (2 * pi / _b)).floor() % _b;
      for (final x in _dilimler) {
        if (x.parmak == null && x.yeme < 0 && x.yuva == yuva && _ev(x) == m && x.olcek.h > 0) return x;
      }
    }
    return null;
  }

  void _indi(PointerDownEvent e) {
    if (_bitti) return;
    final d = _bul(e.localPosition);
    if (d == null) return;
    _m.uyandir();
    d
      ..parmak = e.pointer
      ..tutma = d.p.p - e.localPosition
      ..yol = 0
      ..ucuyor = false
      ..olcek.h = 1.07
      ..ez.v += 2.5;
    d.p.sertlik(420, 27);
  }

  _Dilim? _tutulan(int p) {
    for (final d in _dilimler) {
      if (d.parmak == p) return d;
    }
    return null;
  }

  void _gitti(PointerMoveEvent e) {
    final d = _tutulan(e.pointer);
    if (d == null) return;
    _m.uyandir();
    d.yol += e.delta.distance;
    if (d.yol < 10) return;
    var h = e.localPosition + d.tutma;
    if (!_topla) {
      // Sayma görevinde dilim lastik gibi uzar ama tabaktan kopmaz
      final f = h - _ev(d), l = f.distance, en = _d!.r * .42;
      h = _ev(d) + (l < .1 ? Offset.zero : f / l * en * (1 - exp(-l / en)));
    }
    d.p.hedef = h;
  }

  void _birakti(PointerEvent e) {
    final d = _tutulan(e.pointer);
    if (d == null) return;
    d
      ..parmak = null
      ..olcek.h = 1;
    _m.uyandir();
    if (_bitti) {
      d.p.hedef = _ev(d);
      return;
    }
    if (d.yol < 12 && e is PointerUpEvent) {
      d.p.hedef = _ev(d);
      _dilimDokun(d);
      return;
    }
    if (_topla) {
      final m = d.p.hedef + dondur(Offset(0, -_set!.agirlik), d.aci.x), duzen = _d!;
      _tasi(d, e is PointerUpEvent ? (m - duzen.tabakM).distance * (d.tabakta ? 1 : .9) < (m - duzen.pizzaM).distance : d.tabakta);
    } else {
      d.p
        ..sertlik(260, 9)
        ..hedef = _ev(d);
      d.ez.v += 5;
      if (d.sayi == null) _dilimDokun(d);
    }
  }

  void _tabakDokun() {
    if (_bitti) return;
    _m.uyandir();
    _tabakEz.v += 1.6;
    // Yanlıştan sonra tabak da Tamam yerine geçer
    if (_topla && widget.ipucu && _sayi > 0) _tamam();
  }

  void _firinDokun() {
    _m.uyandir();
    Ses.cal(Efekt.pat, ses: .25);
    _kapak.h = _kapak.h > .5 ? 0 : 1;
    _harli.v += 9;
    final f = _d!.firin;
    _zerre.sac(f.bottomCenter - Offset(0, f.height * .3), 14, Zerre.kivilcim, hiz: f.width * 1.3, boy: f.width * .03, renkler: const [Renk.gunes, Renk.turuncu, Colors.white], yayilma: pi * .9);
  }

  void _unSerp(Offset m, double b) => _zerre.sac(m, 14, Zerre.un, hiz: b * 1.6, boy: b * .1, renkler: const [Colors.white, Color(0xFFFFF6E4)], yayilma: pi * 1.1);

  void _asciDokun() {
    _m.uyandir();
    _asciEz.v += 3;
    _unSerp(_d!.agiz + Offset(0, _d!.asci.height * .1), _d!.asci.width);
  }

  void _cuvalDokun() {
    _m.uyandir();
    _cuval.v += 7;
    Ses.cal(Efekt.pat, ses: .3);
    _unSerp(_d!.cuval! - Offset(0, _d!.fareB), _d!.fareB * 1.5);
  }

  void _fareDokun() {
    if (_fareKacti) return;
    _m.uyandir();
    _fareKacti = true;
    _fareKirinti = true;
    Ses.cal(Efekt.cikcik, ses: .5);
    _fareZ.v += 5;
    _zerre.sac(_d!.fare - Offset(0, _d!.fareB * .6), 6, Zerre.kirinti, hiz: _d!.r * 1.5, boy: _d!.r * .03);
    _m.sonra(.38, () => _fareX.h = -1.5);
    _m.sonra(2.8, () {
      _fareKirinti = false;
      _fareX.h = 0;
    });
    _m.sonra(3.5, () => _fareKacti = false);
  }

  void _fareGezsin() {
    if (!_fareKacti && !_bitti && !_m.az) {
      _fareX.h = -1.4;
      _m.sonra(1.7, () => _fareX.h = 0);
    }
    _m.az ? _gezgin = false : _m.sonra(9, _fareGezsin);
  }

  // ---- Kurulum ----

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, k) {
        _yerles(k.biggest);
        final d = _d!;
        final tamBoy = Positioned.fill;
        return Stack(
          clipBehavior: Clip.none,
          children: [
            tamBoy(child: RepaintBoundary(child: CustomPaint(painter: PizzaZemin(tezgahY: d.tezgahY, on: false)))),
            tamBoy(child: IgnorePointer(child: RepaintBoundary(child: CustomPaint(painter: _ArkaCizer(this))))),
            Dokunus(alan: d.firin, etiket: 'Fırın', anahtar: const ValueKey('firin'), onTap: _firinDokun),
            if (d.aski case final a?)
              Dokunus(
                alan: a,
                etiket: 'Asılı tava ve sarımsaklar',
                onTap: () {
                  _m.uyandir();
                  _aski.v += 3;
                  Ses.cal(Efekt.dokun, ses: .4);
                },
              ),
            Positioned.fromRect(
              rect: d.asci,
              child: AnimatedBuilder(
                animation: _m,
                child: RepaintBoundary(
                  child: Karakter(tur: widget.tur == KarakterTuru.kopek ? KarakterTuru.kedi : KarakterTuru.kopek, kiyafet: Kiyafet.asci, ruh: _asciRuh, boyut: d.asci.width, onDokun: _asciDokun),
                ),
                builder: (_, c) => Transform(
                  alignment: Alignment.bottomCenter,
                  transform: Matrix4.diagonal3Values(1 + _asciEz.x * .35, 1 - _asciEz.x * .35, 1),
                  child: c,
                ),
              ),
            ),
            tamBoy(
              child: IgnorePointer(
                child: RepaintBoundary(child: CustomPaint(painter: PizzaZemin(tezgahY: d.tezgahY, on: true, kurek: _topla ? d.pizzaM : null, kurekR: d.r * 1.12))),
              ),
            ),
            Dokunus(
              alan: Rect.fromCircle(center: d.tabakM, radius: d.tabakR),
              anahtar: const ValueKey('tabak'),
              etiket: _topla ? 'Tabak, $_sayi dilim var${_fazla > 0 ? '. $_fazla dilimi geri al' : ''}' : 'Pizza tabağı',
              onTap: _tabakDokun,
            ),
            Dokunus(alan: Rect.fromLTWH(d.fare.dx - d.fareB * .5, d.fare.dy - d.fareB, d.fareB, d.fareB), etiket: 'Fare', anahtar: const ValueKey('fare'), onTap: _fareDokun),
            if (d.cuval case final u?) Dokunus(alan: Rect.fromLTWH(u.dx - d.fareB * .5, u.dy - d.fareB, d.fareB, d.fareB), etiket: 'Un çuvalı', anahtar: const ValueKey('cuval'), onTap: _cuvalDokun),
            if (d.merdane case final o?)
              Dokunus(
                alan: Rect.fromCenter(center: o, width: d.r * 1.5, height: d.r * .24),
                etiket: 'Merdane',
                enAz: 40,
                onTap: () {
                  _m.uyandir();
                  _merdane.v += 9;
                  Ses.cal(Efekt.dokun, ses: .4);
                  _unSerp(o, d.r * .6);
                },
              ),
            if (_topla) ..._sagSutun(d) else _secenekler(d),
            tamBoy(
              child: Listener(
                onPointerDown: _indi,
                onPointerMove: _gitti,
                onPointerUp: _birakti,
                onPointerCancel: _birakti,
                child: RepaintBoundary(child: CustomPaint(painter: _OnCizer(this))),
              ),
            ),
            for (final x in _dilimler)
              if (!x.bitti)
                Dokunus(
                  key: ValueKey('kutu_${x.i}'),
                  alan: Rect.fromCircle(center: _ev(x) + kutup(_yuvaAci(x.yuva), _set!.agirlik), radius: 24),
                  anahtar: ValueKey('dilim_${x.i}'),
                  gecirgen: true,
                  etiket: !_topla ? 'Dilim${x.sayi == null ? '' : ' ${x.sayi}'}' : (x.tabakta ? (_tabakOnaylar ? 'Tabaktaki dilim, bitirmek için dokun' : 'Tabaktaki dilim, geri al') : 'Pizza dilimi, tabağa koy'),
                  onTap: () => _dilimDokun(x),
                ),
          ],
        );
      });

  Widget _secenekler(_Duzen d) => Positioned.fromRect(
        rect: d.dugmeler,
        child: Row(
          children: [
            for (var i = 0; i < s.secenekler.length; i++) ...[
              if (i > 0) SizedBox(width: d.b.width * .035),
              Expanded(
                child: Girisli(
                  gecikme: .15 + i * .09,
                  tetik: _titre[i] ?? 0,
                  child: SizedBox.expand(child: _secenek(i, d.dugmeler.height)),
                ),
              ),
            ],
          ],
        ),
      );

  Widget _secenek(int i, double boy) {
    final secili = _secili == i, dogru = secili && !_seciliYanlis;
    final renk = dogru ? Renk.dogru : (secili ? Renk.yanlis : (_bitti ? const Color(0xFFE8D8CB) : Colors.white));
    return ZiplayanDugme(
      key: ValueKey('secenek_$i'),
      etiket: '${s.secenekler[i]} bölü $_b${secili ? (dogru ? ', doğru' : ', yanlış') : ''}',
      renk: renk,
      altRenk: dogru ? Renk.yaprak : (secili ? Renk.nar : const Color(0xFF6F3C18)),
      dolgu: EdgeInsets.zero,
      onTap: _bitti ? null : () => _sec(i),
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          Kesir(pay: s.secenekler[i], payda: _b, boy: boy - 15, vurgu: _evre),
          if (secili)
            Positioned(
              right: -boy * .34,
              top: 0,
              child: Icon(dogru ? Icons.check_circle_rounded : Icons.cancel_rounded, color: dogru ? Renk.yaprakKoyu : Renk.narKoyu, size: boy * .32),
            ),
        ],
      ),
    );
  }

  List<Widget> _sagSutun(_Duzen d) {
    final ust = d.tezgahY + 30, alt = d.sutun.bottom, h = alt - ust, dugme = (h * .36).clamp(62.0, 120.0), kart = min(h - dugme - 12, d.sutun.width * 1.25);
    final bas = ust + (h - dugme - 12 - kart) / 2;
    return [
      Positioned(
        left: d.sutun.left,
        width: d.sutun.width,
        top: bas,
        height: kart,
        child: Girisli(gecikme: .2, tetik: _kartTitre, child: _KesirKarti(pay: _sayi, payda: _b, fark: _fark, dogru: _bitti, vurgu: _evre)),
      ),
      Positioned(
        left: d.sutun.left,
        width: d.sutun.width,
        top: bas + kart + 12,
        height: dugme,
        child: Girisli(gecikme: .32, child: TamamCagrisi(tetik: tamamCagri, child: SizedBox.expand(child: TamamDugmesi(hazir: _sayi > 0, boy: dugme - 6, onTap: _tamam)))),
      ),
    ];
  }
}

/// Üst üste yazılmış kesir. [vurgu] 1: payda, 2: pay öne çıkar.
class Kesir extends StatelessWidget {
  const Kesir({super.key, required this.pay, required this.payda, required this.boy, this.vurgu = 0});
  final int pay, payda;
  final double boy;
  final int vurgu;

  @override
  Widget build(BuildContext context) {
    final p = boy * .5;
    Widget sayi(int n, bool on, Color renk) => AnimatedScale(
          scale: on ? 1.12 : 1,
          duration: const Duration(milliseconds: 320),
          curve: Curves.easeOutBack,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 250),
            height: boy * .43,
            constraints: BoxConstraints(minWidth: boy * .62),
            padding: EdgeInsets.symmetric(horizontal: boy * .08),
            alignment: Alignment.center,
            decoration: BoxDecoration(color: on ? renk : renk.withValues(alpha: 0), borderRadius: BorderRadius.circular(boy * .14)),
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 300),
              transitionBuilder: (c, a) => ScaleTransition(scale: CurvedAnimation(parent: a, curve: Curves.easeOutBack), child: c),
              child: Text('$n', key: ValueKey(n), style: yazi(p, satir: .9)),
            ),
          ),
        );
    return SizedBox(
      height: boy,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            sayi(pay, vurgu == 2, Renk.gunes),
            Container(width: boy * .5, height: boy * .065, margin: EdgeInsets.symmetric(vertical: boy * .025), decoration: BoxDecoration(color: Renk.murekkep, borderRadius: BorderRadius.circular(boy * .03))),
            sayi(payda, vurgu == 1, Renk.denizAcik),
          ],
        ),
      ),
    );
  }
}

/// Tabaktaki kesri canlı gösteren kart
class _KesirKarti extends StatelessWidget {
  const _KesirKarti({required this.pay, required this.payda, required this.fark, required this.dogru, required this.vurgu});
  final int pay, payda, fark, vurgu;
  final bool dogru;

  String get _ad => switch (pay) {
        0 => 'boş tabak',
        _ when pay == payda => 'bütün',
        _ when pay * 2 == payda => 'yarım',
        _ when pay * 4 == payda => 'çeyrek',
        _ => '$pay dilim',
      };

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, k) {
        final h = k.maxHeight;
        return Semantics(
          liveRegion: true,
          label: 'Tabakta $pay dilim. $pay bölü $payda${fark == 0 ? '' : (fark > 0 ? ', biraz az' : ', biraz fazla')}',
          excludeSemantics: true,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 250),
            decoration: BoxDecoration(
              color: dogru ? Renk.dogru : (fark != 0 ? Renk.yanlis : const Color(0xFFFFF6E4)),
              borderRadius: BorderRadius.circular(22),
              boxShadow: [BoxShadow(color: dogru ? Renk.yaprak : PizzaRenk.ahsapKoyu, offset: const Offset(0, 5))],
            ),
            padding: EdgeInsets.symmetric(vertical: h * .05, horizontal: 6),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Kesir(pay: pay, payda: payda, boy: h * .66, vurgu: vurgu),
                SizedBox(height: h * .02),
                SizedBox(
                  height: h * .2,
                  child: FittedBox(
                    child: fark == 0
                        ? Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (dogru) Icon(Icons.check_circle_rounded, color: Renk.yaprakKoyu, size: h * .18),
                              Text(_ad, style: yazi(h * .15, kalinlik: FontWeight.w700)),
                            ],
                          )
                        : Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(fark > 0 ? Icons.arrow_upward_rounded : Icons.arrow_downward_rounded, size: h * .18, color: Renk.narKoyu),
                              Text(fark > 0 ? 'biraz az' : 'biraz fazla', style: yazi(h * .15)),
                            ],
                          ),
                  ),
                ),
              ],
            ),
          ),
        );
      });
}

/// Aşçının arkasında yaşayanlar: fırın ve askı
class _ArkaCizer extends CustomPainter {
  _ArkaCizer(this.s) : super(repaint: s._m);
  final _PizzaSahnesiState s;

  @override
  void paint(Canvas c, Size b) {
    final d = s._d!, t = s._m.ct;
    firinCiz(c, d.firin, t, s._kapak.x.clamp(0, 1), s._harli.x.clamp(0, 1.5));
    final a = d.aski;
    if (a != null) askiCiz(c, a, t, s._aski.x);
  }

  @override
  bool shouldRepaint(_ArkaCizer o) => true;
}

/// Tabak, dilimler, fare ve parçacıklar
class _OnCizer extends CustomPainter {
  _OnCizer(this.s) : super(repaint: s._m);
  final _PizzaSahnesiState s;

  static final _bos = Paint()
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round
    ..color = const Color(0xFF9DB2C9);
  static final _bosVurgu = Paint()
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round
    ..color = Renk.gunesKoyu;
  static final _vurguDolgu = Paint()..color = const Color(0xFFFFEFB8);
  static final _golge = Paint()..color = Renk.murekkep.withValues(alpha: .2);
  static final _rozet = Paint();

  @override
  bool? hitTest(Offset p) => s._d != null && !s._bitti && s._bul(p) != null;

  @override
  void paint(Canvas c, Size b) {
    final d = s._d!, set = s._set!, m = s._m, r = d.r, t = m.ct;
    final ez = s._tabakEz.x * .5, kay = s._tabakKay.x;

    // Tabak
    c
      ..drawOval(Rect.fromCenter(center: d.tabakM + Offset(0, d.tabakR * .1), width: d.tabakR * 2.06, height: d.tabakR * 2.02), _golge)
      ..save()
      ..translate(d.tabakM.dx + kay, d.tabakM.dy)
      ..scale(1 + ez, 1 - ez);
    tabakCiz(c, d.tabakR);
    // Boş dilim yerleri
    _bos.strokeWidth = _bosVurgu.strokeWidth = r * .032;
    final dolu = {for (final x in s._dilimler) if (x.tabakta && !x.ucuyor && x.parmak == null) x.yuva};
    for (var i = 0; i < s._b; i++) {
      if (dolu.contains(i)) continue;
      final vurgu = s._topla && s._evre == 2 && i < s.s.a;
      c
        ..save()
        ..rotate(s._yuvaAci(i) + s._donus.x);
      if (vurgu) c.drawPath(set.govde, _vurguDolgu);
      c
        ..drawPath(set.yuva, vurgu ? _bosVurgu : _bos)
        ..restore();
    }
    c.restore();

    _ipler(c, set, r);

    // Duranlar altta, uçanlar ve tutulanlar üstte
    for (final x in s._dilimler) {
      if (!x.ucuyor && x.parmak == null && x.yeme < 0) _dilim(c, x, set, r, kay);
    }
    _numaralar(c, d, set, r, kay);
    if (!s._bitti && !m.az) {
      final sicak = [for (final x in s._dilimler) if (x.parmak == null && !x.ucuyor && x.tabakta != s._topla) x.p.p + kutup(x.aci.x, r * .5)];
      final atla = max(1, sicak.length ~/ 3);
      buharCiz(c, [for (var i = 0; i < sicak.length && i < 3 * atla; i += atla) sicak[i]], r, t);
    }
    if (!s._topla) _eldivenler(c, d, kay, t);
    if (d.merdane case final o?) merdaneCiz(c, o + Offset(sin(s._merdane.x) * r * .12, 0), r * 1.5, s._merdane.x * 3);
    if (d.cuval case final u?) cuvalCiz(c, u, d.fareB * 1.1, s._cuval.x * .5 + sin(t * 1.3) * .008);
    final fx = s._fareX.x, kosu = (s._fareX.v.abs() * .25).clamp(0.0, 1.0);
    fareCiz(
      c,
      d.fare + Offset(fx * d.fareB, -sin(s._m.t * 26).abs() * kosu * d.fareB * .14 - max(0, s._fareZ.x) * d.fareB * 1.4),
      d.fareB,
      t: t,
      ez: -s._fareZ.v.clamp(-3, 3) * .03 + sin(t * 2.2) * .012,
      kirinti: s._fareKirinti,
      sola: s._fareX.v < -.3,
    );
    for (final x in s._dilimler) {
      if (x.ucuyor && x.yeme < 0 && x.parmak == null) _dilim(c, x, set, r, 0, havada: true);
    }
    for (final x in s._dilimler) {
      if (x.parmak != null) _dilim(c, x, set, r, 0, havada: true);
    }

    for (final x in s._dilimler) {
      if (x.yeme >= 0 && !x.bitti) _yenen(c, x, set, d);
    }
    s._zerre.ciz(c);
    _etiket(c, d, r);
  }

  void _donusum(Canvas c, Offset p, double aci, double ag, double sx, double sy) => c
    ..translate(p.dx, p.dy)
    ..rotate(aci)
    ..translate(0, -ag)
    ..scale(sx, sy)
    ..translate(0, ag);

  void _dilim(Canvas c, _Dilim x, DilimSeti set, double r, double kay, {bool havada = false}) {
    final o = x.olcek.x;
    if (o < .02) return;
    final tabakta = x.tabakta && !havada, aci = x.aci.x + (tabakta ? s._donus.x : 0), nefes = s._bitti ? 0.0 : sin(s._m.ct * 1.9 + x.i * .9) * .006;
    final e = x.ez.x * .35 + nefes, p = x.p.p + Offset(tabakta ? kay : 0, 0), yuk = havada ? r * .1 : 0.0, sx = o * (1 + e), sy = o * (1 - e);
    if (havada) {
      c.save();
      _donusum(c, p + Offset(r * .03, r * .12), aci, set.agirlik, sx, sy);
      c
        ..drawPath(set.govde, _golge)
        ..restore();
    }
    c.save();
    _donusum(c, p + Offset(0, r * .04 - yuk * .4), aci, set.agirlik, sx, sy);
    set.kalinlikCiz(c);
    c
      ..restore()
      ..save();
    _donusum(c, p - Offset(0, yuk * .4), aci, set.agirlik, sx, sy);
    c
      ..drawPicture(set.resimler[x.i % set.resimler.length])
      ..restore();
  }

  void _yenen(Canvas c, _Dilim x, DilimSeti set, _Duzen d) {
    final u = Curves.easeInOutCubic.transform(x.yeme.clamp(0, 1)), aci = x.aci.x + s._donus.x, ag = set.agirlik;
    final bas = x.yemeBas + kutup(aci, ag), yer = Offset.lerp(bas, d.agiz, u)! - Offset(0, sin(u * pi) * d.r * .3), o = 1 - u * .78;
    c.save();
    _donusum(c, yer + Offset(0, 0) - dondur(Offset(0, -ag), aci + u * 1.2), aci + u * 1.2, ag, o, o);
    c
      ..drawPicture(set.resimler[x.i % set.resimler.length])
      ..restore();
  }

  void _ipler(Canvas c, DilimSeti set, double r) {
    for (final x in s._dilimler) {
      if (x.koptu || x.yeme >= 0) continue;
      final ev = s._ev2(x), uz = (x.p.p - ev).distance;
      if (uz < r * .03) continue;
      final yuva = s._topla ? x.i : x.yuva, gerilim = (uz / (r * .95)).clamp(0.0, 1.0), evAci = s._yuvaAci(yuva);
      for (final yan in const [-1, 1]) {
        final ky = (yuva + yan) % s._b;
        // Komşusu yerindeyse peynir ona yapışıktır
        if (!s._dilimler.any((k) => k != x && !k.koptu && k.yeme < 0 && (s._topla ? k.i : k.yuva) == ky)) continue;
        for (final (yol, kat) in const [(.42, .8), (.6, 1.0), (.76, .75)]) {
          final a = ev + kutup(evAci + yan * set.yari * .97, r * yol);
          final b = x.p.p + kutup(x.aci.x + yan * set.yari * .8, r * yol);
          peynirIpi(c, a, b, r * kat, gerilim);
        }
      }
    }
  }

  void _numaralar(Canvas c, _Duzen d, DilimSeti set, double r, double kay) {
    final e = s._evre, gecen = s._m.t - s._evreBas;
    void rozet(Offset m, int n, double an, Color renk) {
      final u = s._m.az ? 1.0 : (an / .28).clamp(0.0, 1.0), o = Curves.easeOutBack.transform(u), b = r * (s._b > 8 ? .125 : .15) * o;
      if (b < 1) return;
      c
        ..drawCircle(m + Offset(0, b * .14), b, _rozet..color = Renk.murekkep)
        ..drawCircle(m, b, _rozet..color = renk);
      s._yazi.ciz(c, '$n', m, r * (s._b > 8 ? .17 : .2), renk: Renk.murekkep);
    }

    if (e == 1) {
      // Bütün eşit dilimler: boş yerler de sayılır
      final m = s._topla ? d.pizzaM : d.tabakM;
      for (var i = 0; i < s._b; i++) {
        final an = gecen - i * .14;
        if (an > 0 || s._m.az) rozet(m + Offset(s._topla ? 0 : kay, 0) + kutup(s._yuvaAci(i), r * .88), i + 1, an, Renk.denizAcik);
      }
      return;
    }
    if (e == 2) {
      if (s._topla) {
        for (var i = 0; i < s.s.a; i++) {
          final an = gecen - i * .14;
          if (an > 0 || s._m.az) rozet(d.tabakM + kutup(s._yuvaAci(i), r * .88), i + 1, an, Renk.gunes);
        }
      } else {
        for (final x in s._dilimler) {
          final an = gecen - x.i * .14;
          if (an > 0 || s._m.az) rozet(x.p.p + Offset(kay, 0) + kutup(x.aci.x, r * .6), x.i + 1, an, Renk.gunes);
        }
      }
      return;
    }
    for (final x in s._dilimler) {
      if (x.sayi != null) rozet(x.p.p + Offset(kay, 0) + kutup(x.aci.x, r * .6), x.sayi!, s._m.t - x.sayiAn, Renk.gunes);
    }
  }

  void _eldivenler(Canvas c, _Duzen d, double kay, double t) {
    final b = d.tabakR * .2 * s._eldiven.x.clamp(0, 1.1);
    if (b < 1) return;
    for (final sol in const [true, false]) {
      final a = (sol ? -1 : 1) * .5, m = d.tabakM + Offset(kay, 0) + kutup(a, d.tabakR * .985);
      c
        ..save()
        ..translate(m.dx, m.dy + sin(t * 2.1 + (sol ? 0 : .6)) * 1.5 - max(0, s._asciEz.x) * b * .8)
        ..rotate(a * .7);
      eldivenCiz(c, b, sol: sol);
      c.restore();
    }
  }

  /// İpucunun iki adımını yazıyla da söyleyen etiket
  void _etiket(Canvas c, _Duzen d, double r) {
    if (s._evre == 0) return;
    final fazla = s._fazla, bir = s._evre == 1 && fazla == 0, boy = (d.b.width * .044).clamp(15.0, 28.0);
    final metin = s._topla ? (bir ? 'Pizza: ${s._b} eşit dilim' : (fazla > 0 ? '$fazla dilimi geri al' : 'Tabağa: ${s.s.a} dilim')) : (bir ? 'Alta: ${s._b} eşit dilim' : 'Üste: kalan dilimler');
    final m = s._topla ? (bir ? d.pizzaM : d.tabakM) + Offset(0, d.r * (bir ? 1.0 : 1.06)) : Offset(d.b.width / 2, d.tezgahY + 3);
    final y = s._yazi.al(metin, boy), g = y.width + boy * 1.6, h = boy * 1.75;
    final u = s._m.az ? 1.0 : Curves.easeOutBack.transform(((s._m.t - s._evreBas) / .35).clamp(0, 1));
    c
      ..save()
      ..translate(m.dx, m.dy)
      ..scale(u);
    final k = Rect.fromCenter(center: Offset.zero, width: g, height: h);
    c
      ..drawRRect(RRect.fromRectXY(k.shift(const Offset(0, 3)), h / 2, h / 2), _rozet..color = Renk.murekkep)
      ..drawRRect(RRect.fromRectXY(k, h / 2, h / 2), _rozet..color = bir ? Renk.denizAcik : Renk.gunes);
    s._yazi.ciz(c, metin, Offset.zero, boy);
    c.restore();
  }

  @override
  bool shouldRepaint(_OnCizer o) => true;
}
