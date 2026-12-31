# Privacy & Security

- **100% offline**: `Air 5 X` declares no `INTERNET` permission in `AndroidManifest.xml`.
- **No tracking**: Zero analytics, crash reporting, cloud sync, or third-party Dart dependencies.
- **Local storage only**: Preferences, EQ settings, and capped listening history live solely in app-private Android `SharedPreferences`.
- **Bluetooth safety**: Only connects to paired devices over classic Bluetooth RFCOMM/SPP. The stereo A2DP Finder refuses to play when Bluetooth audio is disconnected so it never blasts phone speakers, and automatically restores media volume after stop or a 30-second timeout.
