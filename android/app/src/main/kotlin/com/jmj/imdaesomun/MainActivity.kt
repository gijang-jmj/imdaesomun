package com.jmj.imdaesomun

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val CHANNEL = "com.jmj.imdaesomun/environment"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
            if (call.method == "getEnvironment") {
                result.success(getEnvironmentValue())
            } else {
                result.notImplemented()
            }
        }
    }

    private fun getEnvironmentValue(): String {
        val appInfo = applicationContext.packageManager.getApplicationInfo(packageName, android.content.pm.PackageManager.GET_META_DATA)
        val env = appInfo.metaData?.getString("BUNDLE_ENV")
        return env ?: "prod"
    }
}
