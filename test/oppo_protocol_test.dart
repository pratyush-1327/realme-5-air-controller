import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:air5_companion/protocol/air5_constants.dart';
import 'package:air5_companion/protocol/air5_models.dart';
import 'package:air5_companion/protocol/oppo_codec.dart';
import 'package:air5_companion/protocol/oppo_framer.dart';

void main() {
  group('OppoFramer & Air 5 Quirks', () {
    test('encodes and decodes LEB128 framing including multi-byte lengths', () {
      final encoded = OppoFramer.encode(0x0205, 5, [3, 1, 2, 3]);
      expect(encoded, [0xAA, 11, 0, 0, 0x05, 0x02, 5, 4, 0, 3, 1, 2, 3]);

      final big = OppoFramer.encode(0x0401, 1, List.filled(200, 0));
      expect(big.sublist(0, 3), [0xAA, 0xCF, 0x01]);
      final frames = OppoFramer().push(big);
      expect(frames.length, 1);
      expect(frames.first.payload.length, 200);
    });

    test('reads realme Buds Air 5 0x8100 short-PayLen bitmap to frame end', () {
      // Exact capture from QuickBuds docs/OPPO-PROTOCOL.md §6
      final capture = Uint8List.fromList([
        0xAA, 0x0E, 0x00, 0x00, 0x00, 0x81, 0x01, 0x05, 0x00,
        0x00, 0xBF, 0x0F, 0x5A, 0x00, 0x45, 0x70,
      ]);
      final frames = OppoFramer().push(capture);
      expect(frames.length, 1);
      final ev = OppoCodec().decode(frames.first);
      expect(ev, isA<BitmapEvent>());
      final bm = (ev as BitmapEvent).bitmap;
      expect(bm.supports(Air5Constants.cmdEqCustomList), isTrue); // bit 34
      expect(bm.supports(Air5Constants.cmdSaveCustomEq), isTrue); // bit 34
      expect(bm.supports(Air5Constants.cmdBassLevel), isTrue);    // bit 38
      expect(bm.supports(Air5Constants.cmdSetBassLevel), isTrue); // bit 38
    });

    test('reassembles multi-slice frames and resyncs after noise', () {
      final f = OppoFramer();
      final payload = List<int>.generate(240, (i) => i & 0xFF);
      final msg = [0x15, 0x81, 4, payload.length & 0xFF, (payload.length >> 8) & 0xFF, ...payload];
      List<int> slice(int kind, int fsn, List<int> body) =>
          [0xAA, 3 + body.length, kind, 0, fsn, ...body];

      expect(f.push(slice(1, 0, msg.sublist(0, 80))), isEmpty);
      expect(f.push(slice(2, 1, msg.sublist(80, 160))), isEmpty);
      final joined = f.push(slice(3, 2, msg.sublist(160)));
      expect(joined.length, 1);
      expect(joined.first.cmd, 0x8115);
      expect(joined.first.payload, payload);

      // Corrupt length header followed by real frame
      final good = OppoFramer.encode(0x8106, 0xF0, [0, 1, 1, 80]);
      final out = OppoFramer().push([0xAA, 0x80, 0x80, 0x80, ...good]);
      expect(out.length, 1);
      expect(out.first.cmd, 0x8106);
    });
  });

  group('OppoCodec realme Buds Air 5', () {
    final codec = OppoCodec();

    test('decodes battery with charging bit and ignores unknown 0xFF case', () {
      final f = OppoFramer()
          .push(OppoFramer.encode(0x8106, 0xF0, [0, 3, 1, 0x64, 2, 0xD0, 3, 0xFF]))
          .first;
      final ev = codec.decode(f) as BatteryEvent;
      expect(ev.left, 100);
      expect(ev.chargingLeft, isFalse);
      expect(ev.right, 80);
      expect(ev.chargingRight, isTrue);
      expect(ev.caseLevel, isNull);
    });

    test('decodes ANC modes, Smart level push, and separates hold-cycle echo', () {
      for (final (bit, expected) in [
        (0x01, AncMode.off),
        (0x02, AncMode.transparency),
        (0x04, AncMode.ancLight),
        (0x08, AncMode.ancDeep),
        (0x10, AncMode.ancModerate),
        (0x20, AncMode.ancSmart),
      ]) {
        final f = OppoFramer()
            .push(OppoFramer.encode(0x0204, 1, [0x03, 0x01, 0x01, bit]))
            .first;
        final ev = codec.decode(f) as AncModeEvent;
        expect(ev.mode, expected);
      }

      final smart = OppoFramer()
          .push(OppoFramer.encode(0x0204, 2, [0x03, 0x04, 0x01, 0x10]))
          .first;
      expect((codec.decode(smart) as SmartLevelEvent).level, AncMode.ancModerate);

      final hold = OppoFramer()
          .push(OppoFramer.encode(0x0204, 3, [0x03, 0x02, 0x01, 0x0B]))
          .first;
      final holdEv = codec.decode(hold);
      expect(holdEv, isA<HoldCycleMaskEvent>());
      expect((holdEv as HoldCycleMaskEvent).mask, 0x0B);
    });

    test('Dynamic Bass write has NO band byte (Air 5 single slider)', () {
      final frameBytes = codec.setBassLevel(-3);
      final parsed = OppoFramer().push(frameBytes).first;
      expect(parsed.cmd, Air5Constants.cmdSetBassLevel);
      expect(parsed.payload, [0xFB, 0x05, (-3) & 0xFF]);

      final rx = OppoFramer()
          .push(OppoFramer.encode(0x8124, 0, [0x00, 0xFB, 0x05, 0xFD]))
          .first;
      expect((codec.decode(rx) as BassLevelEvent).level, -3);
    });

    test('Custom EQ round-trips FA 06 6-band preset', () {
      final preset = CustomEqPreset(
        id: 4,
        name: 'Custom1',
        selected: true,
        gains: [2, -2, 1, 3, 0, -1],
      );
      final writeFrame = OppoFramer()
          .push(codec.writeCustomEq(Air5Constants.eqActionSave, preset))
          .first;
      expect(writeFrame.cmd, Air5Constants.cmdSaveCustomEq);
      // Convert write payload [action=2, ...] into list payload [count=1, selected=1, ...]
      final listPayload = [0x00, 0x01, 0x01, ...writeFrame.payload.sublist(1)];
      final listFrame = OppoFramer()
          .push(OppoFramer.encode(0x8122, 0, listPayload))
          .first;
      final ev = codec.decode(listFrame) as EqCustomListEvent;
      expect(ev.presets.length, 1);
      expect(ev.presets.first.id, 4);
      expect(ev.presets.first.name, 'Custom1');
      expect(ev.presets.first.gains, [2, -2, 1, 3, 0, -1]);
      expect(ev.presets.first.selected, isTrue);
    });

    test('exact Air 5 gesture option masks match QuickBuds models.json', () {
      // Double tap = 581, Triple tap = 12921, Hold = 8833
      expect(Air5Constants.doubleTapOptions.length, 4);
      expect(Air5Constants.tripleTapOptions.length, 8);
      expect(Air5Constants.holdOptions.length, 4);

      final w = OppoFramer()
          .push(codec.setGestureSingle(const GestureBinding(
            dev: 1,
            button: 1,
            act: Air5Constants.actDoubleTap,
            func: Air5Constants.fnPlayPause,
          )))
          .first;
      expect(w.payload, [0x01, 0x01, 0x01, 0x02, 0x01]);
    });

    test('decodes Air 5 firmware triple CSV filtering zero case version', () {
      final fw = [0x00, 0x04, ...'1,2,1.1.0.52,2,2,1.1.0.52,3,2,0'.codeUnits];
      final frame = OppoFramer().push(OppoFramer.encode(0x8105, 0, fw)).first;
      final ev = codec.decode(frame) as FirmwareEvent;
      expect(ev.version, '1.1.0.52');
      expect(ev.parts['left'], '1.1.0.52');
    });

    test('decodes real Air 5 0x050E lifetime listening minutes', () {
      final raw = [
        0xAA, 0x17, 0x00, 0x00, 0x0E, 0x05, 0x0C, 0x10, 0x00,
        0x03, 0x01, 0x80, 0x0F, 0x00, 0x00, 0x02, 0xE7, 0x0E, 0x00, 0x00,
        0x03, 0x00, 0x00, 0x00, 0x00,
      ];
      final frame = OppoFramer().push(raw).first;
      final ev = codec.decode(frame) as HardwareUsageEvent;
      expect(ev.leftMinutes, 3968);  // 66 h 8 min
      expect(ev.rightMinutes, 3815); // 63 h 35 min
    });

    test('answers buds time request 0x0500', () {
      final req = OppoFramer().push(OppoFramer.encode(0x0500, 0x14, [0, 0, 0, 0])).first;
      final ans = codec.answerFor(req, 0x67001234)!;
      final parsed = OppoFramer().push(ans).first;
      expect(parsed.cmd, 0x8500);
      expect(parsed.seq, 0x14);
      expect(parsed.payload, [0x00, 0x34, 0x12, 0x00, 0x67]);
    });
  });
}
