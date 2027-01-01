// Kuklanın canlandırılması: ruh hâli geçişleri, yaylar, bakış, göz kırpma, tepkiler ve parçacıklar.

import 'dart:math';

import 'package:flutter/foundation.dart';

import 'karakter.dart';
import 'karakter_poz.dart';

enum ParcaTuru { kalp, yildiz, zzz, nota, puf }

class Parca {
  ParcaTuru tur = ParcaTuru.kalp;
  double x = 0, y = 0, vx = 0, vy = 0, yas = 9, omur = 1, boy = 10, faz = 0;
  bool get canli => yas < omur;
}

/// Kökten uca gecikerek gelen yay
class _Yay {
  _Yay(this.k, this.z);
  final double k, z;
  double v = 0, h = 0;
  void adim(double hedef, double dt) {
    h += ((hedef - v) * k - 2 * z * sqrt(k) * h) * dt;
    v += h * dt;
  }
}

class Kukla extends ChangeNotifier {
  Kukla(this.tur, this.kiyafet, Ruh ruh) : _ruh = ruh {
    final n = _sayac++;
    _r = Random(n * 7919 + 13);
    saat = 2.3 + n * 1.37;
    _agirlik[ruh.index] = 1;
    _sonrakiKirp = .8 + _r.nextDouble() * 3;
    _sonrakiBakis = 1.5 + _r.nextDouble() * 3;
    _sonrakiNumara = 6 + _r.nextDouble() * 9;
    _sonrakiKulak = 1 + _r.nextDouble() * 3;
    _hedefle();
    p.setAll(0, _hedef);
  }

  static int _sayac = 0;

  KarakterTuru tur;
  Kiyafet kiyafet;
  Ruh _ruh;
  Ruh get ruh => _ruh;

  /// "Hareketi azalt": döngü yok, yalnızca duruşlar arası kısa geçiş
  bool duragan = false;

  late final Random _r;
  double saat = 0;
  final Poz p = Poz(K.adet), _hiz = Poz(K.adet), _hedef = Poz(K.adet), _gecici = Poz(K.adet), _bas = Poz(K.adet);
  final Float64List _agirlik = Float64List(Ruh.values.length), _ruhSaat = Float64List(Ruh.values.length);

  // İkincil hareketler
  final _kulUcL = _Yay(130, .2), _kulUcR = _Yay(115, .2), _kuyOrta = _Yay(420, .4), _kuyUc = _Yay(300, .34), _atki = _Yay(90, .22);
  double get kulUcL => _kulUcL.v;
  double get kulUcR => _kulUcR.v;
  double get kuyOrta => _kuyOrta.v;
  double get kuyUc => _kuyUc.v;
  double get atki => _atki.v;

  /// Şapka zıplarken baştan azıcık ayrılır
  double sapka = 0;
  double _sapkaHiz = 0, _oncekiY = 0, _oncekiVy = 0, _oncekiBas = 0;

  // Bakış
  double? bakisX, bakisY;
  double _bakisKalan = 0, _gezX = 0, _gezY = 0, _gezKalan = 0;
  double get dikiz => _dikiz;
  double _dikiz = 0;

  double _sonrakiKirp = 0, _kirp = 9, _sonrakiBakis = 0, _sonrakiNumara = 0, _sonrakiKulak = 0;
  bool _ikili = false;

  /// Yorganın altında: kuyruk çizilmez
  bool yatakta = false;

  Tepki? tepki;
  double tepkiSaat = 0;
  bool oksaniyor = false;
  double _kalpSaat = 0, _zzzSaat = .3, _notaSaat = 0;
  bool _patladi = false;

  final List<Parca> parcalar = List.generate(12, (_) => Parca());
  int _parcaSira = 0;

  // Durağan kipte geçiş
  double _gecis = 1;
  double _durakSaat = 0;
  bool get dinleniyor => duragan && _gecis >= 1 && tepki == null;

  set ruh(Ruh r) {
    if (r == _ruh) return;
    _ruh = r;
    _ruhSaat[r.index] = 0;
    if (tepki?.kendiliginden ?? false) tepki = null;
    _gecisBaslat();
  }

  void durakla(bool v) {
    if (duragan == v) return;
    duragan = v;
    for (final q in parcalar) {
      q.yas = q.omur;
    }
    _hiz.fillRange(0, K.adet, 0);
    for (final y in [_kulUcL, _kulUcR, _kuyOrta, _kuyUc, _atki]) {
      y.v = y.h = 0;
    }
    sapka = 0;
    tepki = null;
    oksaniyor = false;
    bakisX = bakisY = null;
    _hedefle();
    if (v) p.setAll(0, _hedef);
    _gecis = 1;
    yenile();
  }

  void yenile() => notifyListeners();

  void _gecisBaslat() {
    _bas.setAll(0, p);
    _gecis = 0;
  }

  /// Parmağın ya da farenin yeri: -1..1 yön
  void bak(double x, double y) {
    bakisX = x;
    bakisY = y;
    _bakisKalan = 2.2;
  }

  void tepkiVer(Tepki k) {
    tepki = k;
    tepkiSaat = 0;
    _durakSaat = 0;
    _kalpSaat = .12;
    _patladi = false;
    _gecisBaslat();
  }

  void oksa(bool v) {
    oksaniyor = v;
    if (v) {
      tepkiVer(Tepki.sev);
    } else if (tepki == Tepki.sev && !duragan) {
      tepkiSaat = max(tepkiSaat, Tepki.sev.sure - .5);
    }
  }

  void ilerle(double gercek) {
    if (duragan) {
      _duraganIlerle(gercek);
      notifyListeners();
      return;
    }
    // Takılan karelerde yaylar patlamasın diye küçük adımlar
    var kalan = min(gercek, 1.2);
    while (kalan > 1e-6) {
      final dt = min(kalan, 1 / 60);
      _adim(dt);
      kalan -= dt;
    }
    notifyListeners();
  }

  void _duraganIlerle(double dt) {
    _gecis = min(1, _gecis + dt / .22);
    if (tepki != null) {
      _durakSaat += dt;
      if (!oksaniyor && _durakSaat > .95) {
        tepki = null;
        _durakSaat = 0;
        _gecisBaslat();
      }
    } else {
      _durakSaat = 0;
    }
    _hedefle();
    final e = yumusat(0, 1, _gecis);
    for (var i = 0; i < K.adet; i++) {
      p[i] = _bas[i] + (_hedef[i] - _bas[i]) * e;
    }
  }

  void _hedefle() {
    if (duragan) {
      // Her ruh hâlinin doğal duran anı; yerden kopmadan
      const an = {Ruh.bosta: 0.0, Ruh.mutlu: .05, Ruh.dusunuyor: .4, Ruh.konusuyor: .3, Ruh.uykulu: 1.6, Ruh.dans: .25};
      ruhPozu(_hedef, tur, _ruh, 0, an[_ruh]!);
      if (_ruh == Ruh.mutlu) _hedef[K.kisik] = 0;
      if (_ruh == Ruh.uykulu) _hedef[K.kapakL] = _hedef[K.kapakR] = 1;
      if (tepki != null) tepkiPozu(_hedef, tur, tepki!, tepki!.durakta, duragan: true);
      for (final k in const [K.x, K.y, K.esne, K.nefes, K.burun, K.takla]) {
        _hedef[k] = 0;
      }
      return;
    }
    _hedef.fillRange(0, K.adet, 0);
    var top = 0.0;
    for (final a in _agirlik) {
      top += a;
    }
    for (final r in Ruh.values) {
      final a = _agirlik[r.index] / top;
      if (a < .004) continue;
      ruhPozu(_gecici, tur, r, saat, _ruhSaat[r.index]);
      for (var i = 0; i < K.adet; i++) {
        _hedef[i] += _gecici[i] * a;
      }
    }
    _bakisEkle();
    if (_kirp < .22) {
      final k = sin(pi * _kirp / .22) * 1.5;
      _hedef[K.kapakL] = max(_hedef[K.kapakL], min(1, k));
      _hedef[K.kapakR] = max(_hedef[K.kapakR], min(1, k));
    }
    if (tepki != null) tepkiPozu(_hedef, tur, tepki!, tepkiSaat);
  }

  void _bakisEkle() {
    final uyku = _agirlik[Ruh.uykulu.index];
    if (bakisX != null && _bakisKalan > 0) {
      final e = yumusat(0, .5, _bakisKalan) * (1 - uyku);
      _hedef[K.bakX] += (bakisX! - _hedef[K.bakX]) * e;
      _hedef[K.bakY] += (bakisY! - _hedef[K.bakY]) * e;
      _hedef[K.donX] += (bakisX! * .95 - _hedef[K.donX]) * e;
      _hedef[K.donY] += (bakisY! * .8 - _hedef[K.donY]) * e;
      _hedef[K.basAci] += bakisX! * .1 * e;
      _hedef[K.basX] += bakisX! * 2.5 * e;
      _hedef[K.govde] += bakisX! * .025 * e;
    } else if (_gezKalan > 0) {
      final e = _agirlik[Ruh.bosta.index];
      _hedef[K.bakX] += _gezX * e;
      _hedef[K.bakY] += _gezY * e;
      _hedef[K.donX] += _gezX * .7 * e;
      _hedef[K.donY] += _gezY * .5 * e;
      _hedef[K.basAci] += _gezX * .05 * e;
    }
    // Uyurken yakınına dokunulursa tek gözünü aralar
    if (uyku > .5 && _dikiz > 0) _hedef[K.kapakL] = min(_hedef[K.kapakL], .32);
  }

  void dikizle() => _dikiz = 1.4;

  void _adim(double dt) {
    saat += dt;
    final e = 1 - exp(-dt * 9);
    for (var i = 0; i < _agirlik.length; i++) {
      _agirlik[i] += ((i == _ruh.index ? 1 : 0) - _agirlik[i]) * e;
      _ruhSaat[i] += dt;
    }
    _zamanla(dt);
    _hedefle();
    for (var i = 0; i < K.adet; i++) {
      final k = yaySertlik[i];
      if (k == 0) {
        p[i] = _hedef[i];
      } else {
        _hiz[i] += ((_hedef[i] - p[i]) * k - 2 * yaySonum[i] * sqrt(k) * _hiz[i]) * dt;
        p[i] += _hiz[i] * dt;
      }
    }
    // Kulak, kuyruk, atkı ve şapka gövdenin hızına gecikerek uyar
    final vy = (p[K.y] - _oncekiY) / dt, basHiz = (p[K.basAci] + p[K.egim] + p[K.govde] - _oncekiBas) / dt;
    final ivme = (vy - _oncekiVy).clamp(-60.0, 60.0);
    _oncekiY = p[K.y];
    _oncekiVy = vy;
    _oncekiBas = p[K.basAci] + p[K.egim] + p[K.govde];
    final dusey = (vy * .0036).clamp(-.5, .5), yatay = (-basHiz * .22).clamp(-.6, .6);
    _kulUcL.adim(dusey + yatay + p[K.kulL] * .6, dt);
    _kulUcR.adim(-dusey + yatay + p[K.kulR] * .6, dt);
    _kuyOrta.adim(p[K.kuy], dt);
    _kuyUc.adim(_kuyOrta.v, dt);
    _atki.adim(-(p[K.x] * .02) - yatay * .5 - dusey * .5 - p[K.egim] - p[K.govde] + .05 * sin(saat * 1.9), dt);
    _sapkaHiz += (-ivme * .28 - sapka * 120 * dt - _sapkaHiz * 7 * dt);
    sapka += _sapkaHiz * dt;
    if (sapka > 0) {
      sapka = 0;
      _sapkaHiz = -_sapkaHiz.abs() * .3;
    }
    if (sapka < -12) {
      sapka = -12;
      _sapkaHiz = 0;
    }
    for (final q in parcalar) {
      if (!q.canli) continue;
      q.yas += dt;
      q.x += q.vx * dt;
      q.y += q.vy * dt;
      if (q.tur == ParcaTuru.puf) {
        q.vx *= 1 - 4 * dt;
        q.vy *= 1 - 4 * dt;
      }
    }
  }

  void _zamanla(double dt) {
    _bakisKalan -= dt;
    _gezKalan -= dt;
    _dikiz -= dt;
    _kirp += dt;
    if ((_sonrakiKirp -= dt) <= 0) {
      _kirp = 0;
      _ikili = !_ikili && _r.nextDouble() < .25;
      _sonrakiKirp = _ikili ? .3 : 1.8 + _r.nextDouble() * 3.4;
    }
    if ((_sonrakiKulak -= dt) <= 0) {
      _sonrakiKulak = 1.6 + _r.nextDouble() * 4;
      final g = (_r.nextBool() ? 1 : -1) * (3.5 + _r.nextDouble() * 2.5);
      _r.nextBool() ? _hiz[K.kulL] += g : _hiz[K.kulR] += g;
    }
    if (_ruh == Ruh.bosta && tepki == null) {
      if ((_sonrakiBakis -= dt) <= 0) {
        _sonrakiBakis = 2.6 + _r.nextDouble() * 3.4;
        _gezKalan = 1 + _r.nextDouble() * 1.2;
        _gezX = (_r.nextDouble() * 2 - 1).sign * (.45 + _r.nextDouble() * .5);
        _gezY = _r.nextDouble() * 1.1 - .7;
      }
      if ((_sonrakiNumara -= dt) <= 0) {
        _sonrakiNumara = 8 + _r.nextDouble() * 9;
        tepkiVer(const [Tepki.esne, Tepki.kasin, Tepki.gosteri, Tepki.gosteri][_r.nextInt(4)]);
      }
    }
    if (tepki != null) {
      tepkiSaat += dt;
      // Basılı tutuldukça baş sallama döngüsü tam turla başa sarar
      if (oksaniyor && tepki == Tepki.sev && tepkiSaat > 1.15) tepkiSaat -= 1 / 1.05;
      if (tepki == Tepki.sev && tepkiSaat < tepki!.sure - .3 && (_kalpSaat -= dt) <= 0) {
        _kalpSaat = .26;
        _parcaEkle(ParcaTuru.kalp, 100 + (_r.nextDouble() * 2 - 1) * 62, 34 + _r.nextDouble() * 14, (_r.nextDouble() - .5) * 22, -34 - _r.nextDouble() * 12, 1.15, 9 + _r.nextDouble() * 5);
      }
      if (!_patladi && ((tepki == Tepki.hapsu && tepkiSaat > .88) || ((tepki == Tepki.cakSol || tepki == Tepki.cakSag) && tepkiSaat > .24))) {
        _patladi = true;
        _patlat();
      }
      if (tepkiSaat >= tepki!.sure) tepki = null;
    }
    if (_ruh == Ruh.uykulu && (_zzzSaat -= dt) <= 0) {
      _zzzSaat = 1.15;
      _parcaEkle(ParcaTuru.zzz, 184, 44, 3, -19, 2.5, 11);
    }
    if (_ruh == Ruh.dans && (_notaSaat -= dt) <= 0) {
      _notaSaat = .98;
      final sag = _r.nextBool();
      _parcaEkle(ParcaTuru.nota, sag ? 178 : 22, 62, sag ? 7 : -7, -30, 1.5, 10);
    }
  }

  void _patlat() {
    if (tepki == Tepki.hapsu) {
      // Hapşırık damlaları ağızdan iki yana saçılır
      for (var i = 0; i < 6; i++) {
        final yan = i.isEven ? 1.0 : -1.0, a = .1 + .22 * i + _r.nextDouble() * .2, h = 190 + _r.nextDouble() * 130;
        _parcaEkle(ParcaTuru.puf, 100 + yan * 24, 128, yan * h * cos(a), h * .6 * sin(a), .6, 3.5 + _r.nextDouble() * 4.5);
      }
      return;
    }
    final mx = tepki == Tepki.cakSol ? 28.0 : 172.0;
    for (var i = 0; i < 5; i++) {
      final a = 2 * pi * i / 5 - pi / 2;
      _parcaEkle(ParcaTuru.yildiz, mx + 14 * cos(a), 118 + 14 * sin(a), 60 * cos(a), 60 * sin(a), .55, 7);
    }
  }

  void _parcaEkle(ParcaTuru t, double x, double y, double vx, double vy, double omur, double boy) {
    parcalar[_parcaSira++ % parcalar.length]
      ..tur = t
      ..x = x
      ..y = y
      ..vx = vx
      ..vy = vy
      ..yas = 0
      ..omur = omur
      ..boy = boy
      ..faz = _r.nextDouble() * 6;
  }
}
