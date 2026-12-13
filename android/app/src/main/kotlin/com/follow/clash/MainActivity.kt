package com.follow.clash

import com.follow.clash.common.ServiceRuntimeHooks
import com.follow.clash.plugins.AppPackageInstaller
import com.follow.clash.plugins.AppPlugin
import com.follow.clash.plugins.BatteryPlugin
import com.follow.clash.plugins.LinkPlugin
import com.follow.clash.plugins.ServicePlugin
import com.follow.clash.plugins.TilePlugin
import com.follow.clash.plugins.WifiSsidPlugin
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        flutterEngine.plugins.add(AppPlugin())
        flutterEngine.plugins.add(BatteryPlugin())
        flutterEngine.plugins.add(LinkPlugin())
        flutterEngine.plugins.add(ServicePlugin())
        flutterEngine.plugins.add(TilePlugin())
        flutterEngine.plugins.add(WifiSsidPlugin())
        ServiceState.attachFlutterEngine(flutterEngine)
    }

    override fun onStart() {
        super.onStart()
        ServiceRuntimeHooks.setFlutterUiVisible(true)
        BankGuardService.sync(applicationContext)
    }

    override fun onResume() {
        super.onResume()
        AppPackageInstaller.notifyActivityResumed()
        BankGuardService.sync(applicationContext)
    }

    override fun onStop() {
        ServiceRuntimeHooks.setFlutterUiVisible(false)
        super.onStop()
    }

    override fun onDestroy() {
        ServiceRuntimeHooks.setFlutterUiVisible(false)
        flutterEngine?.let(ServiceState::detachFlutterEngine)
        super.onDestroy()
    }
}
