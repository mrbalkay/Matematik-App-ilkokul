// Oyun çatısı: üst çubuk, soru, sahne ve karakterin konuştuğu alt bölüm. Bir tur [turSorusu] sorudur.

import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../cekirdek/durum.dart';
import '../cekirdek/kullanim.dart';
import '../cekirdek/mufredat.dart';
import '../cekirdek/ses.dart';
import '../cekirdek/sorular.dart';
import '../cekirdek/tema.dart';
import '../ekranlar/muzik_dugmesi.dart';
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

  /// Oyunun ekranda durduğu süre
  final _gecen = Stopwatch()..start();

  /// Sahnenin durumuna ulaşmak için; her soruda yenilenir ki sahne baştan kurulsun
  GlobalKey _sahne = GlobalKey();

  /// Son yanlış yanıtta konmuş olan miktar
  int _yanlisKonan = 0;

  /// Ekrandan çıkılırken susuldu; sonraki ekranın konuşması kesilmesin
  bool _cikti = false;

  /// Son doğru yanıtta hemen yazılır: kutlama yarıda kesilse de tur kaybolmaz
  TurSonucu? _sonuc;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _soruHazirla();
    _kullanim('oyun_basladi');
    _sayac = Timer.periodic(const Duration(seconds: 5), (_) {
      if (_onde) _durum.sureEkle(5);
    });
  }

  void _kullanim(String olay, [Map<String, Object> ek = const {}]) => Kullanim.olay(olay, {'ada': widget.ada.id, 'sinif': widget.ada.sinif, 'tur': widget.ada.oyun.name, ...ek});

  @override
  void dispose() {
    if (_sonuc == null) _kullanim('oyun_birakildi', {'soru': _sira + 1, 'saniye': _gecen.elapsed.inSeconds});
    WidgetsBinding.instance.removeObserver(this);
    _gecis?.cancel();
    _bosluk?.cancel();
    _ruhSure?.cancel();
    _sayac.cancel();
    if (!_cikti) Ses.sus();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    final onde = s == AppLifecycleState.resumed;
    if (onde == _onde) return;
    _onde = onde;
    onde ? _gecen.start() : _gecen.stop();
    if (!onde) {
      // Arka planda soru ilerlemez (Ses kendiliğinden susar); dönünce kaldığı yerden sürer
      _gecis?.cancel();
      _bosluk?.cancel();
    } else if (_dogruOldu) {
      _gecisKur();
    } else {
      _bosluguIzle();
    }
  }

  void _soruHazirla() {
    _soru = _uretici.uret(widget.ada, _uyarlama.seviye, oncekiler: _oncekiler);
    _oncekiler.add(_soru.imza);
    _sahne = GlobalKey();
    _yanlisKonan = 0;
    _yanlisOldu = false;
    _dogruOldu = false;
    _ruh = Ruh.bosta;
    Ses.konus(_soru.okunus);
    _bosluguIzle();
  }

  /// Uzun süre dokunulmazsa soru bir kez daha okunur (bir şey konmuşsa Tamam hatırlatılır), sonra karakterin uykusu gelir
  void _bosluguIzle() {
    _bosluk?.cancel();
    if (_ruh == Ruh.uykulu) setState(() => _ruh = Ruh.bosta);
    _bosluk = Timer(const Duration(seconds: 14), () {
      if (!mounted || _dogruOldu) return;
      final s = _sahne.currentState;
      // Yanlış bulunan miktar duruyorsa Tamam değil, ipucu gerekir
      if (s is TamamliSahne && s.konan > 0 && s.konan != _yanlisKonan) {
        Ses.konus('Bitince Tamam’a dokun.');
        s.tamamiGoster();
      } else {
        _oku();
      }
      _bosluk = Timer(const Duration(seconds: 14), () {
        if (mounted && !_dogruOldu) setState(() => _ruh = Ruh.uykulu);
      });
    });
  }

  /// Miktar konan oyunlarda ipucu o ana uyar: eksikse ekletir, fazlaysa geri aldırır
  String get _ipucu => switch (_sahne.currentState) { final TamamliSahne s => s.ipucuYazi, _ => _soru.ipucu };

  void _oku() => Ses.konus(_yanlisOldu ? _soru.ipucuOkunus ?? _ipucu : _soru.okunus);

  void _yanit(bool dogru) {
    if (_dogruOldu || !mounted) return;
    _ruhSure?.cancel();
    if (!dogru) {
      if (_sahne.currentState case final TamamliSahne s) _yanlisKonan = s.konan;
      setState(() {
        _yanlisOldu = true;
        _ruh = Ruh.dusunuyor;
      });
      Ses.cal(Efekt.yanlis, ses: .5);
      _oku();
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
    Ses.konus(_soru.dogruSoz ?? _ovgu);
    setState(() {
      _dogruOldu = true;
      _ruh = Ruh.mutlu;
    });
    if (_sira + 1 >= turSorusu) {
      _sonuc = _durum.turBitir(widget.ada, _ilkDogru);
      _kullanim('oyun_bitti', {'yildiz': _sonuc!.yildiz, 'dogru': _ilkDogru, 'yanlis': turSorusu - _ilkDogru, 'saniye': _gecen.elapsed.inSeconds});
    }
    _gecisKur();
  }

  void _gecisKur() {
    _gecis?.cancel();
    _gecis = Timer(kutlamaSuresi(_soru.oyun), () => _sozBitince(12));
  }

  /// Övgü yarım kalmasın: söz bitene dek, en çok iki saniye beklenir
  void _sozBitince(int kalan) {
    if (!Ses.konusuyor.value || kalan == 0) return _ilerle();
    _gecis = Timer(const Duration(milliseconds: 170), () => _sozBitince(kalan - 1));
  }

  void _sus() {
    _cikti = true;
    _bosluk?.cancel();
    Ses.sus();
  }

  void _ilerle() {
    // Ekran kapanırken de mounted'dır: o sırada geçiş haritanın yerini alırdı
    if (!mounted || ModalRoute.of(context)?.isCurrent != true) return;
    _gecis?.cancel();
    if (_sonuc case final sonuc?) {
      _sus();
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
    final mesaj = _dogruOldu ? _soru.dogruSoz ?? _ovgu : (_yanlisOldu ? _ipucu : _yonerge);
    // Ödül ekranı yıldızları kendisi sayarak ekler; burada erken görünmesin
    final yildiz = context.select<Durum, int>((d) => d.profil?.yildiz ?? 0) - (_sonuc?.yildiz ?? 0) * 5;
    return PopScope(
      // Tur bittiyse geri, kazanılanların gösterildiği ödül ekranına götürür
      canPop: _sonuc == null,
      onPopInvokedWithResult: (kapandi, _) {
        if (!kapandi) return _ilerle();
        _sus();
      },
      child: Scaffold(
        backgroundColor: zemin(_soru.oyun),
        body: Listener(
          behavior: HitTestBehavior.translucent,
          onPointerDown: (_) {
            if (!_dogruOldu) _bosluguIzle();
          },
          child: Column(
            children: [
              Expanded(
                // Alttan üste dizilir ki başlık sahnenin üstüne çizilsin: uçanlar yazının arkasından geçer
                child: Column(
                  verticalDirection: VerticalDirection.up,
                  children: [
                  Expanded(
                    child: ClipRect(
                      clipper: const _UstuAcik(),
                      child: NotificationListener<KonanDegisti>(
                        onNotification: (_) {
                          if (_yanlisOldu) setState(() {});
                          return true;
                        },
                        child: sahneKur(key: _sahne, soru: _soru, onYanit: _yanit, ipucu: _yanlisOldu, tur: tur, kiyafet: kiyafet),
                      ),
                    ),
                  ),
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
                              const SizedBox(width: 10),
                              const MuzikDugmesi(),
                              const SizedBox(width: 8),
                              YildizRozeti(yildiz),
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
                  ],
                ),
              ),
              _AltBolum(
                mesaj: mesaj,
                ruh: _ruh,
                tur: tur,
                kiyafet: kiyafet,
                dogru: _dogruOldu,
                kisa: kisa,
                onDinle: _oku,
              ),
            ],
          ),
        ),
        ),
    );
  }

  String get _ovgu => ovguler[_sira % ovguler.length];

  String get _yonerge => switch (_soru.oyun) {
        OyunTuru.balon => 'Doğru balona dokun ve patlat.',
        OyunTuru.meyve => _soru.topla ? 'Elmaları sepete taşı.' : 'Elmalara dokunarak say.',
        OyunTuru.tren => 'Doğru vagonu boş yere getir.',
        OyunTuru.roket => _soru.bolme ? '${_soru.a} yıldızı ${_soru.b} rokete eşit paylaştır.' : '${_soru.a} sıra var, her sırada ${_soru.b} yıldız.',
        OyunTuru.pizza => _soru.topla ? 'Dilimleri tabağa taşı.' : 'Kalan dilimleri say.',
        OyunTuru.dukkan => 'Paraları tezgâha koy.',
        OyunTuru.tahterevalli => _soru.topla ? 'Sayılara sırayla dokun.' : 'Doğru sayıya dokun.',
        OyunTuru.sekil => _soru.topla ? 'Bulduklarına dokun.' : (_soru.b == SekilGorevi.cevre.index ? 'Dört kenarı topla.' : 'Dokunarak say, sonra seç.'),
        OyunTuru.saat => _soru.topla ? 'Kolları çevir.' : 'Doğru saate dokun.',
      };
}

/// Sahne yanlardan ve alttan kesilir, üstte ekranın kenarına kadar açıktır
class _UstuAcik extends CustomClipper<Rect> {
  const _UstuAcik();

  @override
  Rect getClip(Size b) => Rect.fromLTRB(0, -2000, b.width, b.height);

  @override
  bool shouldReclip(_UstuAcik o) => false;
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
    final tablet = MediaQuery.sizeOf(context).shortestSide >= 600, boy = tablet ? 156.0 : (kisa ? 84.0 : 104.0);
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
                    child: Text(mesaj, key: ValueKey(mesaj), maxLines: 3, overflow: TextOverflow.ellipsis, style: yazi((dogru ? 24 : 18) * (tablet ? 1.4 : 1), kalinlik: FontWeight.w700, satir: 1.18)),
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
                yaricap: tablet ? 36 : 28,
                dolgu: EdgeInsets.all(tablet ? 16 : 10),
                onTap: onDinle,
                child: Icon(Icons.volume_up_rounded, color: Colors.white, size: tablet ? 40 : 28),
              ),
              const SizedBox(width: 14),
            ],
          ),
        ),
      ),
    );
  }
}
