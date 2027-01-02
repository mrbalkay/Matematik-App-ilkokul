import 'dart:io';
import 'dart:typed_data';

import 'package:audioplayers/audioplayers.dart';

var _no = 0;

/// iOS uzantısız dosyayı çalmadığından .mp3 yazılır. Çalan dosyanın üstüne yazılmasın diye sırayla dört ad kullanılır.
Future<Source> sesKaynagi(Uint8List ses) async {
  final d = File('${Directory.systemTemp.path}/konusma_${_no++ % 4}.mp3');
  await d.writeAsBytes(ses, flush: true);
  return DeviceFileSource(d.path, mimeType: 'audio/mpeg');
}
