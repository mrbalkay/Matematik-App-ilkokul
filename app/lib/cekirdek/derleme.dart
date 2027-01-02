// Derleme seçenekleri. App Store ve Google Play için: --dart-define=MAGAZA=true

import 'package:flutter/foundation.dart';

abstract final class Derleme {
  /// Mağazaya gönderilen sürüm: demo anahtarı ve "yakında" yazıları yoktur. Yalnızca testler değiştirir.
  static bool magaza = const bool.fromEnvironment('MAGAZA');

  /// App Store Kural 3.1.1: iOS'ta içerik kodla açılamaz. App Store sürümünde kod girişi ve ondan söz eden yazılar
  /// gösterilmez; TestFlight'taki deneme sürümünde vardır. Hesaba işlenmiş Pro iOS'ta da açılır.
  static bool get kodGirisi => !magaza || kIsWeb || defaultTargetPlatform != TargetPlatform.iOS;
}
