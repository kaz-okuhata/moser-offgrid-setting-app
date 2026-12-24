# Off-Grid+ (`offgrid-plus` · `v1.0.1`)

> [!WARNING]
> **Disclaimer (Unofficial Project — Use at Your Own Risk)**
> - This application and repository are **NOT an official product of H. Moser & Cie. or Sequent** and are completely unaffiliated with either company.
> - This project was created **solely for the author's own personal convenience**.
> - The author assumes no responsibility for any watch malfunction, data loss, or damages resulting from the use of this software. **Please use entirely at your own risk.**

> **Language / 言語**: [日本語](./README.md) | **English**
> **App Name**: `Off-Grid+` (Calibre D10 Companion)
> **Structure**: [`web/`](./web) (Web App Edition `v1.0.1`) / [`mobile/`](./mobile) (Flutter iOS & Android Native Edition `v1.0.1`)

<!-- Quick Navigation Menu -->
| Documents | Jump to Section | Code & Releases |
| :--- | :--- | :--- |
| [English README](./README.en.md) · [日本語](./README.md) | [Why I Built It](#why-i-built-off-grid) · [Key Features](#key-features-ios--android--web-parity-v101) | [Web Edition (`web/`)](./web) · [Mobile (`mobile/`)](./mobile) |
| [Support / FAQ](./SUPPORT.md) · [Privacy Policy](./PRIVACY.md) | [Architecture](#system-architecture) · [Getting Started](#getting-started-end-users) | [Diagrams (`docs/`)](./docs) · [Releases (APK)](https://github.com/kaz-okuhata/offgrid-plus/releases) |
| [License (AGPL-3.0)](./LICENSE) | [File Map](#repository-file-map) · [Technical Handoff](#technical-handoff-specification-for-ai-agents--developers) | [Product Page (LP)](https://kaz-okuhata.github.io/offgrid-plus/) · [Issues](https://github.com/kaz-okuhata/offgrid-plus/issues) |

<p align="center">
  <img src="./docs/architecture.svg" alt="Off-Grid+ System Architecture" width="100%" />
</p>

An offline-first **Native iOS & Android App (Flutter)** and **Standalone Web Bluetooth PWA** suite for controlling the **H. Moser & Cie. Streamliner Off-Grid (Calibre D10 / Sequent platform)** directly from your phone or desktop—no official app and no backend required for BLE.

---

## Why I Built Off-Grid+

I wanted the timeless joy of wearing a fine Swiss hybrid timepiece **without giving up the effortless everyday convenience of a smartwatch**—so I built **Off-Grid+** for my own daily life.

- **One-Shot Everyday Timers, Not Just Repeating Wake-Up Alarms**  
  What I actually reach for most on a smartwatch isn't a repeating alarm clock—it's a quick one-off timer: *7 minutes for pasta, 10 minutes before a meeting, 20 minutes for a power nap*. Instead of toggling recurring weekday alarms on and off every time, Off-Grid+ introduces a tactile horological gauge that sets a **true single-shot "+N min" alarm** in one gesture and cleans itself up automatically afterward.
- **Natural Voice & Language Control**  
  Rather than tapping through menus, I wanted to simply speak—*"Set Alarm 2 in 15 minutes"*, *"Weekdays at 7 AM"*, *"Set London as Home"*—and let my watch respond like a quiet personal assistant.
- **Effortless GMT & Precision Sync for Frequent Travelers**  
  Crossing time zones shouldn't feel like a chore. One tap promotes your current city to Home, manages up to 6 GMT cities, and aligns the watch's RTC to the exact whole-second boundary (`±0s`).
- **Truly "Off-Grid" Freedom & Horological Aesthetics**  
  Works completely offline in Airplane Mode with zero dependency on proprietary cloud accounts, supports Bring-Your-Own-Key (BYOK) across the latest AI models stored write-only on-device, and wraps everything in a dark luminous glass & Fumé dial aesthetic worthy of the watch on your wrist.

---

## Key Features (iOS / Android / Web Parity `v1.0.1`)

<p align="center">
  <img src="./docs/ui-overview.svg" alt="Off-Grid+ v1.0.1 UI/UX Design System" width="100%" />
</p>

| Category | Capabilities |
| :--- | :--- |
| **Authentic Off-Grid Dial & 5-Tab UI** | Faithful circular **Off-Grid Fumé dial** (12 o'clock double vertical baton + 12 bold pill indices, calligraphic *Off-Grid+* script, stepped syringe white hands, concentric hub) · 3 Fumé themes (**Funky Blue / Cosmic Green / Fiery Red**) · **Unified Dark Luminous Glass buttons, toggles, and badges** · Dark splash screen · Fixed 5-tab frosted bottom bar (`Quick / AI / Alarms / GMT / Settings`) |
| **Quick Alarm 2 (Horological Gauge)** | Custom 36-tick precision chronograph gauge slider with brushed metallic crown knob & per-step haptics (`1–15m` by 1m, `20–120m` by 5m) · **3-way selector (`Once / Every day / Weekdays`)** · Hardware-verified **`mask=0x00, enabled=1` one-shot alarm + automatic OFF on next reconnect** |
| **AI Tab (Audio-Reactive Voice & Unified Composer)** | **3-layer real-time RMS audio-reactive undulating waveform** + live transcript · ChatGPT/Gemini-style **single morphing action button (Empty→Mic / Listening→Stop / Text→Send)** · Auto-clears on success, keeps text on error · Execution timeline with 1-tap re-run · Automatic offline 6-language regex fallback |
| **BYOK Multi-Provider AI (Mobile)** | Direct device-to-provider HTTPS (no proxy server). Curated dropdowns for **OpenAI** (`GPT-6.3 Astra / 6.2 Sol / 6.1 Terra / 6 Luna`), **Google Gemini** (`4 Carbon / 4 Neon / 3.8 Flash / 3.5 Flash-Lite`), **Anthropic Claude** (`Opus 5.6 / Sonnet 5.6 / Haiku 5.5`), and **Custom**. API keys are stored encrypted in **iOS Keychain / Android Keystore** and **never revealed again (Write-Only)** |
| **Alarms 1 & 2** | 1-tap ON/OFF toggle + bottom sheet editor (`HH:MM`, Sun–Sat / Every day / Weekdays / Weekends, ON/OFF) |
| **GMT / World Time** | All 37 Moser cities supported. Clean View Mode / Edit Mode for Home + GMT 1–5 (up to 6 cities), `↑Home` promotion, and **Set Current City as Home** |
| **Precision RTC Sync & Device Info** | **Whole-second boundary RTC sync (−35ms BLE latency compensation)** for `±0s` accuracy · 24H/12H & Auto DST toggles · Offline confirmation chime (PCM WAV on mobile, Web Audio on Web) · **Watch Device Info card (`0x180A`: Manufacturer / Model / FW / HW / SW)** |
| **Seamless Auto-Connect & 6 Languages** | Triggering any action while disconnected auto-connects and **hydrates battery, watch status, alarms, and device info**. Full **JA / EN / FR / DE / IT / ES** localization with zero system emojis (Option C Custom SVGs) |

---

## System Architecture

```mermaid
flowchart LR
  subgraph Deploy["CI / Hosting & Releases"]
    GH["GitHub Repo\n(main / v1.0.1)"] -->|"push / PR"| CI["GitHub Actions\nci-deploy.yml (Web + Flutter)"]
    GH -->|"tag v*"| REL["GitHub Releases\nrelease.yml (Android .apk)"]
    CI -->|"Wait for CI"| RW["Railway\nweb/serve.mjs (Basic Auth / PUBLIC_MODE)"]
    WAI["OpenAI API\ngpt-6-luna (Web Optional)"]
    RW <-->|"/api/ai-parse"| WAI
  end

  subgraph Mobile["iOS / Android Native (mobile/ · Flutter)"]
    MUI["Off-Grid+ MVVM\nOff-Grid Dial · Horological Gauge · 5 Tabs"]
    MVOICE["Native Voice (moser/voice)\niOS SFSpeech + RMS Wave / Android Intent"]
    MAI["BYOK Multi-AI\nOpenAI / Gemini / Claude / Custom\nWrite-Only Keychain / Keystore"]
    MBLE["MoserBleService\nflutter_blue_plus (100% SwiftPM)"]
    MUI <--> MVOICE
    MUI <--> MAI
    MUI <--> MBLE
  end

  subgraph Web["Web PWA (web/ · Single HTML)"]
    SW["Service Worker\nweb/sw.js (offgrid-web-v1.0.1)"]
    WUI["web/index.html\n5 Tabs · Canvas Wave · Web Audio"]
    SW <--> WUI
  end

  subgraph Watch["H. Moser & Cie. Off-Grid"]
    BLE["Calibre D10 (BLE 5.3)\n9b898526-... · 0x180F · 0x180A"]
  end

  RW -. "HTTPS (1st load)" .-> SW
  MBLE <== "CoreBluetooth / BluetoothGatt" ==> BLE
  WUI <== "Web Bluetooth API (Direct GATT)" ==> BLE
```

---

## Getting Started (End Users)

### Mobile Native Edition (iOS / Android)
- **iOS (Live on App Store)**: **[Download Off-Grid+ on the App Store](https://apps.apple.com/app/id6850928474)** *(or open `mobile/ios/Runner.xcodeproj` in Xcode — 100% Swift Package Manager, zero CocoaPods)*.
- **Android (Beta — untested on physical hardware)**: Download **`offgrid-plus-v1.0.1-android.apk`** from GitHub Releases (`v1.0.1`). *(Verified on physical iOS hardware; Android APK is CI-built community beta.)*

### Web Edition (Self-Hosted / For Developers)
> **Note**: No public hosted Web URL is provided. The Web edition requires self-hosting on your own Node.js environment or Railway (with your own Basic Auth credentials). End users who want an install-and-go experience should use the **iOS / Android Native Edition**.
- **Supported Browsers**: iPhone (**[Bluefy](https://apps.apple.com/app/bluefy-web-ble-browser/id1492822055)**) / Android (**Chrome**) / macOS & Windows (**Chrome / Edge**).

### Recommended Default Flow: Guest Mode (`m1_user_id = 0`)

> [!TIP]
> **Why is Guest Mode (`0`) the recommended default?**
> - Due to iOS and Android app sandboxing, `Off-Grid+` cannot read `m1_user_id` from the official Moser app or intercept its BLE traffic.
> - Because `Off-Grid+` already handles all daily watch operations (Alarms, GMT 6 cities, RTC sync, 24H, Auto DST, Device Info), **unpairing the watch in the official app lets you connect immediately with `m1_user_id = 0` (Guest Mode) with zero ID lookup** (only reconnect to the official app when a firmware update is needed).
> - If a watch is still bound to the official app, `0` returns `0xE1`, and `Off-Grid+` automatically opens a guided sheet explaining both Guest Mode and co-existence setup.

#### First-Time BLE Onboarding, Recovery & Demo Mode (Implemented)

<p align="center">
  <img src="./docs/onboarding-demo-flow.svg" alt="Off-Grid+ Onboarding, BLE Auto-Connect & Demo Mode Flow" width="100%" />
</p>

1. **30-Second Quick Setup Sheet**: Shown once on first launch (and reopenable anytime from Settings → Setup Guide): force-quit official app → Guest Mode `0` works out of the box → tap Find Watch or Try Demo Mode.
2. **Guided Troubleshooting Checklists**: Automatically pops up on Watch Not Found (① force-quit official app, ② press watch pusher once, ③ check Bluetooth) or `0xE1` Auth Mismatch.
3. **`#XXXX` 4-Char Code + Proximity (RSSI) Picker**: Extracts the watch's 4-char MAC suffix (`#XXXX`) from Manufacturer ID `0x61C2` advertising data and sorts multi-watch pickers closest-first.
4. **Remembered Watch Fast Direct Reconnect**: Saves the last connected watch's device ID locally for instant 2nd+ reconnect without waiting for a full scan (resettable anytime via Settings → Switch Watch).
5. **Virtual Watch Demo Mode (App Store Review Ready)**: Launch Demo Mode from the first-launch sheet, Watch Not Found sheet, or Settings (`Try Demo Mode`) to connect to a virtual `Calibre D10 (Demo)` watch and test every feature end-to-end without physical hardware.

#### Co-existing with the Official App (Extracting `m1_user_id`)
- **Method A (iOS `.pklg` Bluetooth log)**:
  1. Install Apple's "Bluetooth for iOS" logging profile and connect once with the official Moser app.
  2. Capture `sysdiagnose`, transfer to Mac, and run:
     ```bash
     python3 -c 'import glob,re,struct; [print(f, struct.unpack(">I", m.group(1))[0]) for f in glob.glob("**/*.pklg", recursive=True) for m in re.finditer(rb"\xbd(.{4})", open(f,"rb").read()) if struct.unpack(">I", m.group(1))[0] < 10_000_000]'
     ```
- **Method B (Android `btsnoop_hci.log`)**:
  - Enable "Bluetooth HCI snoop log" in Developer Options, connect once with the official app, and read the 4-byte Big-Endian integer immediately following `0xBD`.

---

## Railway Deployment (Web Edition) & Security

| Mode | Environment Variables | Static App | `/api/ai-parse` (OpenAI) |
| :--- | :--- | :--- | :--- |
| **Locked (Default)** | None | `503 Service Locked` (Fail-Closed) | Disabled |
| **Private (Recommended)** | `AUTH_USER` + `AUTH_PASS` | Protected via Basic Auth (`401` / `200`) | Enabled if `OPENAI_API_KEY` set |
| **Public Static** | `PUBLIC_MODE=true` | Open (`200`) | **Force-disabled (`501`)** to protect key |

---

## Repository File Map

### Web Edition (`web/`)
| Path | Purpose |
| :--- | :--- |
| `web/index.html` | **Off-Grid+ Web Edition (`v1.0.1`)** — 5-tab UI, authentic Off-Grid SVG dial, horological gauge, Web Speech + Canvas 3-layer waveform, morphing AI composer, `MoserBLE`, 37 cities, 6-language `I18N`, Web Audio chime, `0x180A` device info, offline NL regex parser |
| `web/sw.js` | Offline Service Worker (Network-first + Cache fallback, skips `/api/*`). Always bump `CACHE_NAME` (currently `offgrid-web-v1.0.1`) on updates |
| `web/manifest.json` / `web/icon.svg` | PWA manifest (`Off-Grid+`) & Off-Grid Fumé dial icon |
| `web/serve.mjs` | Zero-dependency Node.js static + optional AI proxy server |
| `web/test.mjs` | Automated Web CI test suite |

### Mobile Native Edition (`mobile/`, Flutter 3.50+ / Dart 3)
| Path | Purpose |
| :--- | :--- |
| `mobile/lib/main.dart` | Entry point (`Off-Grid+`, `tzdata` init, `WatchViewModel`) |
| `mobile/lib/domain/models/moser_protocol.dart` | Pure-Dart BLE packet codecs (`0xBD`, `0xA0`, `0x15`, `0x20`, `0x21`, `0x24`, `0x25`, `0x180A`) + 6-language offline NL parser |
| `mobile/lib/domain/models/watch_models.dart` | `MoserFumeTheme`, `GmtCity` (37 cities), `AlarmItem`, `WatchStatus`, `WatchDeviceInfo`, `NaturalCommand` |
| `mobile/lib/data/services/moser_ble_service.dart` | `flutter_blue_plus` driver (awaits `BluetoothAdapterState.on`, checks `systemDevices`, 3-way scan matching, reconnect char binding guard, whole-second boundary RTC sync, `0x180A` device info reader) |
| `mobile/lib/data/services/ai_watch_parser_service.dart` | BYOK Multi-Provider AI parser (OpenAI / Gemini / Claude / Custom, curated `AiModelOption` dropdowns, omits `temperature`) |
| `mobile/lib/data/services/voice_input_service.dart` | Zero-dependency native voice bridge (`MethodChannel('moser/voice')`, live `onPartial` + `onLevel` RMS callbacks) |
| `mobile/lib/data/services/tip_jar_service.dart` | Zero-dependency iOS StoreKit 2 consumable Tip Jar bridge (`MethodChannel('offgrid/tipjar')`, USD `$2.99` / `$7.99` / `$14.99`) |
| `mobile/lib/data/services/local_prefs_service.dart` | `SharedPreferences` + `flutter_secure_storage: ^11.2.0` (Keychain/Keystore encrypted API key storage) |
| `mobile/lib/ui/features/home/view_models/watch_view_model.dart` | Full state management (auto-connect full hydration, optimistic toggle with error rollback, expired one-shot Alarm 2 auto-OFF, voice & AI history) |
| `mobile/lib/ui/features/home/views/home_screen.dart` | 5-tab UI (custom dark-glass Moser toggle, locked view/edit API key & `m1_user_id`, instant zero-ghosting tab switch) |
| `mobile/lib/ui/features/home/views/widgets/tip_jar_card.dart` / `device_info_card.dart` | Modular Settings cards (StoreKit 2 Tip Jar hidden when offline/unavailable, BLE `0x180A` Device Info card) |
| `mobile/lib/ui/core/fume_dial.dart` | Authentic Off-Grid `CustomPainter` dial (12 pill batons, double 12, script logo, stepped syringe hands, concentric hub) |
| `mobile/lib/ui/core/horological_slider.dart` | 36-tick horological precision gauge slider (metallic crown knob + haptics) |
| `mobile/lib/ui/core/voice_wave.dart` | 60fps real-time RMS audio-reactive 3-layer undulating waveform visualizer |
| `mobile/lib/ui/core/chime_player.dart` | Offline 16-bit PCM WAV two-tone chime (`C6 → G6`, `audioplayers` + iOS `playback / mixWithOthers`) |
| `mobile/lib/ui/core/i18n.dart` / `moser_icons.dart` / `theme.dart` | 6-language strings, Option C Custom SVGs, 3 Fumé themes |
| `mobile/ios/Runner/AppDelegate.swift` | iOS `SFSpeechRecognizer` + `AVAudioEngine` live RMS metering & StoreKit 2 consumable Tip Jar (`offgrid/tipjar`) native bridge |
| `mobile/ios/Runner/OffGridTipJar.storekit` | Xcode local StoreKit 2 test configuration (USD `$2.99` / `$7.99` / `$14.99`) |
| `mobile/android/app/src/main/kotlin/.../MainActivity.kt` | Android `RecognizerIntent` implementation of `moser/voice` |
| `mobile/test/widget_test.dart` | Protocol, BYOK AI, 6-language, `#XXXX` extraction, Demo Mode, and UI toggle regression tests (10 tests) |
| `mobile/ios/Flutter/Debug.xcconfig` / `Release.xcconfig` | `TARGETED_DEVICE_FAMILY = 1`, default Bundle ID, and optional `#include? "LocalSigning.xcconfig"` (keeps personal signing cleanly gitignored) |
| `mobile/ios/Runner/PrivacyInfo.xcprivacy` | iOS 17+ Privacy Manifest (zero tracking/collection, `UserDefaults` `CA92.1`, bundled into `Runner.app` via `project.pbxproj`) |
| `mobile/ios/Runner/{en,ja,fr,de,it,es}.lproj/InfoPlist.strings` | Localized iOS Bluetooth / Microphone / Speech Recognition permission prompts (6 languages, bundled into `Runner.app` via `PBXVariantGroup`) |
| `PRIVACY.md` / `SUPPORT.md` | Bilingual (EN/JA) Privacy Policy & Support Guide ready for App Store Connect Privacy Policy / Support URLs |

### CI & Documentation
| Path | Purpose |
| :--- | :--- |
| `.github/workflows/ci-deploy.yml` | Runs Web tests, Flutter analyze/test, and Android/iOS compile verification on push/PR (`permissions: contents: read`) |
| `.github/workflows/release.yml` | Builds and attaches Android `.apk` (`offgrid-plus-v*-android.apk`) to GitHub Releases on `v*` tag push |
| `.github/workflows/auto-close-prs.yml` / `.github/PULL_REQUEST_TEMPLATE.md` | Auto-closes external PRs (excluding owner & `dependabot[bot]`) with a polite redirect to Issues |
| `.github/dependabot.yml` / `.github/FUNDING.yml` | Weekly dependency security updates (`github-actions` / `pub`) and GitHub Sponsors config |
| `SECURITY.md` | Vulnerability disclosure policy and security design summary |
| `docs/index.html` / `docs/demo.mp4` / `docs/og-card.png` / `docs/icon.svg` | Bilingual luxury marketing LP (JSON-LD, `robots.txt`, `sitemap.xml`, 18s product video, 5-screenshot gallery) |
| `docs/appstore-screenshots/01..05.png` / `docs/APP_STORE_LAUNCH_KIT.md` | 5 App Store Connect 6.9" PNG screenshots (1320×2868) + submission copy & launch templates |
| `docs/architecture.svg` / `docs/ui-overview.svg` / `docs/onboarding-demo-flow.svg` | Latest `Off-Grid+ v1.0.1` architecture, UI/UX design system, and BLE onboarding/Demo Mode flow diagrams (English) |

> **Strict Privacy Rule**: Local files (`config.json`, `ble_scan.json`, `gatt_dump.json`, `*.py`, **`mobile/ios/Flutter/LocalSigning.xcconfig`**) are `.gitignore`d. **NEVER commit personal `m1_user_id`, watch MAC/suffix, personal Railway URL, or personal Apple Team ID / Bundle ID** (always put iOS local signing in `LocalSigning.xcconfig`, never in `project.pbxproj`).

---

## Technical Handoff Specification (For AI Agents & Developers)

### 1. GATT Service & Characteristic Map

- **Primary Custom Service**: `9b898526-b17d-4048-96d8-a84da9733dd1`
- **Battery Service**: `0000180f-0000-1000-8000-00805f9b34fb` (Char `00002a19-...`, 1B `uint8` 0..100%)
- **Device Information Service (Read-Only)**: `0000180a-0000-1000-8000-00805f9b34fb` (`2a29` Manufacturer / `2a24` Model / `2a26` FW / `2a27` HW / `2a28` SW)
- **OTA Service (NEVER WRITE)**: `00002760-08c2-11e1-9073-0e8ac72e1001` (Ambiq firmware OTA — brick risk)

| Characteristic | Role | Protocol |
| :--- | :--- | :--- |
| `...a1fd40bcecda` (`ecda`) | **Auth Handshake** | Enable Notify → Write **5B** `[0xBD, u32_be(m1_user_id)]` (`0xFFFFFFFE` for guest). Notify `0xAA` = OK, `0xE1` = Mismatch, `0xF0` = Pair req. |
| `...a1fd40bcecd9` (`ecd9`) | **Alarms 1 & 2** | **Read**: Write `[0xA0]` → Read **12B** (2 × 6B: `[index, hour, minute, repeat_mask, enabled, 0x00]`).<br>**Write**: Enable Notify → Write **5B** `[index, hour, minute, repeat_mask, enabled]` → Notify `0xAA`. |
| `...a1fd40bcecd8` (`ecd8`) | **GMT Cities (up to 6)** | **Read**: Write `[0x05]` → Read `[0x15, ts(4B BE), c0(Home), c1..c5]` (`0xFF` = empty).<br>**Write**: Write **11B** `[0x15, unix_ts(4B BE), c0..c5]`. |
| `...a1fd40bcecd5` (`ecd5`) | **RTC / 24H / DST** | **RTC Sync**: Write **6B** `[y-2000, m, d, utcH, utcM, utcS]` (aligned to whole-second boundary −35ms).<br>**24H**: `[0x24, 0/1]`. **Auto DST**: `[0x25, 0/1]` (wait 220ms before reading `0x21`). |
| `...a1fd40bcecdd` (`ecdd`) | **Status & Settings** | **0x20**: `bytes[2..7]` = UTC RTC `[y-2000, m, d, H, M, S]`.<br>**0x21**: `byte[8]`=24H, `byte[9]`=DST, **`byte[17]`=Active City Index**. |

### 2. Critical Hardware-Verified Invariants & Pitfalls

1. **4-Digit Watch Code Not Needed**: The official app's 4-digit code is just the watch BLE MAC suffix for background scan filtering. The watch hardware only authenticates `m1_user_id` over `...ecda`.
2. **Hardware-Verified One-Shot Alarm (`Once`)**: Live testing confirmed **`[index, hour, minute, 0x00, 1]` (`mask=0x00, enabled=1`) is accepted (`0xAA`) AND rings once** at the scheduled time. Because `enabled` remains `1` after ringing, both Web and Mobile store expiry metadata locally and automatically turn Alarm 2 OFF on next reconnect after expiration.
3. **Whole-Second Boundary RTC Sync (`±0s`)**: Because the watch RTC write packet has 1-second resolution (truncates ms), wait until `nextWholeSecond - 35ms` before writing `nextWholeSecond`. Measure `rtcDriftSec` immediately when `0x20` read returns (integer-second delta), never after `0x21`/`0x05` reads.
4. **Active City vs. Home City**: Relative alarms (`+N min`) must always compute target time using `0x21 byte[17]` (active displayed city) + watch UTC RTC.
5. **Flutter 3.50+ & iOS SPM Rules**:
   - **100% Swift Package Manager (0 CocoaPods)**: Keep `flutter_secure_storage: ^11.2.0` and native `moser/voice`. Do not add CocoaPods-only plugins.
   - Use `package:material_ui/material_ui.dart` (Flutter 3.50+).
   - Dispatch all `SFSpeechRecognizer` callbacks and `Timer` on `DispatchQueue.main.async`.
   - Always check characteristic bindings in `connectAndAuth` even when `device.isConnected` is already true (`systemDevices`).
   - **UI/UX, Security & App Store Review Invariants**: Keep the dial calligraphic logo as **`Off-Grid+`** and header as **`OFF-GRID+ / Calibre D10 Companion`** (IP-safe, no third-party brand names in UI strings); keep all buttons, toggles, badges, and waves unified to the **Dark Luminous Glass + Active Fumé Theme** design language; avoid `AnimatedSwitcher` on tab switches; keep API keys write-only in Keychain (`first_unlock_this_device`) / Keystore, enforce `https://` on Custom AI endpoints (except `localhost`/`127.0.0.1`), enforce Android `allowBackup="false"` & `usesCleartextTraffic="false"`, and keep `m1_user_id` behind View/Edit mode; keep BLE `0x180A` `Serial` (`0x2A25`) hidden in Watch Device Info; hide Tip Jar card when offline or StoreKit products are unavailable; maintain `PrivacyInfo.xcprivacy` & 6-language `InfoPlist.strings` bundled in `Runner.app`, `ITSAppUsesNonExemptEncryption = false`, `TARGETED_DEVICE_FAMILY = 1` (iPhone-only), Portrait-only orientation, `LocalSigning.xcconfig` separation, `PRIVACY.md`, `SUPPORT.md`, `SECURITY.md`, dark `LaunchScreen`, virtual watch **Demo Mode**, and BLE `connectionState` auto-disconnect; bump `web/sw.js` `CACHE_NAME` whenever `web/index.html` changes.

---

## Local Development & Verification

```bash
# Web Edition
node --check web/serve.mjs && node --check web/sw.js && node --check web/test.mjs && npm test
PORT=8765 AUTH_USER=dev AUTH_PASS=devpass npm start

# Mobile Native Edition (Flutter)
cd mobile && flutter pub get && flutter analyze && flutter test
flutter build apk --release

# iOS Release build & USB install (after configuring local Apple Team in Xcode)
cd mobile/ios
xcodebuild -project Runner.xcodeproj -scheme Runner -configuration Release \
  -destination "id=<YOUR_IPHONE_UDID>" -allowProvisioningUpdates build
xcrun devicectl device install app --device <YOUR_IPHONE_UDID> \
  "$(find ~/Library/Developer/Xcode/DerivedData/Runner-*/Build/Products/Release-iphoneos/Runner.app -maxdepth 0 | head -n 1)"
```

---

## Donationware & In-App Tip Jar (USD)

Off-Grid+ is **100% free, ad-free, and subscription-free** donationware:

- **iOS In-App Tip Jar (Apple StoreKit 2 Consumable IAP)**: Located subtly at the bottom of Settings (zero external payment links inside the app, 100% compliant with App Store Guideline 3.1.1). Register these 3 Consumable Product IDs in App Store Connect (USD base pricing):
  - `offgrid_tip_coffee` — `$2.99 USD` (Coffee)
  - `offgrid_tip_lunch` — `$7.99 USD` (Lunch)
  - `offgrid_tip_patron` — `$14.99 USD` (Watchmaker Patron)
- **GitHub & Landing Page**: Configured via [`.github/FUNDING.yml`](./.github/FUNDING.yml) and [docs/index.html](./docs/index.html) for GitHub Sponsors (and optional Buy Me a Coffee / Ko-fi).

---

## Support, Privacy Policy & License

- **Support Page**: [SUPPORT.md](./SUPPORT.md) (ready to use directly as the App Store Connect Support URL)
- **Privacy Policy**: [PRIVACY.md](./PRIVACY.md) (ready to use directly as the App Store Connect Privacy Policy URL; includes iOS `PrivacyInfo.xcprivacy` and `ITSAppUsesNonExemptEncryption = NO`)
- **License**: [AGPL-3.0 License](./LICENSE) — Free for personal and open-source use, provided **AS IS** without warranty. **Commercial Licensing / Watchmakers & Partners**: Dual commercial licensing and custom horological BLE companion integration are available upon inquiry via [GitHub](https://github.com/kaz-okuhata).
