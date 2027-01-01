// Ses efektleri ve Türkçe seslendirme. Ses açılamazsa oyun sessizce sürer.

import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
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

  static Future<void> hazirla() async {
    if (devreDisi) return;
    try {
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
      await t.setLanguage('tr-TR');
      await t.setSpeechRate(kIsWeb ? .95 : .46);
      await t.setPitch(1.18);
      t.setCompletionHandler(_bitti);
      t.setCancelHandler(_bitti);
      t.setErrorHandler((_) => _bitti());
      _tts = t;
    } catch (e) {
      debugPrint('Seslendirme açılamadı: $e');
    }
  }

  static void cal(Efekt e, {double ses = .8}) {
    if (!acik || devreDisi || _havuz.isEmpty) return;
    final p = _havuz[_sira++ % _havuz.length];
    unawaited(p.stop().then((_) => p.play(AssetSource('ses/${e.name}.wav'), volume: ses)).catchError((Object h) {
      debugPrint('Ses çalınamadı: $h');
    }));
  }

  static void konus(String metin) {
    if (!acik || devreDisi || _tts == null) return;
    konusuyor.value = true;
    _sustur?.cancel();
    // Bitiş bildirimi gelmeyen cihazlarda ağız açık kalmasın
    _sustur = Timer(Duration(milliseconds: 900 + metin.length * 90), _bitti);
    unawaited(_tts!.stop().then((_) => _tts!.speak(metin)).catchError((Object h) {
      _bitti();
      return null;
    }));
  }

  static void sus() {
    _bitti();
    if (_tts != null) unawaited(_tts!.stop().catchError((Object _) => null));
  }

  static void _bitti() {
    _sustur?.cancel();
    konusuyor.value = false;
  }
}
