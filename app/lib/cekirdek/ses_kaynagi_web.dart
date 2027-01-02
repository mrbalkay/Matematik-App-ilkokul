import 'dart:typed_data';

import 'package:audioplayers/audioplayers.dart';

Future<Source> sesKaynagi(Uint8List ses) async => BytesSource(ses, mimeType: 'audio/mpeg');
