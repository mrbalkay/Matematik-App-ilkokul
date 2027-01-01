// Oyun çatısı: üst çubuk, soru, sahne ve karakterin konuştuğu alt bölüm. Bir tur [turSorusu] sorudur.

import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../cekirdek/durum.dart';
import '../cekirdek/mufredat.dart';
import '../cekirdek/ses.dart';
import '../cekirdek/sorular.dart';
import '../cekirdek/tema.dart';
import '../ekranlar/odul.dart';
import '../karakterler/karakter.dart';
import '../uygulama.dart';
import 'sahne.dart';
import 'sahne_kur.dart';

class OyunEkrani extends StatefulWidget {
  const OyunEkrani({super.key, required this.ada, this.uretici});
  final Ada ada;

  /// Testlerde tohumlu üretici verilir
  final SoruUretici? uretici;

  @override
  State<OyunEkrani> createState() => _OyunEkraniState();
}

class _OyunEkraniState extends State<OyunEkrani> with WidgetsBindingObserver {
  late final SoruUretici _uretici = widget.uretici ?? SoruUretici();
  late final Durum _durum = context.read<Durum>();
  late final Uyarlama _uyarlama = Uyarlama(_durum.konu(widget.ada).seviye);
  final _oncekiler = <String>{};
  late Soru _soru;
  int _sira = 0;
  int _ilkDogru = 0;
  bool _yanlisOldu = false;
  bool _dogruOldu = false;
  Ruh _ruh = Ruh.konusuyor;
  Timer? _gecis, _bosluk, _ruhSure;
  late final Timer _sayac;
  bool _onde = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _soruHazirla();
    _sayac = Timer.periodic(const Duration(seconds: 5), (_) {
      if (_onde) _durum.sureEkle(5);
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _gecis?.cancel();
    _bosluk?.cancel();
    _ruhSure?.cancel();
    _sayac.cancel();
    Ses.sus();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    _onde = s == AppLifecycleState.resumed;
    if (!_onde) Ses.sus();
  }

  void _soruHazirla() {
    _soru = _uretici.uret(widget.ada, _uyarlama.seviye, oncekiler: _oncekiler);
    _oncekiler.add(_soru.imza);
    _yanlisOldu = false;
    _dogruOldu = false;
    _ruh = Ruh.bosta;
    Ses.konus(_soru.okunus);
    _bosluguIzle();
  }

  /// Uzun süre dokunulmazsa soru bir kez daha okunur, sonra karakterin uykusu gelir
  void _bosluguIzle() {
    _bosluk?.cancel();
    if (_ruh == Ruh.uykulu) setState(() => _ruh = Ruh.bosta);
    _bosluk = Timer(const Duration(seconds: 14), () {
      if (!mounted || _dogruOldu) return;
      Ses.konus(_yanlisOldu ? _soru.ipucuOkunus ?? _soru.ipucu : _soru.okunus);
      _bosluk = Timer(const Duration(seconds: 14), () {
        if (mounted && !_dogruOldu) setState(() => _ruh = Ruh.uykulu);
      });
    });
  }

  void _yanit(bool dogru) {
    if (_dogruOldu || !mounted) return;
    _ruhSure?.cancel();
    if (!dogru) {
      setState(() {
        _yanlisOldu = true;
        _ruh = Ruh.dusunuyor;
      });
      Ses.cal(Efekt.yanlis, ses: .5);
      Ses.konus(_soru.ipucuOkunus ?? _soru.ipucu);
      _ruhSure = Timer(const Duration(milliseconds: 2600), () {
        if (mounted && !_dogruOldu) setState(() => _ruh = Ruh.bosta);
      });
      return;
    }
    _bosluk?.cancel();
    final ilk = !_yanlisOldu;
    if (ilk) _ilkDogru++;
    _uyarlama.isle(ilk);
    _durum.soruIsle(widget.ada, ilkDenemedeDogru: ilk, yeniSeviye: _uyarlama.seviye);
    Ses.sus();
    Ses.cal(Efekt.dogru);
    setState(() {
      _dogruOldu = true;
      _ruh = Ruh.mutlu;
    });
    _gecis = Timer(kutlamaSuresi(_soru.oyun), _ilerle);
  }

  void _ilerle() {
    if (!mounted) return;
    if (_sira + 1 >= turSorusu) {
      final sonuc = _durum.turBitir(widget.ada, _ilkDogru);
      unawaited(Navigator.of(context).pushReplacement(gecis<void>(OdulEkrani(sonuc: sonuc))));
      return;
    }
    setState(() {
      _sira++;
      _soruHazirla();
    });
  }

  @override
  Widget build(BuildContext context) {
    final profil = context.select<Durum, Profil?>((d) => d.profil);
    final tur = profil?.tur ?? KarakterTuru.kedi;
    final kiyafet = profil?.kiyafet ?? Kiyafet.yok;
    final koyu = koyuZemin(_soru.oyun);
    final kisa = MediaQuery.sizeOf(context).height < 700;
    final islem = _soru.oyun == OyunTuru.balon || _soru.oyun == OyunTuru.roket;
    final mesaj = _dogruOldu ? _ovgu : (_yanlisOldu ? _soru.ipucu : _yonerge);
    return Scaffold(
      backgroundColor: zemin(_soru.oyun),
      body: Listener(
        behavior: HitTestBehavior.translucent,
        onPointerDown: (_) {
          if (!_dogruOldu) _bosluguIzle();
        },
        child: Column(
          children: [
            SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                child: Column(
                  children: [
                    Row(
                      children: [
                        ZiplayanDugme(
                          key: const ValueKey('haritaya_don'),
                          etiket: 'Haritaya dön',
                          onTap: () => Navigator.of(context).maybePop(),
                          kalinlik: 4,
                          dolgu: EdgeInsets.zero,
                          child: const Icon(Icons.arrow_back_ios_new_rounded, color: Renk.murekkep),
                        ),
                        const SizedBox(width: 12),
                        Expanded(child: _Ilerleme(oran: (_sira + (_dogruOldu ? 1 : 0)) / turSorusu)),
                        const SizedBox(width: 12),
                        YildizRozeti(context.select<Durum, int>((d) => d.profil?.yildiz ?? 0)),
                      ],
                    ),
                    SizedBox(height: kisa ? 2 : 8),
                    Semantics(
                      header: true,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(_soru.yazi, key: const ValueKey('soru'), textAlign: TextAlign.center, style: yazi(islem ? (kisa ? 50 : 66) : 29, renk: koyu ? Colors.white : Renk.murekkep, satir: 1.05)),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: ClipRect(
                child: sahneKur(key: ValueKey('sahne_$_sira'), soru: _soru, onYanit: _yanit, ipucu: _yanlisOldu, tur: tur, kiyafet: kiyafet),
              ),
            ),
            _AltBolum(
              mesaj: mesaj,
              ruh: _ruh,
              tur: tur,
              kiyafet: kiyafet,
              dogru: _dogruOldu,
              kisa: kisa,
              onDinle: () => Ses.konus(_yanlisOldu ? _soru.ipucuOkunus ?? _soru.ipucu : _soru.okunus),
            ),
          ],
        ),
      ),
    );
  }

  String get _ovgu => const ['Harika, doğru buldun!', 'Süpersin!', 'Çok güzel!', 'Aferin sana!', 'Başardın!', 'Muhteşem!'][_sira % 6];

  String get _yonerge => switch (_soru.oyun) {
        OyunTuru.balon => 'Doğru balona dokun ve patlat.',
        OyunTuru.meyve => _soru.topla ? 'Elmaları sepete taşı.' : 'Elmalara dokunarak say.',
        OyunTuru.tren => 'Doğru vagonu boş yere getir.',
        OyunTuru.roket => _soru.bolme ? '${_soru.a} yıldızı ${_soru.b} rokete eşit paylaştır.' : '${_soru.a} sıra var, her sırada ${_soru.b} yıldız.',
        OyunTuru.pizza => _soru.topla ? 'Dilimleri tabağa taşı.' : 'Kalan dilimleri say.',
        OyunTuru.dukkan => 'Paraları tezgâha koy.',
      };
}

/// Yıldız sayısını gösteren beyaz rozet; sayı artınca zıplar
class YildizRozeti extends StatelessWidget {
  const YildizRozeti(this.sayi, {super.key});
  final int sayi;

  @override
  Widget build(BuildContext context) => Semantics(
        label: '$sayi yıldız',
        excludeSemantics: true,
        child: Container(
          height: 44,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(22)),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.star_rounded, color: Renk.gunes, size: 28),
              const SizedBox(width: 4),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 350),
                transitionBuilder: (c, a) => ScaleTransition(scale: CurvedAnimation(parent: a, curve: Curves.elasticOut), child: c),
                child: Text('$sayi', key: ValueKey(sayi), style: yazi(20)),
              ),
            ],
          ),
        ),
      );
}

class _Ilerleme extends StatelessWidget {
  const _Ilerleme({required this.oran});
  final double oran;

  @override
  Widget build(BuildContext context) => Semantics(
        label: 'Turun yüzde ${(oran * 100).round()} kadarı bitti',
        child: Container(
          height: 22,
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(11)),
          alignment: Alignment.centerLeft,
          child: AnimatedFractionallySizedBox(
            duration: const Duration(milliseconds: 600),
            curve: Curves.easeOutBack,
            widthFactor: oran.clamp(.07, 1),
            heightFactor: 1,
            child: const DecoratedBox(decoration: BoxDecoration(color: Renk.yaprak, borderRadius: BorderRadius.all(Radius.circular(7)))),
          ),
        ),
      );
}

class _AltBolum extends StatelessWidget {
  const _AltBolum({required this.mesaj, required this.ruh, required this.tur, required this.kiyafet, required this.dogru, required this.kisa, required this.onDinle});
  final String mesaj;
  final Ruh ruh;
  final KarakterTuru tur;
  final Kiyafet kiyafet;
  final bool dogru;
  final bool kisa;
  final VoidCallback onDinle;

  @override
  Widget build(BuildContext context) {
    final boy = kisa ? 84.0 : 104.0;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      color: dogru ? const Color(0xFFB5EFC2) : const Color(0xFFDDF3F9),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: boy,
          child: Row(
            children: [
              const SizedBox(width: 8),
              // Başı beyaz bölümün üstüne taşar
              SizedBox(
                width: boy * .98,
                height: boy,
                child: OverflowBox(
                  alignment: Alignment.bottomCenter,
                  maxHeight: boy * 1.2,
                  child: ValueListenableBuilder(
                    valueListenable: Ses.konusuyor,
                    builder: (_, konusuyor, _) => Karakter(tur: tur, kiyafet: kiyafet, ruh: konusuyor && (ruh == Ruh.bosta || ruh == Ruh.dusunuyor) ? Ruh.konusuyor : ruh, boyut: boy * .98),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Semantics(
                  liveRegion: true,
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 250),
                    layoutBuilder: (c, o) => Stack(alignment: Alignment.centerLeft, children: [?c]),
                    child: Text(mesaj, key: ValueKey(mesaj), maxLines: 3, overflow: TextOverflow.ellipsis, style: yazi(dogru ? 24 : 18, kalinlik: FontWeight.w700, satir: 1.18)),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              ZiplayanDugme(
                etiket: 'Soruyu dinle',
                renk: Renk.murekkep,
                altRenk: Colors.black,
                kalinlik: 4,
                sesli: false,
                dolgu: const EdgeInsets.all(10),
                onTap: onDinle,
                child: const Icon(Icons.volume_up_rounded, color: Colors.white, size: 28),
              ),
              const SizedBox(width: 14),
            ],
          ),
        ),
      ),
    );
  }
}
