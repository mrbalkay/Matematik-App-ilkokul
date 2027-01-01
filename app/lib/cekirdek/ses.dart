// Ses efektleri ve Türkçe seslendirme. Ses açılamazsa oyun sessizce sürer.

import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_tts/flutter_tts.dart';

/// Dosyalar: assets/ses/ altında, efektin adıyla .wav
enum Efekt { dokun, dogru, yanlis, pat, hop, dus, yildiz, tren, roket, para, miyav, hav, cikcik, yut, kutlama }

abstract final class Ses {
  static bool acik = true;

  /// Testlerde ses eklentisi yoktur
  static bool devreDisi = false;

  static final List<AudioPlayer> _havuz = [];
  static int _sira = 0;
  static FlutterTts? _tts;

  /// Seslendirme sürerken true: karakterin ağzı oynar
  static final ValueNotifier<bool> konusuyor = ValueNotifier(false);
  static Timer? _sustur;

  /// Cihazda internetsiz çalışan Türkçe ses yoksa true: seslendirme kapalı kalır, ebeveyne söylenir.
  /// Ağ gerektiren ses kullanılmaz; okunan metin (takma ad da) cihazdan çıkmasın.
  static final ValueNotifier<bool> turkceSesYok = ValueNotifier(false);

  /// Son konuşma isteğinin numarası; susunca da artar
  static int _istek = 0;

  /// Motor şu an konuşuyorsa bitince tamamlanır
  static Completer<void>? _surenKonusma;

  /// Motor hazır olmadan istenen son konuşma. Dört saniyede bayatlar: eski bir söz sonradan duyulmasın.
  static String? _bekleyen;
  static Timer? _bayatla;

  static AppLifecycleListener? _yasam;

  /// Uygulama önde değilken hiçbir ses çıkmaz
  static bool get _onde => switch (WidgetsBinding.instance.lifecycleState) { null || AppLifecycleState.resumed => true, _ => false };

  static Future<void> hazirla() async {
    if (devreDisi) return;
    _tts = null;
    _yasam ??= AppLifecycleListener(onStateChange: (_) {
      if (!_onde) sus();
    });
    try {
      // Efektler birbirini ve arka plandaki müziği susturmasın
      await AudioPlayer.global.setAudioContext(AudioContextConfig(focus: AudioContextConfigFocus.mixWithOthers).build());
      for (var i = 0; i < 4; i++) {
        final p = AudioPlayer();
        await p.setReleaseMode(ReleaseMode.stop);
        _havuz.add(p);
      }
    } catch (e) {
      debugPrint('Ses efektleri açılamadı: $e');
    }
    try {
      final t = FlutterTts();
      if (!await _turkceSec(t)) {
        turkceSesYok.value = true;
        _bekleyeniAl();
        return;
      }
      await t.setSpeechRate(kIsWeb ? .95 : .46);
      await t.setPitch(1.18);
      t.setStartHandler(_basladi);
      t.setCompletionHandler(_motorSustu);
      t.setCancelHandler(_motorSustu);
      t.setErrorHandler((_) => _motorSustu());
      _tts = t;
      if (_bekleyeniAl() case final metin?) konus(metin);
    } catch (e) {
      debugPrint('Seslendirme açılamadı: $e');
    }
  }

  static String? _bekleyeniAl() {
    final m = _bekleyen;
    _bayatla?.cancel();
    _bekleyen = null;
    return m;
  }

  static Future<bool> _turkceSec(FlutterTts t) async {
    var sesler = await _sesler(t);
    // Tarayıcı ses listesini açılıştan biraz sonra doldurur
    for (var i = 0; kIsWeb && sesler.isEmpty && i < 15; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 200));
      sesler = await _sesler(t);
    }
    if (await t.setLanguage('tr-TR') != 1) return false;
    // Liste alınamıyorsa motorun kendi Türkçe sesi kalır
    if (sesler.isEmpty) return !kIsWeb;
    final turkce = sesler.where((s) => RegExp(r'^(tr|tur)([-_]|$)', caseSensitive: false).hasMatch(s['locale'] ?? ''));
    if (turkce.isEmpty) return false;
    // Yalnızca Android bildirir
    if (!turkce.any((s) => s.containsKey('network_required'))) return true;
    final yerel = turkce.where((s) => s['network_required'] == '0' && !(s['features'] ?? '').contains('notInstalled')).firstOrNull;
    return yerel != null && await t.setVoice({'name': yerel['name']!, 'locale': yerel['locale']!}) == 1;
  }

  static Future<List<Map<String, String>>> _sesler(FlutterTts t) async => [
        for (final s in (await t.getVoices as List?) ?? const []) {for (final e in (s as Map).entries) '${e.key}': '${e.value}'},
      ];

  static void cal(Efekt e, {double ses = .8}) {
    if (!acik || devreDisi || _havuz.isEmpty || !_onde) return;
    final p = _havuz[_sira++ % _havuz.length];
    unawaited(p.stop().then((_) => p.play(AssetSource('ses/${e.name}.wav'), volume: ses)).catchError((Object h) {
      debugPrint('Ses çalınamadı: $h');
    }));
  }

  static void konus(String metin) {
    if (!acik || devreDisi || turkceSesYok.value || !_onde) return;
    if (_tts == null) {
      _bekleyeniAl();
      _bekleyen = metin;
      _bayatla = Timer(const Duration(seconds: 4), _bekleyeniAl);
      return;
    }
    final istek = ++_istek;
    _agiz(true);
    _agizSuresi(metin);
    unawaited(_soyle(_tts!, metin, istek).catchError((Object h) {
      debugPrint('Seslendirilemedi: $h');
      if (istek == _istek) _agizKapat();
    }));
  }

  static Future<void> _soyle(FlutterTts t, String metin, int istek) async {
    await t.stop();
    final suren = _surenKonusma?.future;
    // Motor sustuğunu sonradan bildirir. Beklenmezse o bildirim yeni konuşmanın sanılır, web de yenisini hiç söylemez.
    if (suren != null) await suren.timeout(const Duration(milliseconds: 400), onTimeout: () {});
    if (istek != _istek) return;
    _surenKonusma = null;
    _metin = metin;
    _suren = istek;
    await t.speak(metin);
  }

  static void sus() {
    _bekleyeniAl();
    _istek++;
    _agizKapat();
    if (_tts != null) unawaited(_tts!.stop().catchError((Object _) => null));
  }

  /// Motora en son verilen metin ve isteği
  static String _metin = '';
  static int _suren = 0;

  static void _basladi() {
    _surenKonusma = Completer();
    if (_suren != _istek) return;
    _agiz(true);
    _agizSuresi(_metin);
  }

  /// Konuşma bitti, kesildi ya da hata verdi
  static void _motorSustu() {
    final k = _surenKonusma;
    // Başlamamış konuşmanın bildirimi: kesilen bir öncekinden kalmadır
    if (k == null) return;
    _surenKonusma = null;
    k.complete();
    if (_suren == _istek) _agizKapat();
  }

  /// Bitiş bildirimi gelmeyen cihazlarda ağız açık kalmasın
  static void _agizSuresi(String metin) {
    _sustur?.cancel();
    _sustur = Timer(Duration(milliseconds: 900 + metin.length * 90), _agizKapat);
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
