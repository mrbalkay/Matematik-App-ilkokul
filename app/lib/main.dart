import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'cekirdek/durum.dart';
import 'cekirdek/ses.dart';
import 'cekirdek/yasam.dart';
import 'uygulama.dart';

/// Baloo 2 yazı tipinin lisansı (SIL OFL 1.1), lisans sayfasında görünür
Stream<LicenseEntry> yaziLisansi() async* {
  yield LicenseEntryWithLineBreaks(const ['Baloo 2'], await rootBundle.loadString('assets/yazi/OFL.txt'));
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  LicenseRegistry.addLicense(yaziLisansi);
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  final kayit = await SharedPreferences.getInstance();
  final durum = Durum(kayit);
  void sesler() {
    Ses.acik = durum.sesAcik;
    Ses.muzikAcik = durum.muzikAcik;
  }

  sesler();
  durum.addListener(sesler);
  unawaited(Ses.hazirla());
  final yasam = await Yasam.kur(kayit, durum);
  runApp(MultiProvider(providers: yasam.saglayicilar, child: const Uygulama()));
  unawaited(yasam.baslat());
}
