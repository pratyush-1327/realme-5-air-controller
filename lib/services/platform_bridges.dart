import 'dart:async';
import 'package:flutter/services.dart';
import '../protocol/air5_models.dart';

/// Zero-dependency MethodChannel/EventChannel bridge to native Kotlin modules.
class BtBridge {
  static const _method = MethodChannel('air5/bt');
  static const _events = EventChannel('air5/bt_events');

  static Stream<Map<dynamic, dynamic>> get events =>
      _events.receiveBroadcastStream().map((e) => e as Map<dynamic, dynamic>);

  static Future<bool> hasPermissions() async =>
      await _method.invokeMethod<bool>('hasPermissions') ?? false;

  static Future<bool> requestPermissions() async =>
      await _method.invokeMethod<bool>('requestPermissions') ?? false;

  static Future<bool> isBluetoothEnabled() async =>
      await _method.invokeMethod<bool>('isBluetoothEnabled') ?? false;

  static Future<void> openBluetoothSettings() =>
      _method.invokeMethod('openBluetoothSettings');

  static Future<List<PairedBtDevice>> getPairedDevices() async {
    final list = await _method.invokeMethod<List<dynamic>>('getPairedDevices') ?? [];
    return list
        .whereType<Map<dynamic, dynamic>>()
        .map((m) => PairedBtDevice(
              name: (m['name'] as String?) ?? 'Unknown',
              address: (m['address'] as String?) ?? '',
            ))
        .where((d) => d.address.isNotEmpty)
        .toList();
  }

  static Future<void> connect(String? preferredAddress) =>
      _method.invokeMethod('connect', {'address': preferredAddress});

  static Future<void> disconnect() => _method.invokeMethod('disconnect');

  static Future<bool> sendBytes(Uint8List data) async =>
      await _method.invokeMethod<bool>('sendBytes', data) ?? false;

  static Future<void> updateSnapshot(Map<String, dynamic> snapshot) =>
      _method.invokeMethod('updateSnapshot', snapshot);
}

class ProEqBridge {
  static const _method = MethodChannel('air5/pro_eq');

  static Future<Map<String, dynamic>> getState() async {
    final res = await _method.invokeMethod<Map<dynamic, dynamic>>('getState');
    return res == null ? {} : Map<String, dynamic>.from(res);
  }

  static Future<Map<String, dynamic>> setEnabled(bool enabled) async =>
      _map(await _method.invokeMethod('setEnabled', {'enabled': enabled}));

  static Future<Map<String, dynamic>> setBand(int index, double db) async =>
      _map(await _method.invokeMethod('setBand', {'index': index, 'db': db}));

  static Future<Map<String, dynamic>> setPreamp(double db) async =>
      _map(await _method.invokeMethod('setPreamp', {'db': db}));

  static Future<Map<String, dynamic>> applyPreset(String id) async =>
      _map(await _method.invokeMethod('applyPreset', {'id': id}));

  static Future<Map<String, dynamic>> autoPreamp() async =>
      _map(await _method.invokeMethod('autoPreamp'));

  static Future<Map<String, dynamic>> setOption(String key, bool value) async =>
      _map(await _method.invokeMethod('setOption', {'key': key, 'value': value}));

  static Future<void> setBudsConnected(bool connected) =>
      _method.invokeMethod('setBudsConnected', {'connected': connected});

  static Map<String, dynamic> _map(dynamic v) =>
      v is Map ? Map<String, dynamic>.from(v) : {};
}

class FinderBridge {
  static const _method = MethodChannel('air5/finder');

  static Future<String?> startTone({
    required String side, // 'both', 'left', 'right'
    required String mode, // 'chime', 'high_pitch'
  }) =>
      _method.invokeMethod<String>('start', {'side': side, 'mode': mode});

  static Future<void> stopTone() => _method.invokeMethod('stop');

  static Future<bool> isPlaying() async =>
      await _method.invokeMethod<bool>('isPlaying') ?? false;
}

class SystemBridge {
  static const _method = MethodChannel('air5/system');

  static Future<Map<String, dynamic>> loadPrefs() async {
    final res = await _method.invokeMethod<Map<dynamic, dynamic>>('loadPrefs');
    return res == null ? {} : Map<String, dynamic>.from(res);
  }

  static Future<void> savePref(String key, Object? value) =>
      _method.invokeMethod('savePref', {'key': key, 'value': value});

  static Future<void> setBackgroundService(bool enabled) =>
      _method.invokeMethod('setBackgroundService', {'enabled': enabled});

  static Future<String?> pinWidget() =>
      _method.invokeMethod<String>('pinWidget');

  static Future<String?> requestTile() =>
      _method.invokeMethod<String>('requestTile');

  static Future<void> notifyLowBattery(String message) =>
      _method.invokeMethod('notifyLowBattery', {'message': message});

  static Future<void> ringPhone() => _method.invokeMethod('ringPhone');
}
