// Ses efektleri ve Türkçe seslendirme. Ses açılamazsa oyun sessizce sürer.

import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

import 'konusma_paketi.dart';
import 'ses_kaynagi_web.dart' if (dart.library.io) 'ses_kaynagi_dosya.dart';

/// Dosyalar: assets/ses/ altında, efektin adıyla .wav
enum Efekt { dokun, dogru, yanlis, pat, hop, dus, yildiz, tren, roket, para, miyav, hav, cikcik, yut, kutlama }

abstract final class Ses {
  static bool acik = true;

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

  static AppLifecycleListener? _yasam;

  /// Uygulama önde değilken hiçbir ses çıkmaz
  static bool get _onde => switch (WidgetsBinding.instance.lifecycleState) { null || AppLifecycleState.resumed => true, _ => false };

  static Future<void> hazirla({Future<KonusmaPaketi> Function() yukle = KonusmaPaketi.yukle}) async {
    if (devreDisi) return;
    _aciliyor = true;
    _kuyruk = Future.value();
    _paket = null;
    _konusan = null;
    _yasam ??= AppLifecycleListener(onStateChange: (_) {
      if (!_onde) sus();
    });
    try {
      // Efektler birbirini ve arka plandaki müziği susturmasın
      await AudioPlayer.global.setAudioContext(AudioContextConfig(focus: AudioContextConfigFocus.mixWithOthers).build());
      for (var i = 0; i < 4; i++) {
        final p = AudioPlayer()..positionUpdater = null;
        await p.setReleaseMode(ReleaseMode.stop);
        _havuz.add(p);
      }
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
