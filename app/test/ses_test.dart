import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:matematik/cekirdek/konusma_paketi.dart';
import 'package:matematik/cekirdek/ses.dart';
import 'package:matematik/cekirdek/tema.dart';
import 'package:material_ui/material_ui.dart';

const _genelSes = MethodChannel('xyz.luan/audioplayers.global'), _genelOlay = MethodChannel('xyz.luan/audioplayers.global/events'), _oynatici = MethodChannel('xyz.luan/audioplayers');

/// Taklit oynatıcı. Efektler ilk dört oynatıcıdan, müzik beşinciden, konuşma altıncıdan çıkar.
class _Calar {
  _Calar(this.t) {
    final m = t.binding.defaultBinaryMessenger;
    m.setMockMethodCallHandler(_genelSes, (c) async {
      genel.add(c);
      return null;
    });
    m.setMockMethodCallHandler(_genelOlay, (_) async => null);
    // Paketteki ses dosyaları çalınmadan önce geçici klasöre yazılır
    m.setMockMethodCallHandler(const MethodChannel('plugins.flutter.io/path_provider'), (_) async => Directory.systemTemp.path);
    m.setMockMethodCallHandler(_oynatici, (c) async {
      final id = (c.arguments as Map)['playerId'] as String, olay = 'xyz.luan/audioplayers/events/$id';
      if (c.method == 'create') {
        idler.add(id);
        m.setMockMethodCallHandler(MethodChannel(olay), (_) async => null);
      }
      if (c.method == 'setSourceUrl') {
        await bekle;
        unawaited(m.handlePlatformMessage(olay, const StandardMethodCodec().encodeSuccessEnvelope({'event': 'audio.onPrepared', 'value': true}), (_) {}));
      }
      (idler.length < 6 || id == idler[5] ? konusma : id == idler[4] ? muzik : efekt).add(c.method);
      return null;
    });
    Ses.dinleyici = (m) => m == null ? null : istenen.add(m);
  }
  final WidgetTester t;
  final genel = <MethodCall>[], konusma = <String>[], muzik = <String>[], efekt = <String>[], istenen = <String>[], idler = <String>[];

  /// Kaynak bu bitince hazır olur
  Future<void>? bekle;

  int get calinan => konusma.where((m) => m == 'resume').length;

  /// Dosya ve eklenti işleri gerçek zamanda yürür
  Future<void> gercekte([void Function()? f, int ms = 120]) => t.runAsync(() async {
        f?.call();
        await Future<void>.delayed(Duration(milliseconds: ms));
      });
}

/// Parçaları 50 kare (1,2 sn) süren paket
KonusmaPaketi _paket() {
  const parca = ['Merhaba!', 'Bravo!', 'Kim oynuyor?', '_'], boy = 50 * KonusmaPaketi.kareBayt;
  return KonusmaPaketi(ByteData(boy * parca.length), {for (final (i, p) in parca.indexed) p: (i * boy, boy)});
}

void main() {
  setUp(() => Ses.devreDisi = false);
  tearDown(() {
    Ses.muzik(null);
    Ses.devreDisi = true;
    Ses.dinleyici = null;
  });

  Future<_Calar> ac(WidgetTester t) async {
    final c = _Calar(t);
    await t.runAsync(() => Ses.hazirla(yukle: () async => _paket()));
    c.konusma.clear();
    c.efekt.clear();
    c.muzik.clear();
    return c;
  }

  testWidgets('kayıt çalınır; ağız tam kayıt süresince oynar', (t) async {
    final c = await ac(t);
    await c.gercekte(() => Ses.konus('Merhaba!'), 700);
    expect(c.konusma, ['stop', 'setSourceUrl', 'resume']);
    expect(Ses.konusuyor.value, isTrue);
    await c.gercekte(null, 900);
    expect(Ses.konusuyor.value, isFalse);
    // İki cümle: arasında kısa sessizlik
    await c.gercekte(() => Ses.konus('Merhaba! Kim oynuyor?'), 2100);
    expect(Ses.konusuyor.value, isTrue);
    await c.gercekte(null, 1000);
    expect(Ses.konusuyor.value, isFalse);
  });

  testWidgets('sözler üst üste binmez: yenisi eskisini keser, yalnızca sonuncusu çalar', (t) async {
    final c = await ac(t), tut = Completer<void>();
    c.bekle = tut.future;
    await c.gercekte(() => Ses.konus('Merhaba!'));
    await c.gercekte(() {
      Ses.konus('Bravo!');
      Ses.konus('Kim oynuyor?');
      tut.complete();
    });
    await c.gercekte();
    expect(c.calinan, 1);
    expect(c.konusma.last, 'resume');
    await c.gercekte(Ses.sus);
    expect(c.konusma.last, 'stop');
    expect(Ses.konusuyor.value, isFalse);
  });

  testWidgets('yüklenirken susturulan söz sonradan duyulmaz', (t) async {
    final c = await ac(t), tut = Completer<void>();
    c.bekle = tut.future;
    await c.gercekte(() => Ses.konus('Merhaba!'));
    await c.gercekte(() {
      Ses.sus();
      tut.complete();
    });
    await c.gercekte();
    expect(c.calinan, 0);
    expect(c.konusma.last, 'stop');
  });

  testWidgets('kaydı olmayan söz söylenmez, önceki sözü keser', (t) async {
    final c = await ac(t);
    await c.gercekte(() => Ses.konus('Merhaba!'));
    await c.gercekte(() => Ses.konus('Kaydı olmayan söz.'));
    expect(c.calinan, 1);
    expect(c.konusma.last, 'stop');
    expect(Ses.konusuyor.value, isFalse);
  });

  testWidgets('efektler ses odağı istemez: birbirini ve müziği susturmaz', (t) async {
    final c = await ac(t);
    expect((c.genel.firstWhere((c) => c.method == 'setAudioContext').arguments as Map)['audioFocus'], 0);
  });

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

  testWidgets('ses hazır olmadan istenenlerden sonuncusu söylenir, bayatlayan söylenmez', (t) async {
    for (final son in ['söylenir', 'bayatlar', 'susturulur']) {
      final c = _Calar(t), tut = Completer<KonusmaPaketi>();
      await c.gercekte(() => unawaited(Ses.hazirla(yukle: () => tut.future)));
      c.konusma.clear();
      Ses.konus('Merhaba!');
      await t.pump(const Duration(seconds: 3));
      Ses.konus('Bravo!');
      await t.pump(const Duration(seconds: 3));
      if (son == 'bayatlar') await t.pump(const Duration(milliseconds: 1100));
      if (son == 'susturulur') Ses.sus();
      await c.gercekte(() => tut.complete(_paket()));
      await c.gercekte();
      expect(c.calinan, son == 'söylenir' ? 1 : 0, reason: son);
      await c.gercekte(Ses.sus);
    }
  });

  testWidgets('açılış müziği çalar, söz sırasında kısılır, ekrandan çıkınca söner', (t) async {
    final c = await ac(t);
    await c.gercekte(() => Ses.muzik(Parca.acilis), 300);
    expect(c.muzik, contains('resume'));
    c.muzik.clear();
    await c.gercekte(() => Ses.konus('Merhaba!'), 600);
    expect(c.muzik, isNotEmpty);
    expect(c.muzik.toSet(), {'setVolume'});
    await c.gercekte(Ses.sus, 600);
    await c.gercekte(() => Ses.muzik(null), 900);
    expect(c.muzik.last, 'stop');
  });

  testWidgets('müzik yüklenirken başlayan söz de müziği kısar', (t) async {
    final c = await ac(t), tut = Completer<void>();
    c.bekle = tut.future;
    await c.gercekte(() => Ses.muzik(Parca.acilis));
    await c.gercekte(() => Ses.konus('Merhaba!'));
    c.muzik.clear();
    await c.gercekte(tut.complete, 600);
    expect(c.muzik, contains('resume'));
    expect(c.muzik.last, 'setVolume');
    await c.gercekte(Ses.sus, 600);
    await c.gercekte(() => Ses.muzik(null), 900);
    expect(c.muzik.last, 'stop');
  });

  testWidgets('açılış müziği: uygulama arkadayken duraklar, dönünce sürer', (t) async {
    final c = await ac(t);
    void asama(List<AppLifecycleState> l) => l.forEach(t.binding.handleAppLifecycleStateChanged);
    addTearDown(() => asama(const [AppLifecycleState.resumed]));
    await c.gercekte(() => Ses.muzik(Parca.acilis), 300);
    await c.gercekte(() => asama(const [AppLifecycleState.inactive]));
    expect(c.muzik.last, 'pause');
    await c.gercekte(() => asama(const [AppLifecycleState.resumed]));
    expect(c.muzik.last, 'resume');
    await c.gercekte(() => Ses.muzik(null), 900);
    expect(c.muzik.last, 'stop');
  });

  testWidgets('müzik düğmesi müziği duraklatıp sürdürür, sözü susturmaz', (t) async {
    final c = await ac(t);
    addTearDown(() => Ses.muzikAcik = true);
    await c.gercekte(() => Ses.muzik(Parca.oyun), 300);
    await c.gercekte(() => Ses.muzikAcik = false, 700);
    expect(c.muzik.last, 'pause');
    c.muzik.clear();
    await c.gercekte(() => Ses.konus('Merhaba!'));
    expect(c.calinan, 1);
    expect(c.muzik, isEmpty);
    await c.gercekte(Ses.sus);
    await c.gercekte(() => Ses.muzikAcik = true, 300);
    expect(c.muzik, contains('resume'));
    expect(c.muzik, isNot(contains('setSourceUrl')));
  });

  testWidgets('parça değişince eskisi söner, yenisi yüklenip çalar', (t) async {
    final c = await ac(t);
    await c.gercekte(() => Ses.muzik(Parca.acilis), 300);
    c.muzik.clear();
    await c.gercekte(() => Ses.muzik(Parca.oyun), 1000);
    expect(c.muzik.where((m) => m != 'setVolume'), ['stop', 'setSourceUrl', 'resume']);
  });

  testWidgets('ses kapalıyken açılış müziği çalmaz', (t) async {
    final c = await ac(t);
    Ses.acik = false;
    addTearDown(() => Ses.acik = true);
    await c.gercekte(() => Ses.muzik(Parca.acilis), 300);
    expect(c.muzik, isEmpty);
  });

  testWidgets('uygulama önde değilken konuşma da efekt de çıkmaz', (t) async {
    final c = await ac(t);
    void asama(List<AppLifecycleState> l) => l.forEach(t.binding.handleAppLifecycleStateChanged);
    addTearDown(() => asama(const [AppLifecycleState.resumed]));
    await c.gercekte(() => Ses.konus('Merhaba!'));
    await c.gercekte(() => asama(const [AppLifecycleState.inactive]));
    expect(Ses.konusuyor.value, isFalse);
    expect(c.konusma.last, 'stop');
    await c.gercekte(() => asama(const [AppLifecycleState.hidden, AppLifecycleState.paused]));
    await c.gercekte(() {
      Ses.konus('Bravo!');
      Ses.cal(Efekt.pat);
    });
    expect(c.calinan, 1);
    expect(c.efekt, isEmpty);
    await c.gercekte(() => asama(const [AppLifecycleState.hidden, AppLifecycleState.inactive, AppLifecycleState.resumed]));
    await c.gercekte(() {
      Ses.konus('Bravo!');
      Ses.cal(Efekt.pat);
    });
    expect(c.calinan, 2);
    expect(c.efekt, isNotEmpty);
    await c.gercekte(Ses.sus);
  });
}
