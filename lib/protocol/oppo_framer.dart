import 'dart:typed_data';
import 'air5_constants.dart';

/// Parsed OPPOv1 / realme TL frame.
class OppoFrame {
  final int cmd;
  final int seq;
  final int slice;
  final Uint8List payload;
  final Uint8List raw;

  const OppoFrame({
    required this.cmd,
    required this.seq,
    required this.slice,
    required this.payload,
    required this.raw,
  });

  bool get isResponse => (cmd & 0x8000) != 0;
  int get status => payload.isNotEmpty ? (payload[0] & 0xFF) : -1;
  bool get isOk => payload.isNotEmpty && payload[0] == 0;
}

/// Encodes and streams OPPOv1 / realme TL frames with LEB128 TotalLen,
/// multi-slice reassembly, and the realme Buds Air 5 `0x8100` short-PayLen fix.
class OppoFramer {
  final List<int> _buf = [];
  List<int>? _sliceAccum;
  final List<int> discarded = [];

  static Uint8List encode(int cmd, int seq, [List<int> payload = const []]) {
    final totalLen = 7 + payload.length;
    final out = BytesBuilder(copy: false);
    out.addByte(Air5Constants.syncByte);
    _writeLeb128(out, totalLen);
    out.addByte(0x00); // whole message
    out.addByte(0x00);
    out.addByte(cmd & 0xFF);
    out.addByte((cmd >> 8) & 0xFF);
    out.addByte(seq & 0xFF);
    out.addByte(payload.length & 0xFF);
    out.addByte((payload.length >> 8) & 0xFF);
    if (payload.isNotEmpty) {
      out.add(payload);
    }
    return out.toBytes();
  }

  static void _writeLeb128(BytesBuilder out, int value) {
    var v = value;
    do {
      var b = v & 0x7F;
      v >>= 7;
      if (v != 0) b |= 0x80;
      out.addByte(b);
    } while (v != 0);
  }

  static (int value, int length)? _readLeb128(List<int> data, int offset) {
    var result = 0;
    var shift = 0;
    for (var i = 0; i < 3; i++) {
      if (offset + i >= data.length) return null;
      final b = data[offset + i] & 0xFF;
      result |= (b & 0x7F) << shift;
      if ((b & 0x80) == 0) {
        return (result, i + 1);
      }
      shift += 7;
    }
    return null;
  }

  List<OppoFrame> push(List<int> chunk) {
    _buf.addAll(chunk);
    final frames = <OppoFrame>[];

    while (true) {
      final syncIdx = _buf.indexOf(Air5Constants.syncByte);
      if (syncIdx == -1) {
        discarded.addAll(_buf);
        _buf.clear();
        break;
      }
      if (syncIdx > 0) {
        discarded.addAll(_buf.sublist(0, syncIdx));
        _buf.removeRange(0, syncIdx);
      }

      final leb = _readLeb128(_buf, 1);
      if (leb == null) {
        // 3 bytes after 0xAA with no LEB128 terminator => noise; drop AA and resync.
        if (_buf.length >= 4) {
          discarded.add(_buf.removeAt(0));
          continue;
        }
        break;
      }
      final (totalLen, lenBytes) = leb;
      if (_buf.length < 2 + lenBytes) break;

      final slice = _buf[1 + lenBytes] & 0xFF;
      final isSliced = slice >= 1 && slice <= 3;
      final minLen = isSliced ? 4 : 7;
      if (totalLen < minLen || totalLen > 4096) {
        discarded.add(_buf.removeAt(0));
        continue;
      }

      final frameSize = 1 + lenBytes + totalLen;
      if (_buf.length < frameSize) break;

      final raw = Uint8List.fromList(_buf.sublist(0, frameSize));
      _buf.removeRange(0, frameSize);

      if (isSliced) {
        final joined = _joinSlice(slice, raw.sublist(1 + lenBytes + 3));
        if (joined != null) frames.add(joined);
      } else {
        final parsed = _parseWhole(raw, 1 + lenBytes, slice);
        if (parsed != null) frames.add(parsed);
      }
    }

    // Keep discarded ring bounded
    if (discarded.length > 512) {
      discarded.removeRange(0, discarded.length - 512);
    }
    return frames;
  }

  OppoFrame? _joinSlice(int slice, Uint8List data) {
    if (slice == 1) {
      _sliceAccum = List<int>.from(data);
      return null;
    }
    final acc = _sliceAccum;
    if (acc == null) return null;
    acc.addAll(data);
    if (slice != 3) return null;
    _sliceAccum = null;
    if (acc.length < 5) return null;

    final cmd = (acc[0] & 0xFF) | ((acc[1] & 0xFF) << 8);
    final seq = acc[2] & 0xFF;
    final payLen = (acc[3] & 0xFF) | ((acc[4] & 0xFF) << 8);
    final available = acc.length - 5;
    final len = payLen < available ? payLen : available;
    final payload = Uint8List.fromList(acc.sublist(5, 5 + len));
    final raw = OppoFramer.encode(cmd, seq, payload);
    return OppoFrame(cmd: cmd, seq: seq, slice: 0, payload: payload, raw: raw);
  }

  OppoFrame? _parseWhole(Uint8List raw, int bodyOffset, int slice) {
    final bodyLen = raw.length - bodyOffset;
    if (bodyLen < 7) return null;
    final cmdOffset = bodyOffset + 2;
    final cmd = (raw[cmdOffset] & 0xFF) | ((raw[cmdOffset + 1] & 0xFF) << 8);
    final seq = raw[cmdOffset + 2] & 0xFF;
    final declaredPayLen =
        (raw[cmdOffset + 3] & 0xFF) | ((raw[cmdOffset + 4] & 0xFF) << 8);
    final payStart = cmdOffset + 5;
    final available = raw.length - payStart;

    // QUIRK (QuickBuds OPPO-PROTOCOL §6): realme Buds Air 5 declares PayLen=5
    // on 0x8100 handshake reply but sends 7 bytes (bits 34 & 38 live past PayLen).
    final int effectiveLen;
    if (cmd == (Air5Constants.cmdHandshake | 0x8000) && (slice & 0x03) == 0) {
      effectiveLen = available;
    } else {
      effectiveLen = declaredPayLen < available ? declaredPayLen : available;
    }
    final payload = Uint8List.fromList(raw.sublist(payStart, payStart + effectiveLen));
    return OppoFrame(cmd: cmd, seq: seq, slice: slice, payload: payload, raw: raw);
  }

  void reset() {
    _buf.clear();
    _sliceAccum = null;
  }
}
