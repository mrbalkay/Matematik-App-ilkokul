// Ekranları gerçek yazı tipiyle çizip build/goruntu/ altına PNG olarak yazar: gözle denetim içindir.

import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:matematik/cekirdek/durum.dart';
import 'package:matematik/cekirdek/ses.dart';
import 'package:matematik/cekirdek/yasam.dart';
import 'package:matematik/uygulama.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

const iphoneSe = Size(375, 667);
const telefon = Size(390, 844);
const tablet = Size(820, 1180);

final _kok = GlobalKey();
bool _yaziHazir = false;

Future<void> yaziYukle() async {
  Ses.devreDisi = true;
  if (_yaziHazir) return;
  _yaziHazir = true;
  final y = FontLoader('Baloo2');
  for (final k in [500, 600, 700, 800]) {
    y.addFont(rootBundle.load('assets/yazi/Baloo2-$k.ttf'));
  }
  await y.load();
  await (FontLoader('MaterialIcons')..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
}

Future<Durum> testDurumu({Map<String, Object> ilk = const {}}) async {
  SharedPreferences.setMockInitialValues(ilk);
  return Durum(await SharedPreferences.getInstance(), saat: () => DateTime(2027, 1, 5, 10));
}

/// [ekran] uygulama içinde kurulur; [yasam] verilirse hesap, hatırlatma ve kullanım hizmetleri de sağlanır. Sürekli hareket olduğundan pumpAndSettle KULLANILMAZ; pump(süre) kullanın.
Future<void> kur(WidgetTester t, Widget ekran, {required Durum durum, Size boyut = telefon, bool hareketAz = false, Yasam? yasam}) async {
  await t.runAsync(yaziYukle);
  t.view
    ..physicalSize = boyut * 2
    ..devicePixelRatio = 2;
  addTearDown(t.view.reset);
  if (hareketAz) {
    t.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(t.platformDispatcher.clearAccessibilityFeaturesTestValue);
  }
  await t.pumpWidget(RepaintBoundary(key: _kok, child: MultiProvider(providers: yasam?.saglayicilar ?? [ChangeNotifierProvider.value(value: durum)], child: Uygulama(ilkEkran: ekran))));
  await t.pump(const Duration(milliseconds: 600));
}

Future<void> goruntuAl(WidgetTester t, String ad) => t.runAsync(() async {
      final r = _kok.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final g = await r.toImage(pixelRatio: 1.5);
      final b = await g.toByteData(format: ui.ImageByteFormat.png);
      final f = File('build/goruntu/$ad.png')..createSync(recursive: true);
      f.writeAsBytesSync(b!.buffer.asUint8List());
      g.dispose();
    });

/// Test sonunda zamanlayıcıları ve sürekli hareketleri kapatır
Future<void> kapat(WidgetTester t) async {
  await t.pumpWidget(const SizedBox());
  await t.pump(const Duration(seconds: 1));
}
