import 'dart:async';
import 'package:flutter/foundation.dart';
import '../protocol/air5_constants.dart';
import '../protocol/air5_models.dart';
import '../protocol/oppo_codec.dart';
import '../protocol/oppo_framer.dart';
import '../services/platform_bridges.dart';
import '../services/usage_logger.dart';

class Air5Controller extends ChangeNotifier {
  final OppoFramer _framer = OppoFramer();
  final OppoCodec _codec = OppoCodec();
  final UsageLogger usage = UsageLogger();

  StreamSubscription<Map<dynamic, dynamic>>? _btSub;
  Timer? _pollTimer;
  Timer? _fitTimer;

  // Connection state
  LinkStatus linkStatus = LinkStatus.disconnected;
  String linkDetail = 'Not connected';
  String? activeUuid;
  String? deviceName;
  String? deviceAddress;
  String? preferredAddress;
  List<PairedBtDevice> pairedDevices = [];
  bool hasPermissions = true;
  bool bluetoothEnabled = true;

  // Device info
  CapabilityBitmap? bitmap;
  String? productId;
  String? firmware;
  Map<String, String> firmwareParts = {};
  int? colorId;
  String? colorRaw;

  // Live state
  BatteryState battery = const BatteryState();
  WearStatus wearLeft = WearStatus.unknown;
  WearStatus wearRight = WearStatus.unknown;
  WearStatus wearCase = WearStatus.unknown;
  int? hwTotalLeftMinutes;
  int? hwTotalRightMinutes;
  AncMode ancMode = AncMode.off;
  AncMode lastAncLevel = AncMode.ancDeep;
  AncMode? smartLevel;
  int holdCycleMask = 0x0B; // ANC + Off + Transparency
  Map<int, bool> features = {};
  bool autoAnswerState = false; // write-only on realme Link
  int currentEqId = 0;
  List<CustomEqPreset> customEqs = [];
  int bassLevel = 0; // -5..+5
  bool volumeEnhancer = false;
  List<GestureBinding> gestures = [];

  // Fit test
  bool fitTesting = false;
  FitResult fitLeft = FitResult.none;
  FitResult fitRight = FitResult.none;

  // Find earbuds
  bool hwRinging = false;
  bool tonePlaying = false;
  String toneSide = 'none';
  String finderMode = 'chime'; // 'chime' | 'high_pitch'

  // Phone-side Pro EQ (DynamicsProcessing)
  Map<String, dynamic> proEqState = {};

  // Preferences
  bool autoConnect = true;
  bool backgroundService = false;
  bool lowBatteryAlert = true;
  bool showDiagnostics = false;

  // Low battery alert deduplication
  bool _alertedL20 = false;
  bool _alertedL10 = false;
  bool _alertedR20 = false;
  bool _alertedR10 = false;

  // Lifecycle & snapshot deduplication (battery optimization)
  bool _inForeground = true;
  String _lastSnapshotSig = '';

  // Toast callback
  void Function(String message)? onToast;

  // Diagnostic TX/RX trace (capped at 300 entries)
  static const int _maxTrace = 300;
  final List<TraceEntry> trace = [];

  bool get isConnected => linkStatus == LinkStatus.connected;

  bool get canFitTest =>
      bitmap == null || bitmap!.supports(Air5Constants.cmdFitTest);

  bool get canFindHardware =>
      bitmap == null || bitmap!.supports(Air5Constants.cmdFindBuds);

  bool get canCustomEq =>
      bitmap == null || bitmap!.supports(Air5Constants.cmdSaveCustomEq);

  Future<void> init() async {
    final prefs = await SystemBridge.loadPrefs();
    preferredAddress = prefs['preferred_address'] as String?;
    autoConnect = (prefs['auto_connect'] as bool?) ?? true;
    backgroundService = (prefs['background_service'] as bool?) ?? false;
    lowBatteryAlert = (prefs['low_battery_alert'] as bool?) ?? true;
    autoAnswerState = (prefs['auto_answer'] as bool?) ?? false;
    finderMode = (prefs['finder_mode'] as String?) ?? 'chime';
    colorId = (prefs['color_id'] as num?)?.toInt();
    colorRaw = prefs['color_raw'] as String?;
    usage.loadFromJson(prefs['usage_log'] as String?);

    features[Air5Constants.featAutoAnswer] = autoAnswerState;

    try {
      proEqState = await ProEqBridge.getState();
    } catch (_) {}

    _btSub = BtBridge.events.listen(_handleBtEvent);
    await refreshEnvironment();

    if (autoConnect && hasPermissions && bluetoothEnabled) {
      await connect();
    }
    notifyListeners();
  }

  Future<void> refreshEnvironment() async {
    try {
      hasPermissions = await BtBridge.hasPermissions();
      bluetoothEnabled = await BtBridge.isBluetoothEnabled();
      if (hasPermissions) {
        pairedDevices = await BtBridge.getPairedDevices();
      }
    } catch (_) {}
    notifyListeners();
  }

  Future<void> requestPermissionsAndConnect() async {
    final ok = await BtBridge.requestPermissions();
    hasPermissions = ok;
    await refreshEnvironment();
    if (ok && bluetoothEnabled) {
      await connect();
    } else if (!ok) {
      _toast('Bluetooth permission is required to connect.');
    }
  }

  Future<void> connect([String? addressOverride]) async {
    if (addressOverride != null) {
      preferredAddress = addressOverride;
      await SystemBridge.savePref('preferred_address', addressOverride);
    }
    await refreshEnvironment();
    if (!hasPermissions) {
      linkStatus = LinkStatus.error;
      linkDetail = 'Grant Bluetooth permission to connect.';
      notifyListeners();
      return;
    }
    if (!bluetoothEnabled) {
      linkStatus = LinkStatus.error;
      linkDetail = 'Turn on Bluetooth to connect.';
      notifyListeners();
      return;
    }
    await BtBridge.connect(preferredAddress);
  }

  Future<void> disconnect() async {
    _stopPolling();
    if (hwRinging) {
      await _send(_codec.findBuds(false), 'Find stop');
      hwRinging = false;
    }
    if (tonePlaying) {
      await FinderBridge.stopTone();
      tonePlaying = false;
      toneSide = 'none';
    }
    await BtBridge.disconnect();
  }

  void _handleBtEvent(Map<dynamic, dynamic> event) {
    final type = event['type'] as String?;
    switch (type) {
      case 'state':
        final st = event['state'] as String? ?? 'disconnected';
        final detail = event['detail'] as String? ?? '';
        final prevConnected = isConnected;
        deviceName = event['name'] as String? ?? deviceName;
        deviceAddress = event['address'] as String? ?? deviceAddress;
        activeUuid = event['uuid'] as String?;
        linkDetail = detail;
        switch (st) {
          case 'connected':
            linkStatus = LinkStatus.connected;
            if (!prevConnected) _onConnected();
            break;
          case 'connecting':
            linkStatus = LinkStatus.connecting;
            break;
          case 'error':
            linkStatus = LinkStatus.error;
            if (prevConnected) _onDisconnected();
            break;
          default:
            linkStatus = LinkStatus.disconnected;
            if (prevConnected) _onDisconnected();
            break;
        }
        _syncNativeSnapshot();
        notifyListeners();
        break;
      case 'rx':
        final raw = event['bytes'];
        if (raw is Uint8List) {
          _onBytes(raw);
        } else if (raw is List) {
          _onBytes(Uint8List.fromList(raw.cast<int>()));
        }
        break;
      case 'cycle_anc':
        cycleAncQuick();
        break;
      case 'set_anc':
        final modeStr = event['mode'] as String?;
        if (modeStr == 'ANC') {
          setAncMode(lastAncLevel);
        } else if (modeStr == 'TRANSPARENCY') {
          setAncMode(AncMode.transparency);
        } else if (modeStr == 'OFF') {
          setAncMode(AncMode.off);
        }
        break;
      case 'refresh':
        refreshLive();
        break;
      case 'finder_stopped':
        tonePlaying = false;
        toneSide = 'none';
        notifyListeners();
        break;
    }
  }

  void _onConnected() {
    _framer.reset();
    _addTrace('EVT', 'Connected to ${deviceName ?? Air5Constants.modelName} ($activeUuid)');
    usage.onConnected();
    ProEqBridge.setBudsConnected(true).then((_) => _refreshProEq());
    _runInitSequence();
    _startPolling();
  }

  void _onDisconnected() {
    _stopPolling();
    _fitTimer?.cancel();
    fitTesting = false;
    hwRinging = false;
    if (tonePlaying) {
      FinderBridge.stopTone();
      tonePlaying = false;
      toneSide = 'none';
    }
    _addTrace('EVT', 'Disconnected: $linkDetail');
    usage.onDisconnected();
    ProEqBridge.setBudsConnected(false).then((_) => _refreshProEq());
  }

  Future<void> _runInitSequence() async {
    await Future.delayed(const Duration(milliseconds: 300));
    if (!isConnected) return;

    final queue = <(Uint8List, String)>[
      (_codec.handshake(), 'Handshake 0x0100'),
      (_codec.productId(), 'ProductId 0x0103'),
      (_codec.vendorId(), 'VendorId 0x0102'),
      // Air 5 does NOT answer 0x0200, so subscribe directly without stalling!
      (_codec.registerNotify(), 'Subscribe 0x0205'),
      (_codec.firmware(), 'Firmware 0x0105'),
      (_codec.battery(useFixedSeq: false), 'Battery 0x0106'),
      (_codec.wearing(), 'Wear 0x0109'),
      (_codec.colorId(), 'Color 0x010B'),
      (_codec.readAncMode(), 'ANC Mode 0x010C'),
      (_codec.readSmartLevel(), 'Smart Level 0x010C 04'),
      (_codec.readHoldCycle(), 'Hold Cycle 0x010C 02'),
      (_codec.readFeatures(), 'Features 0x010D'),
      (_codec.readEqCurrent(), 'EQ Current 0x010F'),
      (_codec.readEqCustomList(), 'EQ Custom 0x0122'),
      (_codec.readBassLevel(), 'Dynamic Bass 0x0124'),
      (_codec.readVolumeEnhancer(), 'Vol Enhancer 0x0110'),
      (_codec.readGestures(), 'Gestures 0x0108'),
    ];
    for (final (pkt, label) in queue) {
      if (!isConnected) return;
      await _send(pkt, label);
      await Future.delayed(const Duration(milliseconds: 160));
    }

    // If Pro EQ is active with auto-flatten enabled, switch buds EQ to Original sound (0)
    if (proEqState['shouldFlatten'] == true && currentEqId != 0) {
      await _send(_codec.selectEq(0), 'Auto-flatten EQ -> 0');
    }
  }

  void setForeground(bool inForeground) {
    if (_inForeground == inForeground) return;
    _inForeground = inForeground;
    if (!inForeground) {
      // Stop RFCOMM polling completely while backgrounded/locked.
      // Unsolicited 0x0204 pushes still arrive at 0% polling cost.
      _stopPolling();
    } else if (isConnected) {
      refreshLive();
      _startPolling();
    }
  }

  void _startPolling() {
    _stopPolling();
    if (!_inForeground) return;
    // Gentle 15 s backup poll while open; live updates come via 0x0204 pushes.
    _pollTimer = Timer.periodic(const Duration(seconds: 15), (_) {
      if (!isConnected || !_inForeground) return;
      _send(_codec.battery(useFixedSeq: false), 'Poll Battery', quiet: true);
    });
  }

  void _stopPolling() {
    _pollTimer?.cancel();
    _pollTimer = null;
  }

  Future<void> refreshLive() async {
    if (!isConnected) {
      await connect();
      return;
    }
    await _send(_codec.battery(), 'Refresh Battery');
    await Future.delayed(const Duration(milliseconds: 90));
    await _send(_codec.readAncMode(), 'Refresh ANC');
    await Future.delayed(const Duration(milliseconds: 90));
    await _send(_codec.wearing(), 'Refresh Wear');
  }

  void _onBytes(Uint8List chunk) {
    final frames = _framer.push(chunk);
    for (final frame in frames) {
      _addTrace('RX', bytesToHex(frame.raw));

      // Answer device-originated requests (clock 0x0500, F2, F4)
      final unix = DateTime.now().millisecondsSinceEpoch ~/ 1000;
      final autoReply = _codec.answerFor(frame, unix);
      if (autoReply != null) {
        _send(autoReply, 'Auto-reply 0x${(frame.cmd | 0x8000).toRadixString(16)}', quiet: true);
      }

      final ev = _codec.decode(frame);
      if (ev != null) _applyEvent(ev);
    }
  }

  void _applyEvent(Air5Event ev) {
    var changed = true;
    switch (ev) {
      case BitmapEvent():
        bitmap = ev.bitmap;
        break;
      case ProductIdEvent():
        productId = ev.productId;
        break;
      case OfferedBroadcastEvent():
        final filtered = Air5Constants.notifyIds
            .where((id) => ev.codes.contains(id))
            .toList();
        if (filtered.isNotEmpty) {
          _send(_codec.registerNotify(filtered), 'Subscribe filtered');
        }
        changed = false;
        break;
      case FirmwareEvent():
        firmware = ev.version;
        firmwareParts = ev.parts;
        break;
      case BatteryEvent():
        battery = battery.copyWith(
          left: ev.left,
          right: ev.right,
          caseLevel: ev.caseLevel,
          chargingLeft: ev.chargingLeft,
          chargingRight: ev.chargingRight,
          chargingCase: ev.chargingCase,
          updatedAtMs: DateTime.now().millisecondsSinceEpoch,
        );
        usage.onBattery(battery.left, battery.right, battery.caseLevel);
        _checkLowBattery();
        _syncNativeSnapshot();
        break;
      case WearEvent():
        if (ev.left != null) wearLeft = ev.left!;
        if (ev.right != null) wearRight = ev.right!;
        if (ev.caseState != null) wearCase = ev.caseState!;
        break;
      case ColorIdEvent():
        colorId = ev.colorId;
        colorRaw = ev.rawHex;
        SystemBridge.savePref('color_id', colorId);
        SystemBridge.savePref('color_raw', colorRaw);
        break;
      case AncModeEvent():
        ancMode = ev.mode;
        if (ev.mode.isAnc && ev.mode != AncMode.ancSmart) {
          lastAncLevel = ev.mode;
        }
        _syncNativeSnapshot();
        break;
      case SmartLevelEvent():
        smartLevel = ev.level;
        break;
      case HoldCycleMaskEvent():
        holdCycleMask = ev.mask;
        break;
      case FeaturesEvent():
        features = {...features, ...ev.values};
        // Keep persisted write-only auto-answer value
        features[Air5Constants.featAutoAnswer] = autoAnswerState;
        break;
      case EqCurrentEvent():
        currentEqId = ev.id;
        break;
      case EqCustomListEvent():
        customEqs = ev.presets;
        final sel = ev.presets.where((p) => p.selected).firstOrNull;
        if (sel != null) currentEqId = sel.id;
        break;
      case BassLevelEvent():
        bassLevel = ev.level.clamp(Air5Constants.bassMin, Air5Constants.bassMax);
        break;
      case VolumeEnhancerEvent():
        volumeEnhancer = ev.enabled;
        break;
      case GesturesEvent():
        gestures = ev.table;
        break;
      case FitTestEvent():
        _fitTimer?.cancel();
        fitTesting = false;
        fitLeft = ev.left;
        fitRight = ev.right;
        break;
      case WriteAckEvent():
        if (ev.cmd == Air5Constants.cmdSetAnc && ev.status == 0x0E) {
          _toast('Put at least one earbud in your ear');
        } else if (ev.cmd == Air5Constants.cmdSaveCustomEq && ev.status == 0x00) {
          _send(_codec.readEqCustomList(), 'Re-read Custom EQ');
          _send(_codec.readEqCurrent(), 'Re-read Current EQ');
        } else if (ev.status != 0x00) {
          _addTrace('ERR', 'Write 0x${ev.cmd.toRadixString(16)} refused (0x${ev.status.toRadixString(16)})');
        }
        changed = false;
        break;
      case FindPhoneRequestEvent():
        if (features[Air5Constants.featFindPhone] == true) {
          SystemBridge.ringPhone();
          _toast('Find my phone triggered from earbuds');
        }
        changed = false;
        break;
      case HardwareUsageEvent():
        if (ev.leftMinutes != null) hwTotalLeftMinutes = ev.leftMinutes;
        if (ev.rightMinutes != null) hwTotalRightMinutes = ev.rightMinutes;
        break;
    }
    if (changed) notifyListeners();
  }

  // --- Controls ---

  Future<void> setAncMode(AncMode mode) async {
    if (!isConnected) return;
    await _send(_codec.setAncMode(mode), 'Set ANC ${mode.label}');
    await Future.delayed(const Duration(milliseconds: 260));
    await _send(_codec.readAncMode(), 'Verify ANC');
    if (mode == AncMode.ancSmart) {
      await Future.delayed(const Duration(milliseconds: 120));
      await _send(_codec.readSmartLevel(), 'Verify Smart Level');
    }
  }

  Future<void> cycleAncQuick() async {
    if (!isConnected) return;
    if (ancMode.isAnc) {
      await setAncMode(AncMode.transparency);
    } else if (ancMode == AncMode.transparency) {
      await setAncMode(AncMode.off);
    } else {
      await setAncMode(lastAncLevel);
    }
  }

  Future<void> setHoldCycleMask(int mask) async {
    if (!isConnected) return;
    final bits = [0x01, 0x02, 0x08].where((b) => (mask & b) != 0).length;
    if (bits < 2) {
      _toast('Select at least 2 modes to cycle.');
      return;
    }
    holdCycleMask = mask;
    notifyListeners();
    await _send(_codec.setHoldCycle(mask), 'Set Hold Cycle 0x${mask.toRadixString(16)}');
    await Future.delayed(const Duration(milliseconds: 220));
    await _send(_codec.readHoldCycle(), 'Verify Hold Cycle');
  }

  Future<void> setFeature(int id, bool on) async {
    if (!isConnected) return;
    if (id == Air5Constants.featAutoAnswer) {
      autoAnswerState = on;
      features[id] = on;
      await SystemBridge.savePref('auto_answer', on);
      notifyListeners();
      await _send(_codec.setFeature(id, on), 'Set Auto-Answer $on');
      return;
    }
    features[id] = on;
    notifyListeners();
    await _send(_codec.setFeature(id, on), 'Set Feature 0x${id.toRadixString(16)} = $on');
    await Future.delayed(const Duration(milliseconds: 220));
    await _send(_codec.readFeatures(), 'Verify Features');
  }

  Future<void> setBassLevel(int level) async {
    if (!isConnected) return;
    final clamped = level.clamp(Air5Constants.bassMin, Air5Constants.bassMax);
    bassLevel = clamped;
    notifyListeners();
    await _send(_codec.setBassLevel(clamped), 'Set Dynamic Bass $clamped');
    await Future.delayed(const Duration(milliseconds: 180));
    await _send(_codec.readBassLevel(), 'Verify Bass');
  }

  Future<void> setVolumeEnhancer(bool on) async {
    if (!isConnected) return;
    volumeEnhancer = on;
    notifyListeners();
    await _send(_codec.setVolumeEnhancer(on), 'Set Vol Enhancer $on');
    await Future.delayed(const Duration(milliseconds: 200));
    await _send(_codec.readVolumeEnhancer(), 'Verify Vol Enhancer');
  }

  Future<void> selectBuiltInEq(int id) async {
    if (!isConnected) return;
    currentEqId = id;
    notifyListeners();
    await _send(_codec.selectEq(id), 'Select EQ $id');
    await Future.delayed(const Duration(milliseconds: 200));
    await _send(_codec.readEqCurrent(), 'Verify EQ');
    await _send(_codec.readBassLevel(), 'Sync Bass');
  }

  Future<void> saveCustomEq(int action, CustomEqPreset preset) async {
    if (!isConnected) return;
    await _send(_codec.writeCustomEq(action, preset), 'Custom EQ act=$action "${preset.name}"');
    await Future.delayed(const Duration(milliseconds: 260));
    await _send(_codec.readEqCustomList(), 'Re-read Custom EQ');
    await _send(_codec.readEqCurrent(), 'Re-read Current EQ');
  }

  Future<void> updateGesture({
    required int dev,
    required int act,
    required int fn,
  }) async {
    if (!isConnected) return;
    // Update optimistic state
    final idx = gestures.indexWhere(
      (g) => g.dev == dev && g.act == act && g.button == Air5Constants.buttonPrimary,
    );
    final entry = GestureBinding(
      dev: dev,
      button: Air5Constants.buttonPrimary,
      act: act,
      func: fn,
    );
    if (idx >= 0) {
      gestures[idx] = entry;
    } else {
      gestures.add(entry);
    }
    notifyListeners();

    // Send 1 entry per frame (QuickBuds OPPO-PROTOCOL §15)
    await _send(_codec.setGestureSingle(entry), 'Set Gesture dev=$dev act=$act fn=$fn');
    await Future.delayed(const Duration(milliseconds: 250));
    await _send(_codec.readGestures(), 'Verify Gestures');
  }

  int gestureFor(int dev, int act, {int fallback = Air5Constants.fnNone}) {
    for (final g in gestures) {
      if (g.dev == dev && g.act == act && g.button == Air5Constants.buttonPrimary) {
        return g.func;
      }
    }
    return fallback;
  }

  // --- Find Earbuds ---

  Future<void> toggleHardwareRing(bool on) async {
    if (!isConnected) return;
    hwRinging = on;
    notifyListeners();
    await _send(_codec.findBuds(on), 'Hardware Ring $on');
  }

  Future<void> setFinderMode(String mode) async {
    finderMode = mode;
    await SystemBridge.savePref('finder_mode', mode);
    notifyListeners();
  }

  Future<void> startStereoTone(String side) async {
    final err = await FinderBridge.startTone(side: side, mode: finderMode);
    if (err != null) {
      _toast(err);
      return;
    }
    tonePlaying = true;
    toneSide = side;
    notifyListeners();
  }

  Future<void> stopStereoTone() async {
    await FinderBridge.stopTone();
    tonePlaying = false;
    toneSide = 'none';
    notifyListeners();
  }

  // --- Earbud Fit Test ---

  Future<void> startFitTest() async {
    if (!isConnected) return;
    fitTesting = true;
    fitLeft = FitResult.none;
    fitRight = FitResult.none;
    notifyListeners();
    await _send(_codec.fitTest(true), 'Start Fit Test');
    _fitTimer?.cancel();
    _fitTimer = Timer(const Duration(seconds: 15), () {
      if (fitTesting) {
        fitTesting = false;
        _send(_codec.fitTest(false), 'Fit Test Timeout');
        _toast('Fit test timed out — ensure both buds are in your ears.');
        notifyListeners();
      }
    });
  }

  Future<void> stopFitTest() async {
    _fitTimer?.cancel();
    fitTesting = false;
    notifyListeners();
    if (isConnected) await _send(_codec.fitTest(false), 'Stop Fit Test');
  }

  // --- Pro EQ ---

  Future<void> _refreshProEq() async {
    try {
      proEqState = await ProEqBridge.getState();
      if (proEqState['shouldFlatten'] == true && isConnected && currentEqId != 0) {
        await selectBuiltInEq(0);
      }
      notifyListeners();
    } catch (_) {}
  }

  Future<void> setProEqEnabled(bool on) async {
    proEqState = await ProEqBridge.setEnabled(on);
    if (proEqState['shouldFlatten'] == true && isConnected && currentEqId != 0) {
      await selectBuiltInEq(0);
    }
    notifyListeners();
  }

  Future<void> setProEqBand(int index, double db) async {
    proEqState = await ProEqBridge.setBand(index, db);
    notifyListeners();
  }

  Future<void> setProEqPreamp(double db) async {
    proEqState = await ProEqBridge.setPreamp(db);
    notifyListeners();
  }

  Future<void> applyProEqPreset(String id) async {
    proEqState = await ProEqBridge.applyPreset(id);
    notifyListeners();
  }

  Future<void> proEqAutoPreamp() async {
    proEqState = await ProEqBridge.autoPreamp();
    notifyListeners();
  }

  Future<void> setProEqOption(String key, bool value) async {
    proEqState = await ProEqBridge.setOption(key, value);
    if (proEqState['shouldFlatten'] == true && isConnected && currentEqId != 0) {
      await selectBuiltInEq(0);
    }
    notifyListeners();
  }

  // --- Settings ---

  Future<void> setAutoConnect(bool v) async {
    autoConnect = v;
    await SystemBridge.savePref('auto_connect', v);
    notifyListeners();
  }

  Future<void> setBackgroundService(bool v) async {
    backgroundService = v;
    await SystemBridge.savePref('background_service', v);
    await SystemBridge.setBackgroundService(v);
    notifyListeners();
  }

  Future<void> setLowBatteryAlert(bool v) async {
    lowBatteryAlert = v;
    await SystemBridge.savePref('low_battery_alert', v);
    notifyListeners();
  }

  void setShowDiagnostics(bool v) {
    showDiagnostics = v;
    notifyListeners();
  }

  Future<void> sendRaw(String cmdHex, String payloadHex) async {
    if (!isConnected) {
      _toast('Not connected');
      return;
    }
    final cleanCmd = cmdHex.trim().replaceFirst(RegExp(r'^0[xX]'), '');
    final cmd = int.tryParse(cleanCmd, radix: 16);
    if (cmd == null) {
      _toast('Invalid command hex');
      return;
    }
    final payload = hexToBytes(payloadHex);
    final frame = OppoFramer.encode(cmd, _codec.nextSeq(), payload);
    await _send(frame, 'RAW 0x${cmd.toRadixString(16).toUpperCase()}');
    _toast('Sent 0x${cmd.toRadixString(16).toUpperCase()}');
  }

  void clearTrace() {
    trace.clear();
    notifyListeners();
  }

  // --- Internal Helpers ---

  Future<void> _send(Uint8List frame, String label, {bool quiet = false}) async {
    if (!quiet) {
      _addTrace('TX', '${bytesToHex(frame)}  // $label');
    }
    await BtBridge.sendBytes(frame);
  }

  void _addTrace(String dir, String text) {
    if (trace.length >= _maxTrace) trace.removeAt(0);
    trace.add(TraceEntry(DateTime.now(), dir, text));
    if (showDiagnostics) notifyListeners();
  }

  void _checkLowBattery() {
    if (!lowBatteryAlert) return;
    final l = battery.left;
    final r = battery.right;
    if (l != null && !battery.chargingLeft) {
      if (l > 22) {
        _alertedL20 = false;
        _alertedL10 = false;
      } else if (l <= 10 && !_alertedL10) {
        _alertedL10 = true;
        SystemBridge.notifyLowBattery('Left earbud battery critically low ($l%)');
      } else if (l <= 20 && !_alertedL20) {
        _alertedL20 = true;
        SystemBridge.notifyLowBattery('Left earbud battery low ($l%)');
      }
    }
    if (r != null && !battery.chargingRight) {
      if (r > 22) {
        _alertedR20 = false;
        _alertedR10 = false;
      } else if (r <= 10 && !_alertedR10) {
        _alertedR10 = true;
        SystemBridge.notifyLowBattery('Right earbud battery critically low ($r%)');
      } else if (r <= 20 && !_alertedR20) {
        _alertedR20 = true;
        SystemBridge.notifyLowBattery('Right earbud battery low ($r%)');
      }
    }
  }

  void _syncNativeSnapshot() {
    final sig =
        '$isConnected|${battery.left}|${battery.right}|${battery.caseLevel}|'
        '${battery.chargingLeft}|${battery.chargingRight}|${battery.chargingCase}|'
        '${ancMode.name}|${deviceName ?? Air5Constants.modelName}';
    if (sig == _lastSnapshotSig) return;
    _lastSnapshotSig = sig;
    BtBridge.updateSnapshot({
      'connected': isConnected,
      'left': battery.left,
      'right': battery.right,
      'case': battery.caseLevel,
      'chargingLeft': battery.chargingLeft,
      'chargingRight': battery.chargingRight,
      'chargingCase': battery.chargingCase,
      'mode': ancMode.name,
      'modeLabel': ancMode.isAnc ? 'ANC ${ancMode.label}' : ancMode.label,
      'name': deviceName ?? Air5Constants.modelName,
    });
  }

  String currentEqLabel() {
    if (proEqState['enabled'] == true) {
      return 'Pro: ${proEqState['presetName'] ?? 'Custom'}';
    }
    for (final p in Air5Constants.builtInEqPresets) {
      if (p.id == currentEqId) return p.name;
    }
    for (final c in customEqs) {
      if (c.id == currentEqId) return c.name;
    }
    return 'Original sound';
  }

  void _toast(String msg) => onToast?.call(msg);

  @override
  void dispose() {
    _stopPolling();
    _fitTimer?.cancel();
    _btSub?.cancel();
    super.dispose();
  }
}
