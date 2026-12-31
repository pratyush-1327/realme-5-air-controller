import 'air5_constants.dart';

enum LinkStatus { disconnected, connecting, connected, error }

enum AncMode {
  off(Air5Constants.ancBitOff, 'Off'),
  transparency(Air5Constants.ancBitTransparency, 'Transparency'),
  ancLight(Air5Constants.ancBitLight, 'Min'),
  ancModerate(Air5Constants.ancBitModerate, 'Moderate'),
  ancDeep(Air5Constants.ancBitDeep, 'Max'),
  ancSmart(Air5Constants.ancBitSmart, 'Smart');

  final int bit;
  final String label;
  const AncMode(this.bit, this.label);

  bool get isAnc =>
      this == ancLight ||
      this == ancModerate ||
      this == ancDeep ||
      this == ancSmart;

  static AncMode? fromMask(int mask) {
    if (mask == 0) return null;
    if ((mask & Air5Constants.ancBitSmart) != 0) return ancSmart;
    if ((mask & Air5Constants.ancBitModerate) != 0) return ancModerate;
    if ((mask & Air5Constants.ancBitDeep) != 0) return ancDeep;
    if ((mask & Air5Constants.ancBitLight) != 0) return ancLight;
    if ((mask & Air5Constants.ancBitTransparency) != 0) return transparency;
    if ((mask & Air5Constants.ancBitOff) != 0) return off;
    return null;
  }
}

enum WearStatus {
  unknown,
  inEar,
  out,
  caseOpen,
  caseClosed;

  static WearStatus fromCode(int code) {
    switch (code & 0x07) {
      case 2:
      case 3:
      case 7:
        return inEar;
      case 4:
        return caseOpen;
      case 1:
      case 5:
        return out;
      case 0:
        return caseClosed;
      default:
        return unknown;
    }
  }

  String get label {
    switch (this) {
      case inEar:
        return 'In ear';
      case out:
        return 'Out';
      case caseOpen:
        return 'In case';
      case caseClosed:
        return 'Case closed';
      case unknown:
        return '';
    }
  }
}

class BatteryState {
  final int? left;
  final int? right;
  final int? caseLevel;
  final bool chargingLeft;
  final bool chargingRight;
  final bool chargingCase;
  final int? updatedAtMs;

  const BatteryState({
    this.left,
    this.right,
    this.caseLevel,
    this.chargingLeft = false,
    this.chargingRight = false,
    this.chargingCase = false,
    this.updatedAtMs,
  });

  BatteryState copyWith({
    int? left,
    int? right,
    int? caseLevel,
    bool clearCase = false,
    bool? chargingLeft,
    bool? chargingRight,
    bool? chargingCase,
    int? updatedAtMs,
  }) {
    return BatteryState(
      left: left ?? this.left,
      right: right ?? this.right,
      caseLevel: clearCase ? null : (caseLevel ?? this.caseLevel),
      chargingLeft: chargingLeft ?? this.chargingLeft,
      chargingRight: chargingRight ?? this.chargingRight,
      chargingCase: chargingCase ?? this.chargingCase,
      updatedAtMs: updatedAtMs ?? this.updatedAtMs,
    );
  }
}

class CustomEqPreset {
  final int id;
  final String name;
  final bool selected;
  final int minDb;
  final int maxDb;
  final List<int> freqs;
  final List<int> gains;

  const CustomEqPreset({
    required this.id,
    required this.name,
    this.selected = false,
    this.minDb = Air5Constants.eqMinDb,
    this.maxDb = Air5Constants.eqMaxDb,
    this.freqs = Air5Constants.eqBandsHz,
    required this.gains,
  });

  CustomEqPreset copyWith({
    int? id,
    String? name,
    bool? selected,
    List<int>? gains,
  }) {
    return CustomEqPreset(
      id: id ?? this.id,
      name: name ?? this.name,
      selected: selected ?? this.selected,
      minDb: minDb,
      maxDb: maxDb,
      freqs: freqs,
      gains: gains ?? List<int>.from(this.gains),
    );
  }
}

class GestureBinding {
  final int dev; // 1 = left, 2 = right, 4 = both
  final int button; // 1 = primary, 6 = on-call
  final int act; // 2 = double, 3 = triple, 4 = hold
  final int func;

  const GestureBinding({
    required this.dev,
    required this.button,
    required this.act,
    required this.func,
  });

  String get slotKey => '$dev:$button:$act';

  GestureBinding copyWithFunc(int newFunc) =>
      GestureBinding(dev: dev, button: button, act: act, func: newFunc);
}

class CapabilityBitmap {
  final Set<int> commands;
  final String rawHex;

  const CapabilityBitmap({required this.commands, required this.rawHex});

  bool supports(int cmd) => commands.contains(cmd);

  static CapabilityBitmap? parse(List<int> payload) {
    if (payload.length < 2 || payload[0] != 0) return null;
    final bytes = payload.sublist(1);
    final cmds = <int>{...Air5Constants.alwaysAllowedCommands};
    for (var bit = 0; bit < Air5Constants.bitmapBits.length; bit++) {
      final byteIdx = bit ~/ 8;
      if (byteIdx < bytes.length && ((bytes[byteIdx] >> (bit % 8)) & 1) == 1) {
        cmds.addAll(Air5Constants.bitmapBits[bit]);
      }
    }
    return CapabilityBitmap(commands: cmds, rawHex: bytesToHex(bytes));
  }
}

enum FitResult {
  none,
  good,
  average,
  poor,
  error;

  static FitResult fromCode(int code) {
    switch (code) {
      case 1:
        return good;
      case 0:
        return average;
      case 6:
        return poor;
      default:
        return error;
    }
  }

  String get label {
    switch (this) {
      case good:
        return 'Good seal';
      case average:
        return 'Average seal';
      case poor:
        return 'Poor seal — try another tip';
      case error:
        return 'Test failed — keep both buds in';
      case none:
        return 'Not tested';
    }
  }
}

class PairedBtDevice {
  final String name;
  final String address;
  const PairedBtDevice({required this.name, required this.address});
}

class TraceEntry {
  final DateTime time;
  final String dir; // TX, RX, EVT, ERR
  final String text;
  const TraceEntry(this.time, this.dir, this.text);

  String format() {
    final hh = time.hour.toString().padLeft(2, '0');
    final mm = time.minute.toString().padLeft(2, '0');
    final ss = time.second.toString().padLeft(2, '0');
    final ms = time.millisecond.toString().padLeft(3, '0');
    return '$hh:$mm:$ss.$ms $dir $text';
  }
}

String bytesToHex(List<int> bytes) {
  if (bytes.isEmpty) return '';
  final sb = StringBuffer();
  for (var i = 0; i < bytes.length; i++) {
    if (i > 0) sb.write(' ');
    sb.write((bytes[i] & 0xFF).toRadixString(16).toUpperCase().padLeft(2, '0'));
  }
  return sb.toString();
}

List<int> hexToBytes(String hex) {
  final cleaned = hex.replaceAll(RegExp(r'[^0-9A-Fa-f]'), '');
  if (cleaned.isEmpty) return [];
  final out = <int>[];
  for (var i = 0; i + 1 < cleaned.length; i += 2) {
    out.add(int.parse(cleaned.substring(i, i + 2), radix: 16));
  }
  return out;
}
