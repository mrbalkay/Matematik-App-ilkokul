// Ses efektleri, arka plan müziği ve Türkçe seslendirme. Ses açılamazsa oyun sessizce sürer.

import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

import 'konusma_paketi.dart';
import 'ses_kaynagi_web.dart' if (dart.library.io) 'ses_kaynagi_dosya.dart';

/// Dosyalar: assets/ses/ altında, efektin adıyla .wav
enum Efekt { dokun, dogru, yanlis, pat, hop, dus, yildiz, tren, roket, para, miyav, hav, cikcik, yut, kutlama }

/// Arka plan müziği. Dosyalar: assets/ses/ altında, adıyla .mp3. Oyunda soru çözülürken geride kalması için daha kısıktır.
enum Muzik {
  acilis(.4),
  oyun(.24);

  const Muzik(this.ses);
  final double ses;
}

abstract final class Ses {
  static bool _acik = true;
  static bool get acik => _acik;
  static set acik(bool v) {
    if (v == _acik) return;
    _acik = v;
    _muzikEsitle();
  }

  /// Yalnızca müzik; sözler ve efektler bundan etkilenmez
  static bool _muzikAcik = true;
  static bool get muzikAcik => _muzikAcik;
  static set muzikAcik(bool v) {
    if (v == _muzikAcik) return;
    _muzikAcik = v;
    _muzikGecir();
  }

  /// Testlerde ses eklentisi yoktur
  static bool devreDisi = false;

  static final List<AudioPlayer> _havuz = [];
  static int _sira = 0;

  /// Bütün konuşma tek oynatıcıdan çıkar: iki söz üst üste binemez
  static AudioPlayer? _konusan;
  static KonusmaPaketi? _paket;

  /// Açılış sürüyor: istenen söz bekletilir
  static bool _aciliyor = true;

  /// Söylenmesi istenen her metin, kaydı olsun olmasın; susturulunca null. Testler dinler.
  @visibleForTesting
  static void Function(String? metin)? dinleyici;

  /// Seslendirme sürerken true: karakterin ağzı oynar
  static final ValueNotifier<bool> konusuyor = ValueNotifier(false);
  static Timer? _sustur;

  /// Son konuşma isteğinin numarası; susunca da artar
  static int _istek = 0;

  /// Oynatıcıya verilen işler sırayla biter: susturma ile başlatma yarışmaz
  static Future<void> _kuyruk = Future.value();

  /// Ses hazır olmadan istenen son konuşma. Dört saniyede bayatlar: eski bir söz sonradan duyulmasın.
  static String? _bekleyen;
  static Timer? _bayatla;

  /// Müzik ayrı oynatıcıdan çıkar; söz başlayınca kısılır
  static AudioPlayer? _muzikci;
  static Muzik? _istenenParca, _calanParca;
  static double _muzikSes = 0;
  static Timer? _kisma;
  static Future<void> _muzikKuyrugu = Future.value();
  static double get _muzikHedefi => (_calanParca ?? _istenenParca)!.ses * (konusuyor.value ? .3 : 1);

  static AppLifecycleListener? _yasam;

  /// Uygulama önde değilken hiçbir ses çıkmaz
  static bool get _onde => switch (WidgetsBinding.instance.lifecycleState) { null || AppLifecycleState.resumed => true, _ => false };

  static Future<void> hazirla({Future<KonusmaPaketi> Function() yukle = KonusmaPaketi.yukle}) async {
    if (devreDisi) return;
    _aciliyor = true;
    _kuyruk = Future.value();
    _paket = null;
    _konusan = null;
    _kisma?.cancel();
    _muzikci = null;
    _calanParca = null;
    _muzikKuyrugu = Future.value();
    _yasam ??= AppLifecycleListener(onStateChange: (_) {
      if (!_onde) sus();
      _muzikEsitle();
    });
    konusuyor
      ..removeListener(_muzikAyarla)
      ..addListener(_muzikAyarla);
    try {
      // Efektler birbirini ve arka plandaki müziği susturmasın
      await AudioPlayer.global.setAudioContext(AudioContextConfig(focus: AudioContextConfigFocus.mixWithOthers).build());
      for (var i = 0; i < 4; i++) {
        final p = AudioPlayer()..positionUpdater = null;
        await p.setReleaseMode(ReleaseMode.stop);
        _havuz.add(p);
      }
      final m = AudioPlayer()..positionUpdater = null;
      await m.setReleaseMode(ReleaseMode.loop);
      _muzikci = m;
      _muzikEsitle();
    } catch (e) {
      debugPrint('Ses efektleri açılamadı: $e');
    }
    try {
      // Konum izlenmez; yoksa çalarken her karede sorulur
      final p = AudioPlayer()..positionUpdater = null;
      await p.setReleaseMode(ReleaseMode.stop);
      _konusan = p;
      _paket = await yukle();
    } catch (e) {
      debugPrint('Seslendirme açılamadı: $e');
    }
    _aciliyor = false;
    if (_bekleyeniAl() case final metin?) konus(metin);
  }

  static String? _bekleyeniAl() {
    final m = _bekleyen;
    _bayatla?.cancel();
    _bekleyen = null;
    return m;
  }

  static void cal(Efekt e, {double ses = .8}) {
    // Konuşma anlaşılsın: o sırada efektler kısılır
    if (konusuyor.value) ses *= .35;
    if (!acik || devreDisi || _havuz.isEmpty || !_onde) return;
    final p = _havuz[_sira++ % _havuz.length];
    unawaited(p.stop().then((_) => p.play(AssetSource('ses/${e.name}.wav'), volume: ses)).catchError((Object h) {
      debugPrint('Ses çalınamadı: $h');
    }));
  }

  /// Ekranın müziği; sürekli döner. Parça değişince eskisi yumuşakça söner, null susturur.
  static void muzik(Muzik? p) {
    if (p == _istenenParca) return;
    _istenenParca = p;
    _muzikGecir();
  }

  @visibleForTesting
  static Muzik? get istenenParca => _istenenParca;

  static bool get _muzikCaliyor => _muzikci?.state == PlayerState.playing;
  static bool get _muzikSurer => _muzikAcik && _istenenParca != null && _istenenParca == _calanParca;

  static void _muzikGecir() {
    if (devreDisi) return;
    if (_muzikCaliyor) {
      _muzikKis(_muzikSurer ? _muzikHedefi : 0, sonra: _muzikEsitle);
    } else {
      _muzikEsitle();
    }
  }

  static void _muzikAyarla() {
    if (!_muzikCaliyor || !_muzikSurer) return;
    if (_muzikSes == _muzikHedefi) {
      _kisma?.cancel();
    } else {
      _muzikKis(_muzikHedefi);
    }
  }

  static void _muzikKis(double hedef, {void Function()? sonra}) {
    _kisma?.cancel();
    _kisma = Timer.periodic(const Duration(milliseconds: 40), (z) {
      final fark = hedef - _muzikSes, bitti = fark.abs() <= .03;
      _muzikSes = bitti ? hedef : _muzikSes + .03 * fark.sign;
      if (bitti) z.cancel();
      unawaited(_muzikci?.setVolume(_muzikSes).catchError((Object h) => debugPrint('Müzik kısılamadı: $h')));
      if (bitti) sonra?.call();
    });
  }

  /// Oynatıcıyı istenen duruma getirir: çalar, duraklatır, durdurur ya da parçayı değiştirir
  static void _muzikEsitle() {
    final p = _muzikci;
    if (devreDisi || p == null) return;
    _muzikKuyrugu = _muzikKuyrugu.then((_) async {
      final parca = _istenenParca;
      if (parca != _calanParca && _calanParca != null) {
        await p.stop();
        _calanParca = null;
      }
      if (parca == null) return;
      if (!acik || !_muzikAcik || !_onde) {
        if (p.state == PlayerState.playing) await p.pause();
        return;
      }
      if (p.state == PlayerState.playing) return;
      _kisma?.cancel();
      final devam = _calanParca == parca && p.state == PlayerState.paused;
      _calanParca = parca;
      _muzikSes = _muzikHedefi;
      if (devam) {
        await p.setVolume(_muzikSes);
        await p.resume();
      } else {
        await p.play(AssetSource('ses/${parca.name}.mp3'), volume: _muzikSes);
      }
      // Yüklenirken söz başlamış ya da bitmiş olabilir
      _muzikAyarla();
    }).catchError((Object h) => debugPrint('Müzik çalınamadı: $h'));
  }

  static void konus(String metin) {
    if (!acik || devreDisi || !_onde) return;
    dinleyici?.call(metin);
    final paket = _paket, p = _konusan;
    if (paket == null || p == null) {
      _bekleyeniAl();
      if (!_aciliyor) return;
      _bekleyen = metin;
      _bayatla = Timer(const Duration(seconds: 4), _bekleyeniAl);
      return;
    }
    final ses = paket.birlestir(metin);
    if (ses == null) {
      debugPrint('Kaydı yok: $metin');
      return _kes();
    }
    final istek = ++_istek;
    _agiz(true);
    _agizSuresi(ses);
    _sirala(() async {
      await p.stop();
      if (istek != _istek) return;
      await p.setSource(await sesKaynagi(ses));
      if (istek != _istek) return;
      await p.resume();
      if (istek == _istek) _agizSuresi(ses);
    }, hata: () {
      if (istek == _istek) _agizKapat();
    });
  }

  static void _sirala(Future<void> Function() is_, {void Function()? hata}) {
    _kuyruk = _kuyruk.then((_) => is_().timeout(const Duration(seconds: 3))).catchError((Object h) {
      debugPrint('Seslendirilemedi: $h');
      hata?.call();
    });
  }

  static void sus() {
    dinleyici?.call(null);
    _kes();
  }

  static void _kes() {
    _bekleyeniAl();
    _istek++;
    _agizKapat();
    if (_konusan case final p?) _sirala(p.stop);
  }

  /// Kaydın süresi bellidir; ağız tam o kadar oynar
  static void _agizSuresi(Uint8List ses) {
    _sustur?.cancel();
    _sustur = Timer(KonusmaPaketi.sure(ses.length) + const Duration(milliseconds: 60), _agizKapat);
  }

  /// Ekranlar kurulurken ya da kapanırken de konuşulur ve susulur; o sırada başka bir ekran yeniden çizilemez
  static void _agiz(bool acik) {
    _agizAcik = acik;
    if (SchedulerBinding.instance.schedulerPhase == SchedulerPhase.persistentCallbacks) {
      SchedulerBinding.instance.addPostFrameCallback((_) => konusuyor.value = _agizAcik);
    } else {
      konusuyor.value = acik;
    }
  }

  static bool _agizAcik = false;

  static void _agizKapat() {
    _sustur?.cancel();
    _agiz(false);
  }
}
