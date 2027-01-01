// Derleme seçenekleri. App Store ve Google Play için: --dart-define=MAGAZA=true

import 'package:flutter/foundation.dart';

abstract final class Derleme {
  /// Mağazaya gönderilen sürüm: demo anahtarı ve "yakında" yazıları yoktur. Yalnızca testler değiştirir.
  static bool magaza = const bool.fromEnvironment('MAGAZA');

  /// App Store Kural 3.1.1: iOS'ta içerik üyelik koduyla açılamaz. Kod girişi ve ondan söz eden yazılar gösterilmez.
  static bool get kodGirisi => kIsWeb || defaultTargetPlatform != TargetPlatform.iOS;
}
