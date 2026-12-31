/// Verified constants for realme Buds Air 5 (models.json `062012`,
/// hardware-reported ID `062414`, FW `1.1.0.52`).
/// Derived from spizganed/QuickBuds (`core/src/msg.rs`, `core/src/cmd.rs`,
/// `docs/OPPO-PROTOCOL.md`) and real realme Link screenshots.
class Air5Constants {
  Air5Constants._();

  static const String modelName = 'realme Buds Air 5';
  static const List<String> knownProductIds = ['062012', '062414'];

  // RFCOMM UUID priority (QuickBuds OPPO-PROTOCOL §1)
  static const String uuidVendorPrimary = '0000079A-D102-11E1-9B23-00025B00A5A5';
  static const String uuidVendorSecondary = '00001107-D102-11E1-9B23-00025B00A5A5';
  static const String uuidSpp = '00001101-0000-1000-8000-00805F9B34FB';

  // Fixed sequences
  static const int seqStatus = 0x00;
  static const int seqBattery = 0xF0;
  static const int seqWearing = 0xF2;

  // Frame sync
  static const int syncByte = 0xAA;

  // Query commands (0x01xx)
  static const int cmdHandshake = 0x0100;
  static const int cmdProductId = 0x0103;
  static const int cmdFirmware = 0x0105;
  static const int cmdBattery = 0x0106;
  static const int cmdGestures = 0x0108;
  static const int cmdWearing = 0x0109;
  static const int cmdColorId = 0x010B;
  static const int cmdAnc = 0x010C;
  static const int cmdFeatures = 0x010D;
  static const int cmdEqCurrent = 0x010F;
  static const int cmdVolumeEnhancer = 0x0110;
  static const int cmdEqCustomList = 0x0122;
  static const int cmdBassLevel = 0x0124;

  // Event / push commands (0x02xx)
  static const int cmdBroadcastCodes = 0x0200;
  static const int cmdRegisterOne = 0x0201;
  static const int cmdPush = 0x0204;
  static const int cmdRegisterNotify = 0x0205;

  // Write commands (0x04xx)
  static const int cmdFindBuds = 0x0400;
  static const int cmdSetGesture = 0x0401;
  static const int cmdSetFeature = 0x0403;
  static const int cmdSetAnc = 0x0404;
  static const int cmdFitTest = 0x0405;
  static const int cmdSelectEq = 0x0406;
  static const int cmdSetVolumeEnhancer = 0x0407;
  static const int cmdSaveCustomEq = 0x0418;
  static const int cmdSetBassLevel = 0x041B;

  // Device requests & pushes (0x05xx)
  static const int cmdReqTime = 0x0500;
  static const int cmdReqFindPhone = 0x0502;
  static const int cmdFeaturePush = 0x0503;
  static const int cmdEqChangedPush = 0x0504;
  static const int cmdEqCustomPush = 0x0506;
  static const int cmdBassPush = 0x0508;

  // Feature switch IDs (0x010D / 0x0403)
  static const int featWearDetect = 0x04;     // Auto play/pause
  static const int featReserved05 = 0x05;     // Always queried first, ignored
  static const int featGameMode = 0x06;       // Low latency / Game mode
  static const int featAutoAnswer = 0x08;     // Write-only on realme Link
  static const int featVoiceBoost = 0x09;     // Enhance voice (Transparency)
  static const int featWindNoise = 0x1A;      // Wind noise reduction
  static const int featDynamicBass = 0x1D;    // Dynamic bass toggle
  static const int featFindPhone = 0x26;      // Find my phone gesture toggle

  /// Exact feature IDs asked on realme Buds Air 5 (models.json + ask_ids).
  static const List<int> statusQueryIds = [
    featWearDetect,
    featReserved05,
    featGameMode,
    featVoiceBoost,
    featWindNoise,
    featDynamicBass,
    featFindPhone,
  ];

  /// Event subscription IDs sent via 0x0205 (battery, wear, ANC, fit test).
  static const List<int> notifyIds = [0x01, 0x02, 0x03, 0x04];

  // ANC SET/REPORT bits (identical on realme models)
  static const int ancBitOff = 0x01;          // slot 0
  static const int ancBitTransparency = 0x02; // slot 1
  static const int ancBitLight = 0x04;        // slot 2 (Min)
  static const int ancBitDeep = 0x08;         // slot 3 (Max / plain ANC)
  static const int ancBitModerate = 0x10;     // slot 4 (Moderate)
  static const int ancBitSmart = 0x20;        // slot 5 (Smart)

  // Hold cycle kind (shared across both buds on Air 5)
  static const int holdTypeShared = 0x01;

  // Custom EQ (confirmed Air 5 capture 2026-12-22 & user screenshot)
  static const int eqActionCreate = 0x01;
  static const int eqActionSave = 0x02;
  static const int eqActionDelete = 0x03;
  static const int eqMinDb = -6;
  static const int eqMaxDb = 6;
  static const int eqMaxCustomSlots = 3;
  static const List<int> eqBandsHz = [62, 250, 1000, 4000, 8000, 16000];
  static const List<String> eqBandLabels = ['62', '250', '1k', '4k', '8k', '16k'];

  // Dynamic Bass (confirmed Air 5 capture: single slider -5..+5, NO band byte)
  static const int bassMin = -5;
  static const int bassMax = 5;

  // Button groups
  static const int buttonPrimary = 0x01;

  // Gesture actions (`act` byte in 0x0108 / 0x0401)
  static const int actDoubleTap = 0x02;
  static const int actTripleTap = 0x03;
  static const int actHold = 0x04;

  // Gesture functions (`fn` byte)
  static const int fnNone = 0x00;
  static const int fnPlayPause = 0x01;
  static const int fnVoiceAssistant = 0x03;
  static const int fnPrevTrack = 0x05;
  static const int fnNextTrack = 0x06;
  static const int fnAncCycle = 0x08;
  static const int fnVolumeUp = 0x0B;
  static const int fnVolumeDown = 0x0C;
  static const int fnSwitchDevice = 0x0D;
  static const int fnGameMode = 0x11;

  /// Exact built-in EQ presets in realme Link screenshot order (`models.json` `062012`).
  static const List<BuiltInEqPreset> builtInEqPresets = [
    BuiltInEqPreset(
      id: 2,
      name: 'Serenade',
      tag: 'Vocals',
      desc: 'Brings vocals, acoustic strings, and dialogue forward with clarity.',
    ),
    BuiltInEqPreset(
      id: 0,
      name: 'Original sound',
      tag: 'Balanced',
      desc: 'Natural, flat reference tuning — best baseline with Phone Pro EQ.',
    ),
    BuiltInEqPreset(
      id: 3,
      name: 'Clear Bass',
      tag: 'Punchy',
      desc: 'Tighter, cleaner low-end punch with less midrange warmth.',
    ),
    BuiltInEqPreset(
      id: 1,
      name: 'Deep Bass',
      tag: 'Warm',
      desc: 'Fuller sub-bass rumble and warmth for pop, EDM, and workouts.',
    ),
  ];

  /// Curated 6-band community curves for the 12.4 mm Air 5 driver.
  static const List<CommunityEqCurve> communityEqCurves = [
    CommunityEqCurve(
      name: 'Air 5 Balanced',
      tag: 'Recommended',
      desc: 'Tightens upper-bass bloat while lifting vocal clarity and treble air.',
      gains: [2, -2, 1, 2, 1, 2],
    ),
    CommunityEqCurve(
      name: 'Vocal Detail',
      tag: 'Vocals',
      desc: 'Crisp lyrics and podcast presence with gentle low-end support.',
      gains: [0, -1, 2, 3, 2, 1],
    ),
    CommunityEqCurve(
      name: 'Deep Clean',
      tag: 'Bass',
      desc: 'Heavy sub-bass extension with 250 Hz trimmed so mids stay clean.',
      gains: [5, -2, 0, 1, 2, 2],
    ),
    CommunityEqCurve(
      name: 'Rock & Live',
      tag: 'Energetic',
      desc: 'Punchy kick drums, forward guitars, and sparkling cymbals.',
      gains: [3, -1, 1, 3, 2, 2],
    ),
    CommunityEqCurve(
      name: 'Late Night',
      tag: 'Smooth',
      desc: 'Softens sharp highs for comfortable, fatigue-free long sessions.',
      gains: [2, 0, 1, 0, -1, -2],
    ),
  ];

  /// Double-tap options (`options = 581`: 512 | 64 | 4 | 1).
  static const List<GestureOption> doubleTapOptions = [
    GestureOption(fnNone, 'None'),
    GestureOption(fnPlayPause, 'Play/Pause'),
    GestureOption(fnNextTrack, 'Next track'),
    GestureOption(fnVoiceAssistant, 'Voice assistant'),
  ];

  /// Triple-tap options (`options = 12921`: 8192 | 4096 | 512 | 64 | 32 | 16 | 8 | 1).
  static const List<GestureOption> tripleTapOptions = [
    GestureOption(fnNone, 'None'),
    GestureOption(fnPrevTrack, 'Previous track'),
    GestureOption(fnNextTrack, 'Next track'),
    GestureOption(fnVoiceAssistant, 'Voice assistant'),
    GestureOption(fnVolumeUp, 'Volume up'),
    GestureOption(fnVolumeDown, 'Volume down'),
    GestureOption(fnSwitchDevice, 'Switch device'),
    GestureOption(fnGameMode, 'Game mode'),
  ];

  /// Touch & hold options (`holdMask = 8833`: 8192 | 512 | 128 | 1).
  static const List<GestureOption> holdOptions = [
    GestureOption(fnNone, 'None'),
    GestureOption(fnAncCycle, 'Switch noise control'),
    GestureOption(fnVoiceAssistant, 'Voice assistant'),
    GestureOption(fnGameMode, 'Game mode'),
  ];

  /// Always-enabled commands per OPPO-PROTOCOL §5.
  static const List<int> alwaysAllowedCommands = [
    0x0100, 0x0101, 0x0102, 0x0103, 0x0104, 0x0106,
    0x010B, 0x010D, 0x0F00, 0x0F03, 0x0F04,
  ];

  /// Command bitmap table (bits 0..68) from QuickBuds `core/src/msg.rs`.
  static const List<List<int>> bitmapBits = [
    [0x0105], [0x0106], [0x0107], [0x0108, 0x0401, 0x0416], [0x0109],
    [0x0400], [0x0402], [0x0403], [0x010C, 0x0404], [0x0405],
    [0x0406, 0x010F], [0x0407, 0x0110], [], [0x0408], [0x0409],
    [], [], [0x0114], [], [0x040E, 0x040D, 0x0115, 0x0116],
    [0x040F], [0x0410, 0x0119], [0x0205], [0x0F00], [],
    [0x0118, 0x0411], [0x011A, 0x0412], [0x011C, 0x0413], [], [0x0112, 0x040B],
    [0x011E, 0x011F, 0x0415], [0x040D], [], [0x0121, 0x0417], [0x0122, 0x0418],
    [0x0419], [0x011D, 0x0414], [0x0123, 0x041A], [0x0124, 0x041B],
    [0x0125, 0x041C, 0x0127, 0x041D, 0x041F],
    [0x0421, 0x0023, 0x0024, 0x0022, 0x0126, 0x0129],
    [0xEF01], [0xEF02], [0xEF03, 0x041E], [0x0420],
    [0x001C], [], [0x0422, 0x012A], [0xEF04], [0x0423, 0x012B],
    [], [0x0424], [0xEF06], [], [0x012C],
    [0x0425, 0x012E, 0x0426], [0x012F], [0x0427, 0x0130], [0x0131, 0x0428],
    [0x0429, 0x0132], [0x0014], [0x042D, 0x0133], [0x042E], [0xEF07],
    [0xEF08, 0x0136, 0x0433], [0xEF09], [0x0431, 0x0134],
    [0x0432, 0x0135, 0x0435], [0x0117],
  ];

  static String gestureFnLabel(int fn) {
    for (final opt in [
      ...doubleTapOptions,
      ...tripleTapOptions,
      ...holdOptions,
    ]) {
      if (opt.fn == fn) return opt.label;
    }
    return 'Fn 0x${fn.toRadixString(16).toUpperCase().padLeft(2, '0')}';
  }
}

class BuiltInEqPreset {
  final int id;
  final String name;
  final String tag;
  final String desc;
  const BuiltInEqPreset({
    required this.id,
    required this.name,
    required this.tag,
    required this.desc,
  });
}

class CommunityEqCurve {
  final String name;
  final String tag;
  final String desc;
  final List<int> gains;
  const CommunityEqCurve({
    required this.name,
    required this.tag,
    required this.desc,
    required this.gains,
  });
}

class GestureOption {
  final int fn;
  final String label;
  const GestureOption(this.fn, this.label);
}
