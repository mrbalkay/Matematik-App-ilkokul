import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:matematik/cekirdek/ses.dart';
import 'package:matematik/cekirdek/tema.dart';
import 'package:material_ui/material_ui.dart';

const _tts = MethodChannel('flutter_tts'), _genelSes = MethodChannel('xyz.luan/audioplayers.global'), _genelOlay = MethodChannel('xyz.luan/audioplayers.global/events'), _oynatici = MethodChannel('xyz.luan/audioplayers');

/// Taklit metin okuma motoru
class _Motor {
  _Motor(this.t, {this.sesler, this.dil = 1}) {
    final m = t.binding.defaultBinaryMessenger;
    m.setMockMethodCallHandler(_genelSes, (c) async {
      genel.add(c);
      return null;
    });
    m.setMockMethodCallHandler(_genelOlay, (c) async => null);
    // Testte oynatıcı açılmaz; seslendirme bundan etkilenmez
    m.setMockMethodCallHandler(_oynatici, (c) async => throw PlatformException(code: 'yok'));
    m.setMockMethodCallHandler(_tts, (c) async {
      cagri.add(c);
      return switch (c.method) { 'getVoices' => sesler, 'setLanguage' => dil, _ => 1 };
    });
    addTearDown(() {
      for (final k in const [_tts, _genelSes, _genelOlay, _oynatici]) {
        m.setMockMethodCallHandler(k, null);
      }
    });
  }
  final WidgetTester t;
  final List<Map<String, String>>? sesler;
  final int dil;
  final genel = <MethodCall>[], cagri = <MethodCall>[];

  List<Object?> get soylenen => [for (final c in cagri) if (c.method == 'speak') c.arguments is Map ? (c.arguments as Map)['text'] : c.arguments];

  Future<void> bildir(String olay) => t.binding.defaultBinaryMessenger.handlePlatformMessage('flutter_tts', const StandardMethodCodec().encodeMethodCall(MethodCall(olay, true)), (_) {});
}

Map<String, String> _ses(String ad, String dil, {String ag = '0', String ozellik = ''}) => {'name': ad, 'locale': dil, 'network_required': ag, 'features': ozellik};

void main() {
  setUp(() {
    Ses.devreDisi = false;
    Ses.turkceSesYok.value = false;
  });
  tearDown(() => Ses.devreDisi = true);

  testWidgets('kesilen konuşmanın bildirimi yeni konuşmayı bitmiş göstermez', (t) async {
    final m = _Motor(t, sesler: [_ses('tr-yerel', 'tr-TR')]);
    await t.runAsync(Ses.hazirla);
    Ses.konus('soru');
    await t.pump();
    await m.bildir('speak.onStart');
    expect(Ses.konusuyor.value, isTrue);

    Ses.konus('ipucu');
    await t.pump();
    // Motor susana kadar yenisi verilmez (web verilirse hiç söylemez)
    expect(m.soylenen, ['soru']);
    await m.bildir('speak.onCancel');
    await t.pump();
    expect(m.soylenen, ['soru', 'ipucu']);
    expect(Ses.konusuyor.value, isTrue);
    await m.bildir('speak.onStart');
    await t.pump(const Duration(milliseconds: 300));
    expect(Ses.konusuyor.value, isTrue);
    await m.bildir('speak.onComplete');
    expect(Ses.konusuyor.value, isFalse);
  });

  testWidgets('bildirim hiç gelmezse de yeni konuşma söylenir, ağız açık kalmaz', (t) async {
    final m = _Motor(t, sesler: null);
    await t.runAsync(Ses.hazirla);
    Ses.konus('bir');
    await t.pump();
    await m.bildir('speak.onStart');
    Ses.konus('iki');
    Ses.konus('üç');
    await t.pump(const Duration(milliseconds: 450));
    expect(m.soylenen, ['bir', 'üç']);
    await t.pump(const Duration(seconds: 3));
    expect(Ses.konusuyor.value, isFalse);
    Ses.sus();
    await m.bildir('speak.onStart');
    expect(Ses.konusuyor.value, isFalse, reason: 'susturulduktan sonra gelen başlangıç');
    await m.bildir('speak.onComplete');
  });

  testWidgets('efektler ses odağı istemez: birbirini ve müziği susturmaz', (t) async {
    final m = _Motor(t);
    await t.runAsync(Ses.hazirla);
    final c = m.genel.firstWhere((c) => c.method == 'setAudioContext');
    expect((c.arguments as Map)['audioFocus'], 0);
  });

  testWidgets('yalnızca cihazdaki Türkçe ses kullanılır', (t) async {
    final m = _Motor(t, sesler: [_ses('en', 'en-US'), _ses('tr-ag', 'tr-TR', ag: '1'), _ses('tr-inmemis', 'tr-TR', ozellik: 'notInstalled'), _ses('tr-yerel', 'tr-TR')]);
    await t.runAsync(Ses.hazirla);
    expect((m.cagri.firstWhere((c) => c.method == 'setVoice').arguments as Map)['name'], 'tr-yerel');
    expect(Ses.turkceSesYok.value, isFalse);
  });

  for (final (ad, sesler, dil) in [
    ('dil desteklenmiyor', null, 0),
    ('yalnızca İngilizce', [_ses('en', 'en-US')], 1),
    ('yalnızca ağ sesi', [_ses('tr-ag', 'tr-TR', ag: '1')], 1),
  ]) {
    testWidgets('Türkçe ses yoksa bildirilir: $ad', (t) async {
      _Motor(t, sesler: sesler, dil: dil);
      await t.runAsync(Ses.hazirla);
      expect(Ses.turkceSesYok.value, isTrue);
    });
  }

  for (final (ad, veri, beklenen) in [
    ('Android', const MediaQueryData(disableAnimations: true), true),
    ('iOS', const MediaQueryData(reduceMotion: true), true),
    ('kapalı', const MediaQueryData(), false),
  ]) {
    testWidgets('hareketi azalt: $ad', (t) async {
      late bool az;
      await t.pumpWidget(MediaQuery(
        data: veri,
        child: Builder(builder: (c) {
          az = hareketAz(c);
          return const SizedBox();
        }),
      ));
      expect(az, beklenen);
    });
  }
}
