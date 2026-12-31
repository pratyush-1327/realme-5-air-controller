import 'dart:convert';
import 'dart:typed_data';
import 'air5_constants.dart';
import 'air5_models.dart';
import 'oppo_framer.dart';

/// Typed inbound events decoded from realme Buds Air 5 frames.
sealed class Air5Event {
  const Air5Event();
}

class BitmapEvent extends Air5Event {
  final CapabilityBitmap bitmap;
  const BitmapEvent(this.bitmap);
}

class ProductIdEvent extends Air5Event {
  final String productId;
  const ProductIdEvent(this.productId);
}

class OfferedBroadcastEvent extends Air5Event {
  final List<int> codes;
  const OfferedBroadcastEvent(this.codes);
}

class FirmwareEvent extends Air5Event {
  final String version;
  final Map<String, String> parts;
  const FirmwareEvent(this.version, this.parts);
}

class BatteryEvent extends Air5Event {
  final int? left;
  final int? right;
  final int? caseLevel;
  final bool? chargingLeft;
  final bool? chargingRight;
  final bool? chargingCase;
  const BatteryEvent({
    this.left,
    this.right,
    this.caseLevel,
    this.chargingLeft,
    this.chargingRight,
    this.chargingCase,
  });
}

class WearEvent extends Air5Event {
  final WearStatus? left;
  final WearStatus? right;
  final WearStatus? caseState;
  const WearEvent({this.left, this.right, this.caseState});
}

class ColorIdEvent extends Air5Event {
  final int colorId;
  final String rawHex;
  const ColorIdEvent(this.colorId, this.rawHex);
}

class AncModeEvent extends Air5Event {
  final AncMode mode;
  final int rawMask;
  const AncModeEvent(this.mode, this.rawMask);
}

class SmartLevelEvent extends Air5Event {
  final AncMode level;
  final int rawMask;
  const SmartLevelEvent(this.level, this.rawMask);
}

class HoldCycleMaskEvent extends Air5Event {
  final int kind;
  final int mask;
  const HoldCycleMaskEvent(this.kind, this.mask);
}

class FeaturesEvent extends Air5Event {
  final Map<int, bool> values;
  const FeaturesEvent(this.values);
}

class EqCurrentEvent extends Air5Event {
  final int id;
  const EqCurrentEvent(this.id);
}

class EqCustomListEvent extends Air5Event {
  final List<CustomEqPreset> presets;
  const EqCustomListEvent(this.presets);
}

class BassLevelEvent extends Air5Event {
  final int level; // -5..+5
  const BassLevelEvent(this.level);
}

class VolumeEnhancerEvent extends Air5Event {
  final bool enabled;
  const VolumeEnhancerEvent(this.enabled);
}

class GesturesEvent extends Air5Event {
  final List<GestureBinding> table;
  const GesturesEvent(this.table);
}

class FitTestEvent extends Air5Event {
  final FitResult left;
  final FitResult right;
  const FitTestEvent(this.left, this.right);
}

class WriteAckEvent extends Air5Event {
  final int cmd;
  final int seq;
  final int status;
  final Uint8List data;
  const WriteAckEvent({
    required this.cmd,
    required this.seq,
    required this.status,
    required this.data,
  });
}

class FindPhoneRequestEvent extends Air5Event {
  final int code;
  const FindPhoneRequestEvent(this.code);
}

/// Real hardware cumulative listening minutes pushed as `0x050E`.
class HardwareUsageEvent extends Air5Event {
  final int? leftMinutes;
  final int? rightMinutes;
  const HardwareUsageEvent({this.leftMinutes, this.rightMinutes});
}

/// Command encoder & event decoder for realme Buds Air 5.
class OppoCodec {
  int _seq = 1;

  int nextSeq() {
    final s = _seq;
    _seq = _seq >= 0xBF ? 1 : _seq + 1;
    return s;
  }

  // --- Frame Builders ---
  // Note: Use incrementing non-zero Seq (matches QuickBuds wire captures:
  // Air 5 handshake is `AA 07 00 00 00 01 01 00 00`, NOT Seq=0x00).

  Uint8List handshake() =>
      OppoFramer.encode(Air5Constants.cmdHandshake, nextSeq());

  Uint8List vendorId() =>
      OppoFramer.encode(0x0102, nextSeq(), [0xFF, 0xFF]);

  Uint8List remoteMtu() =>
      OppoFramer.encode(0x0101, nextSeq(), [0x00, 0x02]);

  Uint8List productId() =>
      OppoFramer.encode(Air5Constants.cmdProductId, nextSeq());

  Uint8List broadcastCodes() =>
      OppoFramer.encode(Air5Constants.cmdBroadcastCodes, nextSeq());

  Uint8List registerNotify([List<int> ids = Air5Constants.notifyIds]) =>
      OppoFramer.encode(
        Air5Constants.cmdRegisterNotify,
        nextSeq(),
        [ids.length, ...ids],
      );

  Uint8List registerOne(int code) =>
      OppoFramer.encode(Air5Constants.cmdRegisterOne, nextSeq(), [code]);

  Uint8List firmware() =>
      OppoFramer.encode(Air5Constants.cmdFirmware, nextSeq());

  Uint8List battery({bool useFixedSeq = true}) => OppoFramer.encode(
        Air5Constants.cmdBattery,
        useFixedSeq ? Air5Constants.seqBattery : nextSeq(),
      );

  Uint8List wearing() =>
      OppoFramer.encode(Air5Constants.cmdWearing, Air5Constants.seqWearing);

  Uint8List colorId() =>
      OppoFramer.encode(Air5Constants.cmdColorId, nextSeq());

  Uint8List readAncMode() =>
      OppoFramer.encode(Air5Constants.cmdAnc, nextSeq(), [0x01, 0x01]);

  Uint8List readSmartLevel() =>
      OppoFramer.encode(Air5Constants.cmdAnc, nextSeq(), [0x04, 0x01]);

  Uint8List readHoldCycle() => OppoFramer.encode(
        Air5Constants.cmdAnc,
        nextSeq(),
        [0x02, Air5Constants.holdTypeShared],
      );

  Uint8List setAncMode(AncMode mode) => OppoFramer.encode(
        Air5Constants.cmdSetAnc,
        nextSeq(),
        [0x01, 0x01, mode.bit],
      );

  Uint8List setHoldCycle(int mask) => OppoFramer.encode(
        Air5Constants.cmdSetAnc,
        nextSeq(),
        [0x02, Air5Constants.holdTypeShared, mask & 0x0B],
      );

  Uint8List readFeatures([List<int> ids = Air5Constants.statusQueryIds]) =>
      OppoFramer.encode(
        Air5Constants.cmdFeatures,
        nextSeq(),
        [ids.length, ...ids],
      );

  Uint8List setFeature(int id, bool on) =>
      OppoFramer.encode(Air5Constants.cmdSetFeature, nextSeq(), [id, on ? 1 : 0]);

  Uint8List readEqCurrent() =>
      OppoFramer.encode(Air5Constants.cmdEqCurrent, nextSeq());

  Uint8List selectEq(int id) =>
      OppoFramer.encode(Air5Constants.cmdSelectEq, nextSeq(), [id & 0xFF]);

  Uint8List readEqCustomList() =>
      OppoFramer.encode(Air5Constants.cmdEqCustomList, nextSeq());

  /// `0x0418 <action> FA 06 <id> <nameLen> <name> <bandCount> [<freq LE> <gain s8>]...`
  Uint8List writeCustomEq(int action, CustomEqPreset preset) {
    final nameBytes = utf8.encode(preset.name.trim().isEmpty ? 'Custom' : preset.name.trim());
    final count = preset.freqs.length < preset.gains.length
        ? preset.freqs.length
        : preset.gains.length;
    final payload = <int>[
      action,
      preset.minDb & 0xFF, // 0xFA (-6)
      preset.maxDb & 0xFF, // 0x06 (+6)
      action == Air5Constants.eqActionCreate ? 0x00 : (preset.id & 0xFF),
      nameBytes.length,
      ...nameBytes,
      count,
    ];
    for (var i = 0; i < count; i++) {
      final f = preset.freqs[i];
      final g = preset.gains[i].clamp(preset.minDb, preset.maxDb);
      payload.add(f & 0xFF);
      payload.add((f >> 8) & 0xFF);
      payload.add(g & 0xFF);
    }
    return OppoFramer.encode(Air5Constants.cmdSaveCustomEq, nextSeq(), payload);
  }

  /// Dynamic Bass read (`0x0124`) -> `00 FB 05 <level s8>`.
  Uint8List readBassLevel() =>
      OppoFramer.encode(Air5Constants.cmdBassLevel, nextSeq());

  /// Dynamic Bass write (`0x041B FB 05 <level s8>`). NO band byte on Air 5!
  Uint8List setBassLevel(int level) {
    final clamped = level.clamp(Air5Constants.bassMin, Air5Constants.bassMax);
    return OppoFramer.encode(
      Air5Constants.cmdSetBassLevel,
      nextSeq(),
      [0xFB, 0x05, clamped & 0xFF],
    );
  }

  Uint8List readVolumeEnhancer() =>
      OppoFramer.encode(Air5Constants.cmdVolumeEnhancer, nextSeq());

  Uint8List setVolumeEnhancer(bool on) =>
      OppoFramer.encode(Air5Constants.cmdSetVolumeEnhancer, nextSeq(), [on ? 1 : 0]);

  Uint8List readGestures() =>
      OppoFramer.encode(Air5Constants.cmdGestures, nextSeq());

  /// Single-entry write per frame (QuickBuds OPPO-PROTOCOL §15).
  Uint8List setGestureSingle(GestureBinding binding) => OppoFramer.encode(
        Air5Constants.cmdSetGesture,
        nextSeq(),
        [0x01, binding.dev, binding.button, binding.act, binding.func],
      );

  Uint8List findBuds(bool on) =>
      OppoFramer.encode(Air5Constants.cmdFindBuds, nextSeq(), [on ? 1 : 0]);

  Uint8List fitTest(bool on) =>
      OppoFramer.encode(Air5Constants.cmdFitTest, nextSeq(), [on ? 1 : 0]);

  /// Builds automatic replies to requests originating from the buds (`0x0500`, `0x0204 F2/F4`).
  Uint8List? answerFor(OppoFrame frame, int unixSeconds) {
    if ((frame.cmd & 0x8000) != 0) return null;
    if (frame.cmd == Air5Constants.cmdReqTime) {
      return OppoFramer.encode(0x8500, frame.seq, [
        0x00,
        unixSeconds & 0xFF,
        (unixSeconds >> 8) & 0xFF,
        (unixSeconds >> 16) & 0xFF,
        (unixSeconds >> 24) & 0xFF,
      ]);
    }
    if (frame.cmd == Air5Constants.cmdPush && frame.payload.isNotEmpty) {
      final code = frame.payload[0];
      if (code == 0xF2) {
        return OppoFramer.encode(0x8204, frame.seq, [0x00, 0xF2]);
      }
      if (code == 0xF4) {
        final jsonBytes = frame.payload.sublist(1);
        if (jsonBytes.isEmpty) {
          return OppoFramer.encode(0x8204, frame.seq, [0x00, 0xF4]);
        }
        try {
          final obj = jsonDecode(utf8.decode(jsonBytes));
          final echo = (obj is Map && obj['cmd'] is String)
              ? jsonEncode({'cmd': obj['cmd']})
              : '{}';
          return OppoFramer.encode(
            0x8204,
            frame.seq,
            [0x00, 0xF4, ...utf8.encode(echo)],
          );
        } catch (_) {
          return OppoFramer.encode(0x8204, frame.seq, [0x01, 0xF4]);
        }
      }
    }
    return null;
  }

  // --- Decoder ---

  Air5Event? decode(OppoFrame frame) {
    final cmd = frame.cmd;
    final p = frame.payload;

    if (cmd == Air5Constants.cmdPush) return _decodePush(p);
    if (cmd == Air5Constants.cmdReqFindPhone) {
      return FindPhoneRequestEvent(p.isNotEmpty ? p[0] : 0);
    }
    if (cmd == Air5Constants.cmdFeaturePush) {
      return _decodeFeaturePush(p);
    }
    if (cmd == Air5Constants.cmdEqChangedPush && p.isNotEmpty) {
      return EqCurrentEvent(p[0] & 0xFF);
    }
    if (cmd == Air5Constants.cmdEqCustomPush) {
      final list = _parseCustomEqList(p);
      return list == null ? null : EqCustomListEvent(list);
    }
    if (cmd == Air5Constants.cmdBassPush && p.length >= 3) {
      return BassLevelEvent(_toSigned8(p[2]));
    }
    if (cmd == 0x050E && p.isNotEmpty) {
      return _decodeHardwareUsage(p);
    }

    // Write ACKs (0x84xx)
    if ((cmd & 0xFF00) == 0x8400 && p.isNotEmpty) {
      return WriteAckEvent(
        cmd: cmd & 0x7FFF,
        seq: frame.seq,
        status: p[0] & 0xFF,
        data: Uint8List.fromList(p.sublist(1)),
      );
    }

    // Replies below require leading status == 0x00
    if (cmd == 0x8109 && p.length >= 2) {
      return _decodeWear(p);
    }
    if (p.isEmpty || p[0] != 0x00) return null;

    switch (cmd) {
      case 0x8100:
        final bm = CapabilityBitmap.parse(p);
        return bm == null ? null : BitmapEvent(bm);
      case 0x8103:
        if (p.length < 4) return null;
        final id = (p[1] & 0xFF) | ((p[2] & 0xFF) << 8) | ((p[3] & 0xFF) << 16);
        return ProductIdEvent(id.toRadixString(16).toUpperCase().padLeft(6, '0'));
      case 0x8200:
        if (p.length < 2) return null;
        final n = p[1] & 0xFF;
        final end = (2 + n).clamp(2, p.length);
        return OfferedBroadcastEvent(p.sublist(2, end));
      case 0x8105:
        return _decodeFirmware(p);
      case 0x8106:
        return _decodeBattery(p.sublist(1));
      case 0x810B:
        if (p.length < 2) return null;
        return ColorIdEvent(p[1] & 0xFF, bytesToHex(p));
      case 0x810C:
        return _decodeAnc(p.sublist(1));
      case 0x810D:
        return _decodeFeatures(p.sublist(1));
      case 0x810F:
        return p.length >= 2 ? EqCurrentEvent(p[1] & 0xFF) : null;
      case 0x8122:
        final list = _parseCustomEqList(p.sublist(1));
        return list == null ? null : EqCustomListEvent(list);
      case 0x8124:
        return p.length >= 4 ? BassLevelEvent(_toSigned8(p[3])) : null;
      case 0x8110:
        return p.length >= 2 ? VolumeEnhancerEvent(p[1] != 0) : null;
      case 0x8108:
        return _decodeGestures(p.sublist(1));
      default:
        return null;
    }
  }

  Air5Event? _decodePush(List<int> p) {
    if (p.isEmpty) return null;
    final code = p[0] & 0xFF;
    final body = p.sublist(1);
    switch (code) {
      case 0x01:
        return _decodeBattery(body);
      case 0x02:
        return _decodeWearPairs(body);
      case 0x03:
        return _decodeAnc(body);
      case 0x04:
        FitResult? left;
        FitResult? right;
        for (var i = 0; i + 1 < body.length; i += 2) {
          final dev = body[i] & 0xFF;
          final res = FitResult.fromCode(body[i + 1] & 0xFF);
          if (dev == 1) left = res;
          if (dev == 2) right = res;
        }
        if (left == null && right == null) return null;
        return FitTestEvent(left ?? FitResult.error, right ?? FitResult.error);
      case 0x05:
        if (body.isEmpty) return null;
        return FeaturesEvent({Air5Constants.featGameMode: body[0] != 0});
      default:
        return null;
    }
  }

  BatteryEvent? _decodeBattery(List<int> data) {
    if (data.length < 3) return null;
    final count = data[0] & 0xFF;
    int? left, right, caseLvl;
    bool? chgL, chgR, chgC;
    var any = false;
    for (var i = 0; i < count && 1 + i * 2 + 1 < data.length; i++) {
      final part = data[1 + i * 2] & 0xFF;
      final raw = data[2 + i * 2] & 0xFF;
      final pct = raw & 0x7F;
      final charging = (raw & 0x80) != 0;
      if (pct > 100) continue; // e.g. 0xFF = unknown
      if (part == 1) {
        left = pct;
        chgL = charging;
        any = true;
      } else if (part == 2) {
        right = pct;
        chgR = charging;
        any = true;
      } else if (part == 3) {
        if (!(pct == 0 && !charging)) {
          caseLvl = pct;
        }
        chgC = charging;
        any = true;
      }
    }
    if (!any) return null;
    return BatteryEvent(
      left: left,
      right: right,
      caseLevel: caseLvl,
      chargingLeft: chgL,
      chargingRight: chgR,
      chargingCase: chgC,
    );
  }

  WearEvent? _decodeWear(List<int> p) {
    // Either `<count> <part> <state>...` or `00 <count> <part> <state>...`
    if (p.length >= 3 && p[0] == 0x00) {
      return _decodeWearPairs(p.sublist(1));
    }
    return _decodeWearPairs(p);
  }

  WearEvent? _decodeWearPairs(List<int> data) {
    if (data.length < 3) return null;
    final count = data[0] & 0xFF;
    WearStatus? left, right, caseState;
    var any = false;
    for (var i = 0; i < count && 1 + i * 2 + 1 < data.length; i++) {
      final part = data[1 + i * 2] & 0xFF;
      final st = WearStatus.fromCode(data[2 + i * 2] & 0xFF);
      if (part == 1) {
        left = st;
        any = true;
      } else if (part == 2) {
        right = st;
        any = true;
      } else if (part == 3) {
        caseState = st;
        any = true;
      }
    }
    return any ? WearEvent(left: left, right: right, caseState: caseState) : null;
  }

  Air5Event? _decodeAnc(List<int> d) {
    if (d.length < 3) return null;
    final type = d[0] & 0xFF;
    final arg = d[1] & 0xFF;
    final mask = _readLeMask(d.sublist(2));
    if (type == 0x01 && arg == 0x01) {
      final mode = AncMode.fromMask(mask);
      return mode == null ? null : AncModeEvent(mode, mask);
    }
    if (type == 0x02) {
      return HoldCycleMaskEvent(arg, mask);
    }
    if (type == 0x04 && arg == 0x01) {
      final level = AncMode.fromMask(mask);
      return level == null ? null : SmartLevelEvent(level, mask);
    }
    return null;
  }

  FeaturesEvent? _decodeFeatures(List<int> data) {
    if (data.isEmpty) return null;
    final count = data[0] & 0xFF;
    final map = <int, bool>{};
    for (var i = 0; i < count && 1 + i * 2 + 1 < data.length; i++) {
      final id = data[1 + i * 2] & 0xFF;
      final val = data[2 + i * 2] & 0xFF;
      map[id] = val != 0;
    }
    return map.isEmpty ? null : FeaturesEvent(map);
  }

  FeaturesEvent? _decodeFeaturePush(List<int> data) {
    if (data.isEmpty) return null;
    final count = data[0] & 0xFF;
    final map = <int, bool>{};
    for (var i = 0; i < count && 1 + i * 2 + 1 < data.length; i++) {
      map[data[1 + i * 2] & 0xFF] = (data[2 + i * 2] & 0xFF) != 0;
    }
    return map.isEmpty ? null : FeaturesEvent(map);
  }

  GesturesEvent? _decodeGestures(List<int> data) {
    if (data.length < 2) return null;
    final count = data[0] & 0xFF;
    if (count == 0) return null;
    final entries = <GestureBinding>[];
    var off = 1;
    for (var i = 0; i < count && off + 3 < data.length; i++) {
      entries.add(GestureBinding(
        dev: data[off] & 0xFF,
        button: data[off + 1] & 0xFF,
        act: data[off + 2] & 0xFF,
        func: data[off + 3] & 0xFF,
      ));
      off += 4;
    }
    return entries.isEmpty ? null : GesturesEvent(entries);
  }

  FirmwareEvent? _decodeFirmware(List<int> p) {
    if (p.length < 3) return null;
    final raw = utf8.decode(p.sublist(2), allowMalformed: true).replaceAll('\x00', '');
    final tokens = raw.split(',').map((e) => e.trim()).toList();
    final parts = <String, String>{};
    final versions = <String>[];
    const names = ['', 'left', 'right', 'case'];
    for (var i = 0; i + 2 < tokens.length; i += 3) {
      final dev = int.tryParse(tokens[i]);
      final vType = tokens[i + 1];
      final ver = tokens[i + 2];
      if (vType == '2' && ver.isNotEmpty && ver != '0') {
        if (dev != null && dev >= 1 && dev <= 3) parts[names[dev]] = ver;
        if (!versions.contains(ver)) versions.add(ver);
      }
    }
    if (versions.isEmpty) return null;
    return FirmwareEvent(versions.join(' / '), parts);
  }

  /// `0x050E`: `<count> (<part> <minutes u32 LE>)...` (verified live: L=3968m = 66h 8m, R=3815m = 63h 35m).
  HardwareUsageEvent? _decodeHardwareUsage(List<int> p) {
    final count = p[0] & 0xFF;
    int? left;
    int? right;
    var off = 1;
    for (var i = 0; i < count && off + 4 < p.length; i++) {
      final part = p[off] & 0xFF;
      final mins = (p[off + 1] & 0xFF) |
          ((p[off + 2] & 0xFF) << 8) |
          ((p[off + 3] & 0xFF) << 16) |
          ((p[off + 4] & 0xFF) << 24);
      if (part == 1) left = mins;
      if (part == 2) right = mins;
      off += 5;
    }
    if (left == null && right == null) return null;
    return HardwareUsageEvent(leftMinutes: left, rightMinutes: right);
  }

  List<CustomEqPreset>? _parseCustomEqList(List<int> data) {
    if (data.isEmpty) return null;
    final count = data[0] & 0xFF;
    var off = 1;
    final out = <CustomEqPreset>[];
    for (var i = 0; i < count; i++) {
      if (off + 5 > data.length) return null;
      final selected = data[off] != 0;
      final minDb = _toSigned8(data[off + 1]);
      final maxDb = _toSigned8(data[off + 2]);
      final id = data[off + 3] & 0xFF;
      final nameLen = data[off + 4] & 0xFF;
      off += 5;
      if (off + nameLen >= data.length) return null;
      final name = utf8.decode(data.sublist(off, off + nameLen), allowMalformed: true);
      off += nameLen;
      final bands = data[off++] & 0xFF;
      if (off + bands * 3 > data.length) return null;
      final freqs = <int>[];
      final gains = <int>[];
      for (var b = 0; b < bands; b++) {
        freqs.add((data[off] & 0xFF) | ((data[off + 1] & 0xFF) << 8));
        gains.add(_toSigned8(data[off + 2]));
        off += 3;
      }
      out.add(CustomEqPreset(
        id: id,
        name: name,
        selected: selected,
        minDb: minDb,
        maxDb: maxDb,
        freqs: freqs,
        gains: gains,
      ));
    }
    return out;
  }

  static int _readLeMask(List<int> bytes) {
    var val = 0;
    final len = bytes.length > 4 ? 4 : bytes.length;
    for (var i = 0; i < len; i++) {
      val |= (bytes[i] & 0xFF) << (i * 8);
    }
    return val;
  }

  static int _toSigned8(int b) {
    final v = b & 0xFF;
    return v >= 128 ? v - 256 : v;
  }
}
