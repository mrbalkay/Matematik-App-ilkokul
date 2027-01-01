package net.balkay.matematik

import android.os.Build
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // Kullanım bilgisi için yalnızca Android sürümü: model ve cihaz kimliği okunmaz
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "matematik/cihaz").setMethodCallHandler { c, r ->
            if (c.method == "surum") r.success(Build.VERSION.RELEASE) else r.notImplemented()
        }
    }
}
