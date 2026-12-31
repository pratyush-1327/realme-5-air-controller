package dev.air5x.air5_companion

import android.annotation.SuppressLint
import android.bluetooth.BluetoothAdapter
import android.bluetooth.BluetoothDevice
import android.bluetooth.BluetoothManager
import android.bluetooth.BluetoothSocket
import android.content.Context
import android.os.Handler
import android.os.Looper
import android.util.Log
import java.io.IOException
import java.io.InputStream
import java.util.UUID
import java.util.concurrent.Executors
import java.util.concurrent.TimeUnit

/**
 * Classic Bluetooth RFCOMM/SPP worker tailored for realme Buds Air 5.
 * UUID order matches QuickBuds OPPO-PROTOCOL §1:
 *   1. 079A (secure, then insecure)
 *   2. 1107 (secure, then insecure)
 *   3. 1101 plain SPP (when neither vendor UUID is listed in SDP, or fallback)
 *   4. Reflection RFCOMM channel 15
 */
@SuppressLint("MissingPermission")
class BtBridge(
    private val context: Context,
    private val onEvent: (Map<String, Any?>) -> Unit
) {
    companion object {
        private const val TAG = "Air5Bt"
        val UUID_VENDOR_1: UUID = UUID.fromString("0000079A-D102-11E1-9B23-00025B00A5A5")
        val UUID_VENDOR_2: UUID = UUID.fromString("00001107-D102-11E1-9B23-00025B00A5A5")
        val UUID_SPP: UUID = UUID.fromString("00001101-0000-1000-8000-00805F9B34FB")
    }

    private val main = Handler(Looper.getMainLooper())
    private val worker = Executors.newSingleThreadExecutor()
    private val txWorker = Executors.newSingleThreadExecutor()
    private val watchdog = Executors.newSingleThreadScheduledExecutor()

    private val adapter: BluetoothAdapter?
        get() = context.getSystemService(BluetoothManager::class.java)?.adapter

    @Volatile private var socket: BluetoothSocket? = null
    @Volatile private var connected = false
    @Volatile private var connecting = false
    @Volatile private var manualDisconnect = false
    @Volatile private var activeUuid: String? = null
    @Volatile private var deviceName: String? = null
    @Volatile private var deviceAddress: String? = null
    @Volatile private var preferSpp: Boolean = true

    fun setPreferSpp(prefer: Boolean) {
        preferSpp = prefer
    }

    fun isBluetoothEnabled(): Boolean = adapter?.isEnabled == true

    fun getPairedDevices(): List<Map<String, String>> {
        val bt = adapter ?: return emptyList()
        return try {
            bt.bondedDevices
                .sortedByDescending { scoreDevice(it, null) }
                .map {
                    mapOf(
                        "name" to (it.name ?: "Unknown device"),
                        "address" to it.address
                    )
                }
        } catch (_: SecurityException) {
            emptyList()
        }
    }

    fun connect(preferredAddress: String?) {
        manualDisconnect = false
        if (connected || connecting) return
        worker.execute { connectInternal(preferredAddress) }
    }

    fun reconnectWithOppositeChannel(preferredAddress: String?) {
        preferSpp = !preferSpp
        Log.i(TAG, "Switching RFCOMM channel preference -> preferSpp=$preferSpp")
        closeSocket("Switching channel...", "connecting")
        manualDisconnect = false
        worker.execute {
            Thread.sleep(350)
            connectInternal(preferredAddress)
        }
    }

    fun disconnect() {
        manualDisconnect = true
        closeSocket("Disconnected", "disconnected")
    }

    private val debugPackets: Boolean
        get() = Log.isLoggable(TAG, Log.DEBUG)

    fun sendBytes(bytes: ByteArray): Boolean {
        val s = socket ?: return false
        if (!connected) return false
        txWorker.execute {
            if (socket !== s || !connected) return@execute
            if (debugPackets) {
                Log.d(TAG, "TX(${bytes.size}): ${bytes.joinToString(" ") { "%02X".format(it) }}")
            }
            try {
                synchronized(s) {
                    s.outputStream.write(bytes)
                    s.outputStream.flush()
                }
            } catch (e: IOException) {
                Log.w(TAG, "Write failed: ${e.message}")
                closeSocket("Connection lost", "error")
            }
        }
        return true
    }

    private fun scoreDevice(d: BluetoothDevice, preferred: String?): Int {
        if (preferred != null && preferred.equals(d.address, ignoreCase = true)) return 100
        val name = (d.name ?: "").lowercase()
        if (name.contains("buds air 5") && !name.contains("pro")) return 60
        if (name.contains("air 5") && !name.contains("pro")) return 45
        if (name.contains("realme") && name.contains("buds")) return 20
        return 0
    }

    private fun findTarget(preferred: String?): BluetoothDevice? {
        val bt = adapter ?: return null
        return try {
            bt.bondedDevices
                .map { it to scoreDevice(it, preferred) }
                .filter { it.second > 0 }
                .maxByOrNull { it.second }
                ?.first
        } catch (_: SecurityException) {
            null
        }
    }

    private fun connectInternal(preferred: String?) {
        val target = findTarget(preferred)
        if (target == null) {
            emitState("error", "Pair realme Buds Air 5 in Bluetooth settings.")
            return
        }
        connecting = true
        deviceName = target.name ?: "realme Buds Air 5"
        deviceAddress = target.address
        emitState("connecting", "Connecting to $deviceName...")

        val sdp = target.uuids?.map { it.uuid }?.toSet() ?: emptySet()
        Log.i(TAG, "Target ${target.name} (${target.address}) SDP=${sdp.joinToString()}")

        // QuickBuds OPPO-PROTOCOL §1: 079A vendor UUID first, then 1107, then plain SPP 1101.
        // We also expose channel-switching if the opened socket gets no 0x8100 reply.
        val tries = mutableListOf<Pair<String, () -> BluetoothSocket>>()
        val addVendor = {
            if (sdp.isEmpty() || sdp.contains(UUID_VENDOR_1)) {
                tries += "079A (secure)" to { target.createRfcommSocketToServiceRecord(UUID_VENDOR_1) }
                tries += "079A (insecure)" to { target.createInsecureRfcommSocketToServiceRecord(UUID_VENDOR_1) }
            }
            if (sdp.isEmpty() || sdp.contains(UUID_VENDOR_2)) {
                tries += "1107 (secure)" to { target.createRfcommSocketToServiceRecord(UUID_VENDOR_2) }
                tries += "1107 (insecure)" to { target.createInsecureRfcommSocketToServiceRecord(UUID_VENDOR_2) }
            }
        }
        val addSpp = {
            if (sdp.isEmpty() || sdp.contains(UUID_SPP)) {
                tries += "1101 SPP (secure)" to { target.createRfcommSocketToServiceRecord(UUID_SPP) }
                tries += "1101 SPP (insecure)" to { target.createInsecureRfcommSocketToServiceRecord(UUID_SPP) }
            }
        }
        if (preferSpp) {
            addSpp()
            addVendor()
        } else {
            addVendor()
            addSpp()
        }
        tries += "RFCOMM ch15" to {
            val m = target.javaClass.getMethod("createRfcommSocket", Int::class.javaPrimitiveType)
            m.invoke(target, 15) as BluetoothSocket
        }
        tries += "RFCOMM ch12" to {
            val m = target.javaClass.getMethod("createRfcommSocket", Int::class.javaPrimitiveType)
            m.invoke(target, 12) as BluetoothSocket
        }

        try { adapter?.cancelDiscovery() } catch (_: SecurityException) {}

        var opened: BluetoothSocket? = null
        var usedLabel: String? = null

        for ((label, factory) in tries) {
            if (manualDisconnect) break
            var candidate: BluetoothSocket? = null
            try {
                candidate = factory()
                val guard = watchdog.schedule({
                    try { candidate.close() } catch (_: Exception) {}
                }, 10, TimeUnit.SECONDS)
                try {
                    candidate.connect()
                } finally {
                    guard.cancel(false)
                }
                opened = candidate
                usedLabel = label
                break
            } catch (e: Exception) {
                Log.i(TAG, "Try $label failed: ${e.message}")
                try { candidate?.close() } catch (_: Exception) {}
            }
        }

        connecting = false
        if (opened == null) {
            emitState(
                "error",
                "Could not open control link. Close realme Link and make sure buds are out of the case."
            )
            return
        }

        socket = opened
        activeUuid = usedLabel
        connected = true
        Log.i(TAG, "CONNECTED via $usedLabel")
        emitState("connected", "Connected")
        startReadLoop(opened)
    }

    private fun startReadLoop(s: BluetoothSocket) {
        Thread({
            val input: InputStream = try {
                s.inputStream
            } catch (_: IOException) {
                closeSocket("Stream error", "error")
                return@Thread
            }
            val buf = ByteArray(2048)
            while (connected && socket === s) {
                try {
                    val n = input.read(buf)
                    if (n <= 0) {
                        closeSocket("Earbuds closed connection", "disconnected")
                        break
                    }
                    val copy = buf.copyOf(n)
                    if (debugPackets) {
                        Log.d(TAG, "RX($n): ${copy.joinToString(" ") { "%02X".format(it) }}")
                    }
                    main.post {
                        onEvent(mapOf("type" to "rx", "bytes" to copy))
                    }
                } catch (e: IOException) {
                    if (!manualDisconnect) {
                        closeSocket("Disconnected", "disconnected")
                    }
                    break
                }
            }
        }, "air5-bt-rx").start()
    }

    private fun closeSocket(detail: String, state: String) {
        val old = socket
        socket = null
        connected = false
        connecting = false
        if (old != null) {
            try { old.close() } catch (_: Exception) {}
        }
        emitState(state, detail)
    }

    private fun emitState(state: String, detail: String) {
        main.post {
            onEvent(
                mapOf(
                    "type" to "state",
                    "state" to state,
                    "detail" to detail,
                    "name" to deviceName,
                    "address" to deviceAddress,
                    "uuid" to activeUuid
                )
            )
        }
    }

    fun release() {
        manualDisconnect = true
        closeSocket("Closed", "disconnected")
        txWorker.shutdownNow()
        worker.shutdownNow()
        watchdog.shutdownNow()
    }
}
