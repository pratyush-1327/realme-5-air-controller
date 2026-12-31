<div align="center">

<img src="docs/logo.png" width="112" height="112" alt="Air 5 X logo" />

# Air 5 X

Lightweight, 100% offline Flutter companion app built exclusively for the **realme Buds Air 5** (Deepsea Blue) — no realme Link required.

![Platform](https://img.shields.io/badge/platform-Android%209%2B-4C8DF6?style=flat-square)
![Flutter](https://img.shields.io/badge/Flutter-3.38-02569B?style=flat-square)
![Internet](https://img.shields.io/badge/internet%20permission-none-13253E?style=flat-square)
![License](https://img.shields.io/badge/license-MIT-8DB4F0?style=flat-square)

</div>

- **Zero `INTERNET` permission** · Zero analytics · Zero cloud sync · **Zero third-party Dart packages**
- **Verified live on real hardware**: realme Buds Air 5 (Product ID `062414`, Firmware `1.1.0.52`, Deepsea Blue `0x05`)
- Pure-black AMOLED UI (`#000000`) with Deepsea Blue accents (`#8DB4F0` / `#4C8DF6`) and custom studio renders

> Not affiliated with or endorsed by realme. "realme" is a trademark of its respective owner.

---

## Screenshots

<p align="center">
  <img src="docs/screenshots/home.png" width="23%" alt="Home screen" />
  <img src="docs/screenshots/eq.png" width="23%" alt="EQ mode screen" />
  <img src="docs/screenshots/sound-features.png" width="23%" alt="Sound and Features screen" />
  <img src="docs/screenshots/usage-stats.png" width="23%" alt="Usage Stats screen" />
</p>

---

## Features

- **Live Battery & Wear Status**
  - Left, Right, and Charging Case battery bars with charging indicators
  - Real in-ear detection labels (`In ear`, `Out`, `In case`, `Case closed`)
  - Instant `0x0204` unsolicited push sync + `3 s` foreground polling

- **Noise Control**
  - **Noise Cancel**: `Min` (`0x04`), `Moderate` (`0x10`), `Max` (`0x08`), and **`Smart`** (`0x20`, showing the live adaptive sub-level!)
  - **Normal / Off** (`0x01`)
  - **Transparency** (`0x02`) with **Enhance Voice** (`0x09`)
  - **Wind Noise Reduction** (`0x1A`) toggle inside both Noise Cancel and Transparency
  - Helpful prompt when buds refuse an ANC write (`0x0E` — no bud in ear)

- **EQ Mode — Earbuds 6-Band + Phone-Side 10-Band Pro EQ**
  - **Earbuds 6-Band Firmware EQ (`0x010F` / `0x0406` / `0x0122` / `0x0418`)**:
    - Exact built-in presets: **Serenade**, **Original sound**, **Clear Bass**, **Deep Bass**
    - **Interactive smooth blue-gradient curve editor** (`62`, `250`, `1k`, `4k`, `8k`, `16k` Hz, `±6 dB`)
    - Up to **3 custom slots** stored directly on the earbuds + curated Air 5 curves
  - **Phone-Side 10-Band Pro EQ (`DynamicsProcessing`, API 28+)**:
    - `31 Hz–16 kHz` (`±12 dB`, `0.5 dB` steps), preamp + auto-preamp, anti-clip limiter
    - Global / per-session mode, auto-disable on disconnect, and auto-flatten earbuds EQ

- **Sound & Features**
  - **Dynamic Bass** toggle (`0x1D`) + discrete stepped dot slider (`-5` to `+5`, `0x0124` / `0x041B` — single slider, no band byte)
  - **Volume enhancer** (`0x0110` / `0x0407`)
  - **Game mode** (`0x06`)
  - **Earbud fit test** (`0x0405` with live L/R seal results)
  - **Auto play/pause** (`0x04`), **Auto-answer** (`0x08`), and **Find my phone** (`0x26`)

- **Gesture Controls (`0x0108` / `0x0401`)**
  - Separate Left & Right configuration with exact Air 5 actions:
    - **Double tap**: None, Play/Pause, Next track, Voice assistant
    - **Triple tap**: None, Previous track, Next track, Voice assistant, Volume up, Volume down, Switch device, Game mode
    - **Touch & hold**: None, Switch noise control, Voice assistant, Game mode
  - **Shared Noise Control cycle mask** (`0x010C 02 01` / `0x0404 02 01 <mask>`, min 2 of ANC / Off / Transparency)

- **Find Earbuds**
  - **Hardware ring** (`0x0400`) directly on the earbuds
  - **Stereo L/R A2DP audio finder**: Standard Chime & boosted High Pitch (Max), `Ring Both` / `Ring Left` / `Ring Right` with automatic volume restore and 30 s timeout

- **Usage Stats**
  - Reads the earbuds' **real lifetime listening counters (`0x050E`)** for both L and R buds
  - Local-only 7-day bar chart, session list, battery history, and drain-rate estimate (strictly capped in `SharedPreferences`)

- **System Extras & Diagnostics**
  - **2×2 Home-Screen Widget** (Deepsea Blue renders, automatic light/dark theming)
  - **Quick Settings Tile** (cycles ANC → Transparency → Off)
  - Optional `connectedDevice` **foreground status service** & low-battery alerts (20% / 10%)
  - **Device Details** (Model, Firmware, MAC address, Product ID) and collapsible **Diagnostics** (active UUID, raw `0x8100`/`0x010B`, capability matrix, raw hex command sender, live copyable TX/RX trace)

---

## Verified Hardware Protocol Details

Speaks the OPPOv1 / realme `"TL"` protocol over Classic Bluetooth **RFCOMM / SPP** (`00001101-0000-1000-8000-00805F9B34FB` ch 12 tried first, with fallback to `0000079A-…`, `00001107-…`, and direct RFCOMM channels):

```text
frame:   AA <TotalLen LEB128> <Slice> 00 [<Fsn>] <Cmd u16 LE> <Seq u8> <PayLen u16 LE> <Payload>
```

### Key Air 5 Findings Verified on Real Hardware (`FW 1.1.0.52`, ID `062414`)
- **Non-zero `Seq`**: Incrementing non-zero sequence numbers are used for `0x01xx` queries.
- **`0x8100` short `PayLen`**: Air 5 declares `PayLen=5` but sends 7 bytes (`00 BF 0F 5A 00 45 70`); the framer parses `0x8100` to frame end so bits 34 (Custom EQ) and 38 (Dynamic Bass) are preserved.
- **`0x0200` unanswered**: Subscription (`0x0205 [04 01 02 03 04]`) is sent directly without blocking on `0x0200`.
- **Single-slider Dynamic Bass**: `0x0124` → `00 FB 05 <s8>`, `0x041B FB 05 <s8>` (no band byte, unlike T310/T500 Pro).
- **Single-entry gesture writes**: `0x0401 01 <dev> <btn> <act> <fn>`, verified via `0x0108` read-back.
- **Lifetime usage push (`0x050E`)**: `<count> (<part> <minutes u32 LE>)…` returns exact cumulative minutes per earbud.
- **Hardware scope**: Standard realme Buds Air 5 is AAC/SBC only — Dual-Device, Spatial Audio, LDAC/Hi-Res, and Golden Sound (exclusive to Air 5 Pro) are intentionally omitted.

| Command | Reply | Purpose |
|---|---|---|
| `0x0100` | `0x8100` | Handshake / capability bitmap |
| `0x0102 FF FF` | `0x8102` | Vendor ID reset |
| `0x0103` | `0x8103` | Product ID (`062414`) |
| `0x0105` | `0x8105` | Firmware version (`1.1.0.52`) |
| `0x0106` | `0x8106` | Battery (`1`=L, `2`=R, `3`=Case; bit 7 = charging) |
| `0x0108` / `0x0401` | `0x8108` / `0x8401` | Read / set touch gestures |
| `0x0109` | `0x8109` | In-ear wear status |
| `0x010B` | `0x810B` | Colorway ID (`0x05` = Deepsea Blue) |
| `0x010C` / `0x0404` | `0x810C` / `0x8404` | Noise control, Smart level, hold cycle mask |
| `0x010D` / `0x0403` | `0x810D` / `0x8403` | Feature switches (`04`, `06`, `08`, `09`, `1A`, `1D`, `26`) |
| `0x010F` / `0x0406` | `0x810F` / `0x8406` | Read / select built-in EQ preset |
| `0x0110` / `0x0407` | `0x8110` / `0x8407` | Volume enhancer |
| `0x0122` / `0x0418` | `0x8122` / `0x8418` | List / create / save / delete custom 6-band EQ |
| `0x0124` / `0x041B` | `0x8124` / `0x841B` | Dynamic Bass level (`-5..+5`) |
| `0x0400` | `0x8400` | Hardware Find My Earbuds |
| `0x0405` | `0x8405` | Earbud fit test (result via push `0x0204 04`) |
| `0x0204` | — | Unsolicited pushes (battery, wear, ANC, fit test) |
| `0x050E` | — | Hardware lifetime listening time (minutes per bud) |

---

## Project Structure

```text
lib/
├── main.dart                     # App entry point, AMOLED theme, toast host
├── protocol/
│   ├── air5_constants.dart       # Air 5 IDs, presets, gesture masks, bitmap table
│   ├── air5_models.dart          # Immutable state & packet models
│   ├── oppo_framer.dart          # LEB128 framing, slicing & 0x8100 fix
│   └── oppo_codec.dart           # Frame builders & inbound event decoders
├── services/
│   ├── platform_bridges.dart     # MethodChannel/EventChannel wrappers
│   └── usage_logger.dart         # Capped local listening & battery logger
├── state/
│   └── air5_controller.dart      # Connection, polling, write-verify & state
└── ui/
    ├── theme.dart                # Pure-AMOLED Deepsea Blue design tokens
    ├── widgets/common.dart       # Shared cards, switches, battery pills, headers
    └── screens/                  # Home, EQ, Gestures, Find, Sound, Stats, Settings

android/app/src/main/kotlin/dev/air5x/air5_companion/
├── MainActivity.kt               # PlatformChannel wiring & shared state
├── BtBridge.kt                   # Classic RFCOMM/SPP worker + dedicated TX thread
├── ProEqBridge.kt                # Android DynamicsProcessing 10-band DSP
├── FinderBridge.kt               # Stereo A2DP locator chime + volume restore
├── SystemBridge.kt               # SharedPreferences, widget pin, tile, alerts
├── BudsWidgetSmall.kt            # 2×2 Deepsea Blue dark/light widget
├── NoiseTileService.kt           # Quick Settings ANC cycle tile
└── StatusService.kt              # Optional connectedDevice foreground service
```

---

## Build & Run

Requires **Flutter 3.38+** (Dart 3.10+), Android SDK (API 28+ / Android 9+), and OpenJDK 17.

```bash
# Install dependencies (Flutter SDK only — zero third-party packages)
flutter pub get

# Run static analysis & protocol unit tests
flutter analyze
flutter test

# Run directly on a connected Android phone
flutter run

# Build lightweight split-ABI release APK (R8 + resource shrinking)
flutter build apk --release --split-per-abi --target-platform android-arm64
```

### Installing on Your Phone
1. Pair your **realme Buds Air 5** in Android Bluetooth settings.
2. Close **realme Link** (only one RFCOMM control link is allowed at a time).
3. Install the APK and grant **Nearby devices / Bluetooth** permission (plus **Notifications** if using the foreground service or low-battery alerts).

---

## Permissions & Privacy

The merged manifest declares **no `INTERNET` permission** — all communication stays strictly between your phone and your earbuds over local Bluetooth:

- `BLUETOOTH` / `BLUETOOTH_ADMIN` (Android ≤ 11)
- `BLUETOOTH_CONNECT` (Android 12+)
- `FOREGROUND_SERVICE` / `FOREGROUND_SERVICE_CONNECTED_DEVICE` (optional status notification)
- `POST_NOTIFICATIONS` (optional low-battery & status notifications)

See [SECURITY.md](SECURITY.md) for more details.

---

## Credits & License

- Protocol specification & hardware captures from [spizganed/QuickBuds](https://github.com/spizganed/QuickBuds)
- Pure-AMOLED UI architecture & companion features inspired by [ashishsnair/Realme-T310-X](https://github.com/ashishsnair/Realme-T310-X) (MIT)
- Licensed under [MIT](LICENSE)
