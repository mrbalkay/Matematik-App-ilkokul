// Kuklanın duruşu: her kanal bir eklem ya da yüz parçasıdır. Ruh hâlleri ve tepkiler bu kanallara yazar.
//
// Birimler onaylanan çizimin 200 x 230 alanındadır; açılar radyandır.

import 'dart:math';
import 'dart:typed_data';

import 'karakter.dart';

typedef Poz = Float64List;

/// Kanal sıraları
abstract final class K {
  static const x = 0, y = 1, esne = 2, egim = 3, takla = 4;
  static const govde = 5, nefes = 6;
  static const basX = 7, basY = 8, basAci = 9, donX = 10, donY = 11;
  static const bakX = 12, bakY = 13, sasi = 14;
  static const kapakL = 15, kapakR = 16, kisik = 17, gozBuyuk = 18, sersem = 19;
  static const kasGor = 20, kasY = 21, kasAci = 22;
  static const acik = 23, genis = 24, gulus = 25, dil = 26, burun = 27, yanak = 28;
  static const elLx = 29, elLy = 30, elRx = 31, elRy = 32, onL = 33, onR = 34, avucL = 35, avucR = 36;
  static const ayLx = 37, ayLy = 38, ayRx = 39, ayRy = 40;
  static const kulL = 41, kulR = 42, kuy = 43, kivrim = 44;
  static const adet = 45;
}

/// Yay sertliği ve sönümü; 0: yaysız, hedef aynen uygulanır
final List<double> yaySertlik = _tablo(0, {
  K.govde: 150, K.basX: 190, K.basY: 260, K.basAci: 150, K.donX: 120, K.donY: 120, //
  K.bakX: 420, K.bakY: 420, K.sasi: 300, K.kapakL: 2600, K.kapakR: 2600, K.kisik: 900, K.gozBuyuk: 320,
  K.kasGor: 200, K.kasY: 260, K.kasAci: 220, K.acik: 900, K.genis: 600, K.gulus: 260, K.dil: 200, K.yanak: 200,
  K.elLx: 210, K.elLy: 210, K.elRx: 210, K.elRy: 210, K.onL: 500, K.onR: 500, K.avucL: 300, K.avucR: 300,
  K.ayLx: 400, K.ayLy: 500, K.ayRx: 400, K.ayRy: 500, K.kulL: 260, K.kulR: 260, K.kivrim: 90, //
});
final List<double> yaySonum = _tablo(.55, {
  K.bakX: .85, K.bakY: .85, K.kapakL: 1, K.kapakR: 1, K.kisik: .9, K.acik: .8, K.onL: 1, K.onR: 1, K.kasGor: 1, K.avucL: .6, K.avucR: .6, //
  K.kulL: .28, K.kulR: .28, K.basAci: .48, K.donX: .8, K.donY: .8, K.ayLy: .8, K.ayRy: .8, K.gulus: .8, K.dil: .7,
});

List<double> _tablo(double v, Map<int, double> m) => List.generate(K.adet, (i) => m[i] ?? v);

double yumusat(double a, double b, double v) {
  final t = ((v - a) / (b - a)).clamp(0.0, 1.0);
  return t * t * (3 - 2 * t);
}

/// 0'dan 1'e çıkıp 0'a dönen zarf
double zarf(double t, double sure, {double gir = .12, double cik = .25}) => yumusat(0, gir, t) * (1 - yumusat(sure - cik, sure, t));

void _karis(Poz p, int k, double v, double e) => p[k] += (v - p[k]) * e;

void _eller(Poz p, double lx, double ly, double rx, double ry, [double e = 1]) {
  _karis(p, K.elLx, lx, e);
  _karis(p, K.elLy, ly, e);
  _karis(p, K.elRx, rx, e);
  _karis(p, K.elRy, ry, e);
}

/// Bir zıplama: çömel, fırla, uç, ezilerek kon. [f] 0..1
void _zipla(Poz p, double f, double boy, [double guc = 1]) {
  if (f < .2) {
    p[K.esne] -= .13 * guc * sin(pi * .5 * yumusat(0, .16, f)) * (1 - yumusat(.16, .2, f));
  } else if (f < .74) {
    final u = (f - .2) / .54;
    p[K.y] -= boy * 4 * u * (1 - u);
    final hiz = (1 - 2 * u).abs();
    p[K.esne] += .11 * guc * hiz * hiz;
    final sark = 6 * sin(pi * u);
    p[K.ayLy] += sark;
    p[K.ayRy] += sark * .6;
    p[K.ayLx] -= 3 * sin(pi * u);
    p[K.ayRx] += 3 * sin(pi * u);
  } else {
    final u = (f - .74) / .26;
    p[K.esne] += guc * (-.17 * sin(pi * min(1, u * 1.7)) * (1 - u) + .035 * sin(2 * pi * u) * u);
  }
}

void varsayilan(Poz p, KarakterTuru tur) {
  p.fillRange(0, K.adet, 0);
  p[K.gulus] = 1;
  p[K.gozBuyuk] = 1;
  p[K.yanak] = 1;
  tur == KarakterTuru.penguen ? _eller(p, 33, 178, 167, 178) : _eller(p, 70, 181, 130, 181);
}

const _agizlar = [(.5, .1), (.2, .5), (.75, -.2), (.35, -.9), (.08, .2), (.6, .4), (.3, -.5), (.85, .1), (.15, .6), (.5, -.8), (.05, 0.0), (.45, .3)];

/// [t] kuklanın genel saati, [r] bu ruh hâline girileli geçen süre
void ruhPozu(Poz p, KarakterTuru tur, Ruh ruh, double t, double r) {
  varsayilan(p, tur);
  final kedi = tur == KarakterTuru.kedi, kopek = tur == KarakterTuru.kopek, tavsan = tur == KarakterTuru.tavsan, penguen = tur == KarakterTuru.penguen;
  final nefes = sin(2 * pi * t / 3.1);
  p[K.nefes] = .016 * nefes;
  p[K.basY] = -1.3 * nefes;
  switch (ruh) {
    case Ruh.bosta:
      final s = sin(2 * pi * t / 6.7);
      p[K.govde] = .03 * s;
      p[K.basAci] = -.035 * s + .02 * sin(2 * pi * t / 4.3);
      p[K.elLy] += 1.2 * nefes;
      p[K.elRy] += 1.2 * nefes;
      if (kedi) p[K.kuy] = .2 * sin(2 * pi * t / 2.7) + .08 * sin(2 * pi * t / 1.1);
      if (kopek) {
        // Kuyruk aralıklı ve hızlı sallanır
        final coskulu = yumusat(-.2, .5, sin(2 * pi * t / 5.3));
        p[K.kuy] = (.06 + .24 * coskulu) * sin(2 * pi * t * 2.6);
        p[K.dil] = .75 * yumusat(.1, .6, sin(2 * pi * t / 9));
        p[K.acik] = .3 * p[K.dil];
      }
      if (tavsan) {
        p[K.burun] = yumusat(-.1, .3, sin(2 * pi * t / 2.9)) * sin(2 * pi * t * 5.5);
        p[K.kuy] = .25 * max(0, sin(2 * pi * t / 3.3)) * sin(2 * pi * t * 4);
      }
      if (penguen) {
        // Ayaktan ayağa badi badi
        final w = sin(2 * pi * t / 2.3);
        p[K.egim] = .035 * w;
        p[K.ayLy] = -3 * max(0, w - .2);
        p[K.ayRy] = -3 * max(0, -w - .2);
        p[K.elLx] -= 2 + 2 * w;
        p[K.elRx] += 2 - 2 * w;
        p[K.kuy] = .15 * w;
      }
    case Ruh.mutlu:
      final peri = tavsan ? .86 : (penguen ? .8 : .94), f = (r / peri) % 1;
      final boy = (8 + 17 * exp(-r / 3.2)) * (tavsan ? 1.3 : 1) * (penguen ? .7 : 1);
      _zipla(p, f, boy, .6 + .5 * exp(-r / 3.2));
      final sira = (r / peri).floor();
      final dal = sin(2 * pi * r / peri);
      if (penguen) {
        final cirp = sin(2 * pi * r * 5.5);
        _eller(p, 14 + 3 * cirp, 138 - 16 * cirp, 186 - 3 * cirp, 138 - 16 * cirp);
        p[K.egim] = .07 * sin(pi * r / peri);
      } else {
        _eller(p, 25 - 4 * dal, 112 + 5 * dal, 175 + 4 * dal, 112 + 5 * dal);
      }
      // Gözler sırayla kapanıp açılır: hem sevinç hem ışıltı görünür
      p[K.kisik] = sira % 3 == 2 ? 0 : yumusat(.1, .3, r);
      p[K.gozBuyuk] = 1.06;
      p[K.acik] = .92 + .08 * dal;
      p[K.genis] = .15;
      p[K.yanak] = 1.15;
      p[K.basAci] = .075 * sin(pi * r / peri);
      p[K.donY] = -.35;
      p[K.kulL] = -.06;
      p[K.kulR] = .06;
      p[K.kuy] = kopek ? .42 * sin(2 * pi * r * 4.6) : .3 * sin(2 * pi * r * 2.4);
      p[K.kivrim] = .15;
      if (kopek) {
        p[K.dil] = 1;
        p[K.acik] = .75;
      }
    case Ruh.dusunuyor:
      // Ara sıra öbür yana bakıp yeniden düşünür
      final yon = sin(2 * pi * r / 6.4) > -.55 ? 1.0 : -1.0;
      final tik = pow(max(0, sin(2 * pi * r / 1.7)), 6) * sin(2 * pi * r * 3.4);
      p[K.basAci] = .12 * yon + .015 * sin(2 * pi * r / 2.3);
      p[K.govde] = .02 * yon;
      p[K.bakX] = .6 * yon;
      p[K.bakY] = -.95;
      p[K.donX] = .35 * yon;
      p[K.donY] = -.35;
      p[K.kasGor] = 1;
      p[K.kasY] = -3.5;
      p[K.kasAci] = .2 * yon;
      p[K.gulus] = .25;
      p[K.genis] = -.35;
      p[K.elRx] = penguen ? 124 : 119;
      p[K.elRy] = 141 + 2.5 * tik;
      p[K.onR] = 1;
      p[K.kulL] = -.05;
      p[K.kulR] = .14;
      p[K.kuy] = .2 * sin(2 * pi * t / 4.2);
      if (tavsan) p[K.burun] = .6 * sin(2 * pi * t * 4) * max(0, sin(2 * pi * t / 2.6));
    case Ruh.konusuyor:
      final hece = r * 6.6, h = hece.floor();
      final sus = (r % 3.3) > 2.95;
      final (a, g) = _agizlar[(h * 5 + h ~/ 12) % _agizlar.length];
      p[K.acik] = sus ? 0 : a;
      p[K.genis] = sus ? 0 : g;
      final vurgu = sin(2 * pi * r / 1.3);
      p[K.basAci] = .055 * sin(2 * pi * r / 2.1);
      p[K.basY] += 1.8 * vurgu;
      p[K.donX] = .3 * sin(2 * pi * r / 3.7);
      p[K.kasGor] = .9;
      p[K.kasY] = -2.5 * max(0, vurgu);
      p[K.kasAci] = .08;
      p[K.govde] = .025 * sin(2 * pi * r / 2.6);
      // Patilerle sırayla anlatır
      final sag = yumusat(-.25, .25, sin(2 * pi * r / 6.6 + .5)), sol = 1 - sag;
      final dx = 7 * sin(2 * pi * r / 1.3), dy = 7 * cos(2 * pi * r / 1.3);
      final lx = p[K.elLx], ly = p[K.elLy], rx = p[K.elRx], ry = p[K.elRy];
      _eller(p, lx + (26 - lx - dx) * sol, ly + (146 - ly + dy) * sol, rx + (174 - rx + dx) * sag, ry + (146 - ry + dy) * sag);
      p[K.avucL] = .9 * sol;
      p[K.avucR] = .9 * sag;
      p[K.kuy] = (kopek ? .2 : .16) * sin(2 * pi * r * (kopek ? 2.4 : .5));
      if (kopek) p[K.dil] = sus ? .5 : 0;
    case Ruh.uykulu:
      final f = (r % 4.6) / 4.6;
      final dus = yumusat(.05, .74, f) * (1 - yumusat(.8, .87, f));
      final soluk = sin(2 * pi * r / 4.6);
      p[K.nefes] = .03 * soluk;
      p[K.basY] = 2 - 1.5 * soluk + 7 * dus;
      p[K.basAci] = .04 + .13 * dus;
      p[K.govde] = .03 * dus;
      p[K.kapakL] = .56 + .44 * yumusat(.15, .7, dus);
      p[K.kapakR] = .62 + .38 * yumusat(.1, .6, dus);
      p[K.bakY] = .5;
      p[K.donY] = .5 * dus;
      p[K.gulus] = .95;
      p[K.genis] = -.4;
      p[K.acik] = .16 * max(0, soluk) * dus;
      p[K.kulL] = -.2 - .1 * dus;
      p[K.kulR] = .2 + .1 * dus;
      p[K.kuy] = .1 * sin(2 * pi * r / 4.6);
      p[K.kivrim] = -.12;
      if (penguen) p[K.egim] = .03 * sin(2 * pi * r / 4.6);
    case Ruh.dans:
      _dans(p, tur, r);
  }
}

void _dans(Poz p, KarakterTuru tur, double r) {
  const hiz = 2.05; // vuruş/sn
  final v = r * hiz, s = sin(pi * v), c = cos(pi * v), ic = v % 1, dortlu = (v ~/ 4) % 2 == 0;
  final vur = -cos(2 * pi * v); // her vuruşta bir iniş çıkış
  p[K.acik] = .6 + .25 * vur;
  p[K.genis] = .1;
  p[K.yanak] = 1.15;
  p[K.kisik] = (v ~/ 2) % 4 < 2 ? 1 : 0;
  p[K.kuy] = .34 * s;
  switch (tur) {
    case KarakterTuru.kedi:
      // Disko: kalça bir yana, baş öbür yana, patiler sırayla yukarı
      p[K.x] = 7 * s;
      p[K.egim] = .07 * s;
      p[K.govde] = .1 * s;
      p[K.basAci] = -.17 * s;
      p[K.esne] = .035 * vur;
      p[K.ayLy] = -7 * max(0, s);
      p[K.ayRy] = -7 * max(0, -s);
      final u = .5 + .5 * s;
      dortlu ? _eller(p, 26 + 20 * u, 108 + 60 * u, 154 + 20 * u, 168 - 60 * u) : _eller(p, 24 + 8 * c, 122 + 16 * s, 176 + 8 * c, 122 - 16 * s);
      p[K.kulL] = -.1 * s;
      p[K.kulR] = -.1 * s;
    case KarakterTuru.kopek:
      // Kalça sallama: iki kol birlikte bir yana savrulur
      p[K.x] = -6 * s;
      p[K.govde] = -.13 * s;
      p[K.egim] = .03 * s;
      p[K.basAci] = .15 * s;
      p[K.esne] = .05 * vur;
      _eller(p, 48 + 26 * s, dortlu ? 168 : 126 + 8 * c, 152 + 26 * s, dortlu ? 168 : 126 - 8 * c);
      p[K.ayLy] = -6 * max(0, -s);
      p[K.ayRy] = -6 * max(0, s);
      p[K.dil] = 1;
      p[K.kuy] = .4 * sin(2 * pi * r * 4.1);
    case KarakterTuru.tavsan:
      // Her vuruşta bir yana zıplar
      _zipla(p, ic, 15, .7);
      final yan = (v.floor().isEven ? 1.0 : -1.0);
      p[K.x] = 10 * yan * (2 * yumusat(.2, .74, ic) - 1);
      p[K.egim] = .07 * yan * sin(pi * ic);
      p[K.basAci] = .12 * yan * (2 * yumusat(.2, .8, ic) - 1);
      dortlu ? _eller(p, 66, 150 - 8 * vur, 134, 150 + 8 * vur) : _eller(p, 30, 116 + 6 * vur, 170, 116 + 6 * vur);
      p[K.burun] = .6 * sin(2 * pi * r * 5);
    case KarakterTuru.penguen:
      // Badi badi: bir ayaktan öbürüne, kanatlar çırpar
      p[K.egim] = .17 * s;
      p[K.x] = 5 * s;
      p[K.basAci] = -.12 * s;
      p[K.esne] = .03 * vur;
      p[K.ayLy] = -9 * max(0, s);
      p[K.ayRy] = -9 * max(0, -s);
      final cirp = dortlu ? s : vur;
      _eller(p, 16, 150 - 24 * cirp, 184, 150 + (dortlu ? 24 : -24) * cirp);
  }
}

/// Dokunma tepkileri ve boştayken yapılan küçük numaralar
enum Tepki {
  sev(1.5, .6),
  kikir(1.15, .25),
  hapsu(1.7, .15),
  cakSol(1.3, .5),
  cakSag(1.3, .5),
  kuyruk(.95, .2),
  taklaAt(3.1, 1.4),
  esne(2.5, 1.1),
  kasin(1.9, .7),
  gosteri(1.7, .6);

  const Tepki(this.sure, this.durakta);
  final double sure;

  /// "Hareketi azalt" açıkken gösterilen an
  final double durakta;

  bool get kendiliginden => index >= Tepki.esne.index;
}

/// Tepkiyi [t]. saniyesindeki hâliyle duruşun üstüne işler
void tepkiPozu(Poz p, KarakterTuru tur, Tepki k, double t, {bool duragan = false}) {
  final penguen = tur == KarakterTuru.penguen;
  final e = zarf(t, k.sure);
  void y(int i, double v, [double a = 1]) => _karis(p, i, v, e * a);
  switch (k) {
    case Tepki.sev:
      y(K.kisik, 1);
      y(K.kapakL, 0);
      y(K.kapakR, 0);
      y(K.acik, 0);
      y(K.gulus, 1.25);
      y(K.genis, .2);
      y(K.yanak, 1.35);
      y(K.basAci, .13 * sin(2 * pi * t * 1.05), .9);
      y(K.basY, 3);
      y(K.kulL, -.26);
      y(K.kulR, .26);
      y(K.dil, tur == KarakterTuru.kopek ? .8 : 0);
      y(K.onL, 0);
      y(K.onR, 0);
      if (!duragan) p[K.x] += e * .9 * sin(t * 62);
      p[K.kuy] += e * .22 * sin(2 * pi * t * (tur == KarakterTuru.kopek ? 4.2 : 2.1));
    case Tepki.kikir:
      final s = exp(-t * 2.1);
      if (!duragan) {
        p[K.esne] += -.16 * s * cos(t * 21) * yumusat(0, .05, t);
        p[K.egim] += .06 * s * sin(t * 26);
      }
      y(K.kisik, 1);
      y(K.acik, .8);
      y(K.genis, .1);
      y(K.basAci, .1 * sin(t * 11), .8);
      y(K.donY, -.4);
      y(K.yanak, 1.3);
      penguen ? _eller(p, 52, 172, 148, 172, e) : _eller(p, 84, 176, 116, 176, e);
      y(K.ayLy, -5 * max(0, sin(t * 17)));
      y(K.ayRy, -5 * max(0, -sin(t * 17)));
      p[K.kuy] += e * .3 * sin(t * 24);
    case Tepki.hapsu:
      if (t < .3 || duragan) {
        // Burnuna bakıp şaşılaşır
        y(K.sasi, 1);
        y(K.bakY, .5);
        y(K.gozBuyuk, 1.14);
        y(K.acik, 0);
        y(K.genis, -.6);
        y(K.gulus, .4);
        y(K.kasGor, 1);
        y(K.kasY, -5);
        y(K.kisik, 0);
      } else if (t < .86) {
        final u = yumusat(.3, .8, t);
        y(K.basY, -7 * u);
        y(K.basAci, -.1 * u);
        y(K.donY, -.9 * u);
        y(K.kapakL, t > .5 ? 1 : 0);
        y(K.kapakR, t > .5 ? 1 : 0);
        y(K.kisik, 0);
        y(K.acik, .6 * u);
        y(K.genis, -.9);
        y(K.kulL, -.2 * u);
        y(K.kulR, .2 * u);
        p[K.esne] += .05 * u * e;
        p[K.burun] += e * sin(t * 45);
      } else {
        final u = exp(-(t - .86) * 5.5);
        p[K.esne] += -.17 * u * cos((t - .86) * 17);
        y(K.basY, 12 * u);
        y(K.basAci, .12 * u * cos((t - .86) * 20));
        y(K.donY, .8 * u);
        final kapali = t < 1.12;
        y(K.kapakL, kapali ? 1 : 0);
        y(K.kapakR, kapali ? 1 : 0);
        y(K.kisik, kapali ? 0 : .0);
        y(K.acik, t < 1.0 ? 1 : .1);
        y(K.genis, t < 1.0 ? .2 : 0);
        y(K.yanak, 1.3);
      }
    case Tepki.cakSol || Tepki.cakSag:
      final sol = k == Tepki.cakSol, it = t > .22 ? exp(-(t - .22) * 7) * sin((t - .22) * 24) : 0.0;
      y(sol ? K.elLx : K.elRx, (sol ? 30 : 170) + (sol ? 5 : -5) * it);
      y(sol ? K.elLy : K.elRy, 122 + 9 * it);
      y(sol ? K.avucL : K.avucR, 1.35);
      y(sol ? K.onL : K.onR, 1);
      y(K.govde, sol ? -.07 : .07);
      y(K.basAci, sol ? -.1 : .1);
      y(K.bakX, sol ? -.8 : .8);
      y(K.bakY, .2);
      y(K.kisik, t > .5 && !duragan ? 1 : 0);
      y(K.acik, .8);
      y(K.gozBuyuk, 1.08);
      if (!duragan) p[K.esne] += .06 * it;
    case Tepki.kuyruk:
      _zipla(p, (t / .7).clamp(0.0, 1.0) * (duragan ? 0 : 1), 20);
      y(K.gozBuyuk, 1.18);
      y(K.kisik, 0);
      y(K.kapakL, 0);
      y(K.kapakR, 0);
      y(K.bakX, .95);
      y(K.bakY, .6);
      y(K.donX, .9);
      y(K.acik, .45);
      y(K.genis, -.9);
      y(K.kasGor, 1);
      y(K.kasY, -6);
      y(K.kulL, .1);
      y(K.kulR, -.1);
      p[K.kuy] += e * .5 * sin(t * 30);
      p[K.kivrim] -= e * .35;
    case Tepki.taklaAt:
      if (!duragan && t < .85) {
        final u = yumusat(.1, .78, t);
        p[K.takla] = 2 * pi * u;
        p[K.y] -= 30 * sin(pi * u);
        p[K.esne] -= .1 * sin(pi * yumusat(0, .12, t)) * (1 - u);
        y(K.kapakL, 1);
        y(K.kapakR, 1);
        y(K.acik, .4);
      } else {
        final s = t - .85, sal = 1 - yumusat(1.2, 2.1, s);
        if (!duragan) p[K.esne] -= .16 * exp(-s * 6) * cos(s * 18);
        y(K.sersem, s < 1.85 ? 1 : 0);
        y(K.kisik, 0);
        y(K.basAci, .17 * sin(s * 5.2) * sal);
        y(K.basX, 6 * cos(s * 5.2) * sal);
        y(K.govde, .07 * sin(s * 5.2 - .7) * sal);
        y(K.egim, .04 * sin(s * 5.2 - 1.2) * sal);
        y(K.acik, .35);
        y(K.genis, -.2);
        y(K.dil, tur == KarakterTuru.penguen ? 0 : .8);
        y(K.kulL, -.3);
        y(K.kulR, .3);
        penguen ? _eller(p, 20, 158, 180, 158, e) : _eller(p, 34, 168, 166, 168, e);
      }
    case Tepki.esne:
      final u = yumusat(.15, .9, t) * (1 - yumusat(1.7, 2.1, t));
      y(K.acik, 1.05 * u);
      y(K.genis, -.5);
      y(K.gulus, .35);
      y(K.dil, 0);
      y(K.kapakL, u);
      y(K.kapakR, u);
      y(K.kisik, 0);
      y(K.basAci, -.1 * u);
      y(K.basY, -6 * u);
      y(K.donY, -.8 * u);
      y(K.kulL, -.3 * u);
      y(K.kulR, .3 * u);
      y(K.elRx, penguen ? 150 : 138, u);
      y(K.elRy, 144, u);
      y(K.onR, 1, u);
      p[K.esne] += .05 * u * e;
    case Tepki.kasin:
      if (penguen) {
        // Kanadının altını gagalar
        y(K.basAci, .24);
        y(K.donX, 1);
        y(K.donY, .8);
        y(K.elRx, 190);
        y(K.elRy, 142);
        y(K.kapakR, 1);
        y(K.kapakL, 1);
        y(K.acik, .3 + .3 * sin(t * 24));
        y(K.basY, 3 + 2 * sin(t * 24));
      } else if (tur == KarakterTuru.tavsan) {
        // İki patiyle yüzünü temizler
        final o = 7 * sin(t * 15);
        _eller(p, 66, 118 + o, 134, 118 - o, e);
        y(K.onL, 1);
        y(K.onR, 1);
        y(K.kisik, 1);
        y(K.basAci, .05 * sin(t * 7.5));
        y(K.basY, 3);
      } else {
        // Kulağını kaşır
        final o = sin(t * 30);
        y(K.elRx, 170 + 3 * o);
        y(K.elRy, (tur == KarakterTuru.kopek ? 92 : 74) + 7 * o);
        y(K.onR, 1);
        y(K.basAci, .19 + .02 * o);
        y(K.kapakR, 1);
        y(K.kapakL, 0);
        y(K.kulR, .16 * o);
        y(K.gulus, 1.2);
        y(K.govde, .05);
      }
    case Tepki.gosteri:
      switch (tur) {
        case KarakterTuru.kedi:
          // Kuyruğuna meraklı bakış ve dil çıkarma
          y(K.bakX, .9);
          y(K.bakY, .5);
          y(K.donX, .9);
          y(K.basAci, .09);
          y(K.dil, yumusat(.5, .7, t) * (1 - yumusat(1.2, 1.4, t)));
          p[K.kuy] += .32 * e * sin(t * 9);
        case KarakterTuru.kopek:
          // Merakla başını yana yatırır
          final u = t < .85 ? 1.0 : -1.0;
          y(K.basAci, .25 * u);
          y(K.gozBuyuk, 1.1);
          y(K.kasGor, 1);
          y(K.kasY, -3);
          y(K.kulL, .18);
          y(K.kulR, -.18);
          y(K.dil, 0);
          y(K.acik, 0);
        case KarakterTuru.tavsan:
          if (!duragan) _zipla(p, (t / .8) % 1, 13 * e, e);
          p[K.burun] += e * sin(t * 36);
        case KarakterTuru.penguen:
          // Uçmayı dener
          final c = sin(t * 34);
          _eller(p, 12, 136 - 20 * c, 188, 136 - 20 * c, e);
          y(K.kisik, 0);
          y(K.donY, -.8);
          y(K.kasGor, 1);
          if (!duragan) p[K.y] -= 7 * e * (.5 + .5 * sin(t * 17));
      }
  }
}
