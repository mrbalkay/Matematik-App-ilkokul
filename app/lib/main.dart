import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'cekirdek/durum.dart';
import 'cekirdek/ses.dart';
import 'uygulama.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  final durum = Durum(await SharedPreferences.getInstance());
  Ses.acik = durum.sesAcik;
  durum.addListener(() => Ses.acik = durum.sesAcik);
  unawaited(Ses.hazirla());
  runApp(ChangeNotifierProvider.value(value: durum, child: const Uygulama()));
}
