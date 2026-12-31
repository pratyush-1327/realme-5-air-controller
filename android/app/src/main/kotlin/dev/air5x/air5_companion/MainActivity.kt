package dev.air5x.air5_companion

import android.Manifest
import android.content.pm.PackageManager
import android.os.Build
import android.os.Bundle
import androidx.core.app.ActivityCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel

/** Singleton snapshot shared across Activity, 2x2 Widget, QS Tile, and Foreground Service. */
object Air5SharedState {
    @Volatile var connected: Boolean = false
    @Volatile var left: Int? = null
    @Volatile var right: Int? = null
    @Volatile var caseLevel: Int? = null
    @Volatile var chargingLeft: Boolean = false
    @Volatile var chargingRight: Boolean = false
    @Volatile var chargingCase: Boolean = false
    @Volatile var mode: String = "off"
    @Volatile var modeLabel: String = "Off"
    @Volatile var deviceName: String = "realme Buds Air 5"

    private val listeners = mutableSetOf<() -> Unit>()
    var onCommand: ((Map<String, Any?>) -> Unit)? = null

    fun addListener(l: () -> Unit) { listeners += l }
    fun removeListener(l: () -> Unit) { listeners -= l }
    fun notifyAllListeners() {
        listeners.toList().forEach { it() }
    }
}

class MainActivity : FlutterActivity() {
    private var btBridge: BtBridge? = null
    private var proEqBridge: ProEqBridge? = null
    private var finderBridge: FinderBridge? = null
    private var eventSink: EventChannel.EventSink? = null
    private var pendingPermResult: MethodChannel.Result? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        SystemHelper.ensureChannels(this)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val messenger = flutterEngine.dartExecutor.binaryMessenger

        EventChannel(messenger, "air5/bt_events").setStreamHandler(object : EventChannel.StreamHandler {
            override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                eventSink = events
            }
            override fun onCancel(arguments: Any?) {
                eventSink = null
            }
        })

        val emit: (Map<String, Any?>) -> Unit = { payload ->
            runOnUiThread { eventSink?.success(payload) }
        }
        Air5SharedState.onCommand = emit

        btBridge?.release()
        btBridge = BtBridge(this, emit)
        proEqBridge = ProEqBridge(this)
        finderBridge = FinderBridge(this) {
            emit(mapOf("type" to "finder_stopped"))
        }

        MethodChannel(messenger, "air5/bt").setMethodCallHandler { call, result ->
            when (call.method) {
                "hasPermissions" -> result.success(SystemHelper.hasBtPermissions(this))
                "requestPermissions" -> requestBtPermissions(result)
                "isBluetoothEnabled" -> result.success(btBridge?.isBluetoothEnabled() == true)
                "openBluetoothSettings" -> {
                    SystemHelper.openBluetoothSettings(this)
                    result.success(null)
                }
                "getPairedDevices" -> result.success(btBridge?.getPairedDevices() ?: emptyList<Map<String, String>>())
                "connect" -> {
                    btBridge?.connect(call.argument("address"))
                    result.success(null)
                }
                "disconnect" -> {
                    btBridge?.disconnect()
                    result.success(null)
                }
                "sendBytes" -> {
                    val bytes = call.arguments as? ByteArray
                    result.success(bytes != null && btBridge?.sendBytes(bytes) == true)
                }
                "updateSnapshot" -> {
                    val map = call.arguments as? Map<*, *>
                    if (map != null) {
                        Air5SharedState.connected = map["connected"] as? Boolean ?: false
                        Air5SharedState.left = (map["left"] as? Number)?.toInt()
                        Air5SharedState.right = (map["right"] as? Number)?.toInt()
                        Air5SharedState.caseLevel = (map["case"] as? Number)?.toInt()
                        Air5SharedState.chargingLeft = map["chargingLeft"] as? Boolean ?: false
                        Air5SharedState.chargingRight = map["chargingRight"] as? Boolean ?: false
                        Air5SharedState.chargingCase = map["chargingCase"] as? Boolean ?: false
                        Air5SharedState.mode = map["mode"] as? String ?: "off"
                        Air5SharedState.modeLabel = map["modeLabel"] as? String ?: "Off"
                        Air5SharedState.deviceName = map["name"] as? String ?: "realme Buds Air 5"
                        Air5SharedState.notifyAllListeners()
                        BudsWidgetSmall.draw(this)
                    }
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }

        MethodChannel(messenger, "air5/pro_eq").setMethodCallHandler { call, result ->
            val eq = proEqBridge ?: return@setMethodCallHandler result.success(emptyMap<String, Any>())
            when (call.method) {
                "getState" -> result.success(eq.stateMap())
                "setEnabled" -> result.success(eq.setEnabled(call.argument("enabled") ?: false))
                "setBand" -> {
                    val idx = call.argument<Int>("index") ?: 0
                    val db = (call.argument<Double>("db") ?: 0.0).toFloat()
                    result.success(eq.setBand(idx, db))
                }
                "setPreamp" -> {
                    val db = (call.argument<Double>("db") ?: 0.0).toFloat()
                    result.success(eq.setPreamp(db))
                }
                "applyPreset" -> result.success(eq.applyPreset(call.argument("id") ?: "air5_fix"))
                "autoPreamp" -> result.success(eq.autoPreamp())
                "setOption" -> result.success(
                    eq.setOption(call.argument("key") ?: "", call.argument("value") ?: false)
                )
                "setBudsConnected" -> {
                    eq.setBudsConnected(call.argument("connected") ?: false)
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }

        MethodChannel(messenger, "air5/finder").setMethodCallHandler { call, result ->
            when (call.method) {
                "start" -> {
                    val side = call.argument<String>("side") ?: "both"
                    val mode = call.argument<String>("mode") ?: "chime"
                    result.success(finderBridge?.start(side, mode))
                }
                "stop" -> {
                    finderBridge?.stop()
                    result.success(null)
                }
                "isPlaying" -> result.success(finderBridge?.isPlaying() == true)
                else -> result.notImplemented()
            }
        }

        MethodChannel(messenger, "air5/system").setMethodCallHandler { call, result ->
            when (call.method) {
                "loadPrefs" -> result.success(SystemHelper.loadPrefs(this))
                "savePref" -> {
                    SystemHelper.savePref(this, call.argument("key") ?: "", call.argument("value"))
                    result.success(null)
                }
                "setBackgroundService" -> {
                    val on = call.argument<Boolean>("enabled") ?: false
                    if (on) StatusService.start(this) else StatusService.stop(this)
                    result.success(null)
                }
                "pinWidget" -> result.success(SystemHelper.pinWidget(this))
                "requestTile" -> result.success(SystemHelper.requestTile(this))
                "notifyLowBattery" -> {
                    SystemHelper.notifyLowBattery(this, call.argument("message") ?: "Low battery")
                    result.success(null)
                }
                "ringPhone" -> {
                    SystemHelper.ringPhone(this)
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun requestBtPermissions(result: MethodChannel.Result) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.S) {
            result.success(true)
            return
        }
        val needed = mutableListOf(Manifest.permission.BLUETOOTH_CONNECT)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            needed += Manifest.permission.POST_NOTIFICATIONS
        }
        val missing = needed.filter {
            checkSelfPermission(it) != PackageManager.PERMISSION_GRANTED
        }
        if (missing.isEmpty()) {
            result.success(true)
            return
        }
        pendingPermResult = result
        ActivityCompat.requestPermissions(this, missing.toTypedArray(), 101)
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == 101) {
            pendingPermResult?.success(SystemHelper.hasBtPermissions(this))
            pendingPermResult = null
        }
    }

    override fun onDestroy() {
        Air5SharedState.onCommand = null
        finderBridge?.stop()
        proEqBridge?.release()
        btBridge?.release()
        super.onDestroy()
    }
}
