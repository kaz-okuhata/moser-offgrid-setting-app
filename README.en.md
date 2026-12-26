# Off-Grid+ (`offgrid-plus` · `v1.1.1`)

> [!WARNING]
> **Disclaimer (Unofficial Project — Use at Your Own Risk)**
> - This application and repository are **NOT an official product of H. Moser & Cie. or Sequent** and are completely unaffiliated with either company.
> - This project was created **solely for the author's own personal convenience**.
> - The author assumes no responsibility for any watch malfunction, data loss, or damages resulting from the use of this software. **Please use entirely at your own risk.**

> **Language / 言語**: [日本語](./README.md) | **English**
> **App Name**: `Off-Grid+` (Calibre D10 Companion)
> **Structure**: [`web/`](./web) (Web App Edition `v1.1.0`) / [`mobile/`](./mobile) (Flutter iOS & Android Native Edition `v1.1.1+1`)
> **App Store**: **[Download Off-Grid+ on the App Store](https://apps.apple.com/app/id6850928474)** (`main` = live release `v1.1.0` · this branch = upcoming `v1.1.1+1`)

<!-- Quick Navigation Menu -->
| Documents | Jump to Section | Code & Releases |
| :--- | :--- | :--- |
| [English README](./README.en.md) · [日本語](./README.md) | [What's New in v1.1.1](#whats-new-in-v111--effortless-connection-travel-awareness--chronometer-telemetry) · [v1.1.0 Highlights](#whats-new-in-v110--your-timepiece-across-all-of-iphone) | [Product Page & 26s Demo (LP)](https://kaz-okuhata.github.io/offgrid-plus/) · [App Store](https://apps.apple.com/app/id6850928474) |
| [Support / FAQ](./SUPPORT.md) · [Privacy Policy](./PRIVACY.md) | [On-Device Voice Guide](#on-device-natural-language-guide-zero-ai-key--100-offline) · [Getting Started](#getting-started-end-users) | [Web Edition (`web/`)](./web) · [Mobile (`mobile/`)](./mobile) |
| [License (AGPL-3.0)](./LICENSE) | [Architecture](#system-architecture) · [File Map](#repository-file-map) · [Technical Handoff](#technical-handoff-specification-for-ai-agents--developers) | [Diagrams (`docs/`)](./docs) · [Releases (APK)](https://github.com/kaz-okuhata/offgrid-plus/releases) |

<p align="center">
  <img src="./docs/v1.1-widget-live-activity.svg" alt="Off-Grid+ v1.1.0 — Dynamic Island, Linear Power Reserve Live Activity, Home & Lock Widgets, Solar Horizon & Voice-First" width="100%" />
</p>

<p align="center">
  <a href="https://apps.apple.com/app/id6850928474"><strong> Download on the App Store</strong></a>
  &nbsp;·&nbsp;
  <a href="https://kaz-okuhata.github.io/offgrid-plus/"><strong>Explore Landing Page &amp; 26s Demo Video</strong></a>
  &nbsp;·&nbsp;
  <a href="https://github.com/kaz-okuhata/offgrid-plus/releases/latest"><strong>Android APK</strong></a>
</p>

An offline-first **Native iOS & Android App (Flutter)** and **Self-Hosted Web Bluetooth PWA** suite for controlling the **H. Moser & Cie. Streamliner Off-Grid (Calibre D10 / Sequent platform)** directly from your phone or desktop—no official app and no backend required for BLE.

---

## What's New in `v1.1.1` — Effortless Connection, Travel Awareness & Chronometer Telemetry

<p align="center">
  <img src="./docs/v1.1.1-smart-companion.svg" alt="Off-Grid+ v1.1.1 — Silent Auto-Connect, Flight Arrival & Timezone Auto-Suggest, Chronometer Precision & Power Reserve Telemetry" width="100%" />
</p>

> **Invisible convenience meets Swiss Observatory precision—without sacrificing battery life or privacy.**  
> `v1.1.1+1` refines the three everyday moments of owning a Streamliner Off-Grid: opening the app, landing in a new time zone, and monitoring your timepiece's long-term accuracy and power reserve.

| | Highlight | Experience |
| :--- | :--- | :--- |
| **01** | **Silent Auto-Connect on Launch (Battery-First BLE)** | Opening or resuming Off-Grid+ immediately reconnects to your last watch via direct GATT handshake—skipping full BLE scans (enabled by default). When idle, the watch disconnects naturally to preserve battery, and if the watch is out of range, Off-Grid+ falls back silently with zero intrusive error dialogs. |
| **02** | **Flight Arrival Timezone Auto-Suggest & Landing Alert** | Whenever the phone's OS timezone differs from the watch's Home city, a luminous Fumé travel banner appears above the Hero card across all tabs for a **1-tap Home city switch + GMT/RTC sync** (zero location permissions). Turn on the optional **Timezone Change Alert** (default OFF) to receive a 6-language local notification after landing, even when the app is closed. iOS wakes from cell-tower handovers (`SignificantLocationChanges`) with zero continuous GPS. Android listens for the OS timezone change and does not use location. Coordinates are not stored. |
| **03** | **Chronometer Precision & Power Reserve Log** | Automatically logs RTC drift and battery percentage locally on every connect and RTC sync (up to 90 samples, 100% on-device). A bespoke Swiss Observatory instrument card in Settings displays **latest drift, average accuracy, daily rate (`s/d`), and estimated remaining battery days** alongside two zero-dependency `CustomPainter` sparklines. |
| **04** | **GMT Day/Night & 3D Celestial Watch Passport** | Upgrades every GMT city row with **offline NOAA sunrise/sunset day-night icons + local business-hours (9:00–18:00) dot**. Automatically chronicles every Home city transition with great-circle flight distance (**`km` / `mi` toggle**, 2,000-trip / 50-year archive) on an interactive **3D Antique Celestial Globe** (pinch zoom, soft twilight penumbra, seasonal constellation, live miniature dial paired with today's Antique Moon Face, and `Fumé` / `Noir` finishes) exported at your exact 3D angle via native iOS Share Sheet. |

<p align="center">
  <img src="./docs/v1.1.1-watch-passport.svg?v=3" alt="Off-Grid+ v1.1.1 Watch Passport — Interactive 3D Celestial Globe, Antique Moon Face, Fumé & Noir Annual Journey Cards, GMT Day/Night" width="100%" />
</p>

> **A timeless travel archive crafted for owners of the 2,000-piece limited Streamliner Off-Grid (1,000 Blue PVD · 1,000 Black PVD).**  
> Zero satellite tiles, zero maps watermarks, 100% offline. Spin and pinch-zoom a pitch-obsidian & smoked-pewter 3D globe wrapped in a soft atmospheric twilight shadow, elevated spherical flight arcs, and your current seasonal constellation—crowned by a live miniature dial paired symmetrically with today's Antique Moon Face, plus each past trip's exact historical moon phase.

### Platform Version & Feature Parity Matrix (iOS / Android / Web)

iOS and Android share the exact same Flutter codebase (`v1.1.1+1`), delivering **100% in-app feature parity**. Only OS-native system surfaces (Live Activity, WidgetKit, and background notification triggers) differ by platform:

| Feature Area | iOS (`v1.1.1+1`) | Android (`v1.1.1+1`) | Web (`v1.1.0`) | Platform Notes |
| :--- | :---: | :---: | :---: | :--- |
| **BLE Handshake & Silent Auto-Connect** | ✅ | ✅ | ✅ *(manual)* | Direct launch/resume reconnect on both mobile OSes; Android adds post-disconnect BLE settle delay |
| **Quick Alarm 2 (One-Shot ±30s Rounding)** | ✅ | ✅ | ✅ | 36-tick horological gauge + auto-OFF on next reconnect |
| **Quick Alarm Phone Notification (Opt-In)** | ✅ | ✅ | — | iOS: `UNUserNotificationCenter` · Android: `AlarmManager` exact alarm (`QuickAlarmNotify.kt`) |
| **On-Device 6-Language Voice & BYOK AI** | ✅ | ✅ | ✅ *(text)* | iOS: `SFSpeechRecognizer` · Android: `SpeechRecognizer` (`VoiceInput.kt`) + 0ms offline parser |
| **Flight Arrival Timezone Banner** | ✅ | ✅ | — | **Zero location permissions** on both OSes (OS timezone offset comparison + 1-tap Home switch) |
| **Timezone Change Landing Alert (Opt-In)** | ✅ | ✅ | — | iOS: cell-tower `SignificantLocationChanges` (zero stored coords) · Android: OS `ACTION_TIMEZONE_CHANGED` (zero location permissions, `TravelNotify.kt`) |
| **Chronometer Precision & Battery Log** | ✅ | ✅ | — | Local 90-sample ring, daily rate (`s/d`), est. remaining days, dual custom sparklines |
| **GMT Day/Night & 3D Celestial Watch Passport** | ✅ | ✅ | — | Pinch-zoom 3D globe, soft twilight penumbra, seasonal constellation, Antique Moon Face, `Fumé/Noir`, `km/mi`, 2,000-trip archive |
| **Watch Passport 3× PNG System Share** | ✅ | ✅ | — | iOS: `UIActivityViewController` · Android: `Intent.ACTION_SEND` + `FileProvider` (zero extra packages) |
| **NOAA Solar Horizon, Constellations & Moon Face** | ✅ | ✅ | — | 100% offline across all 37 Moser cities (identical in-app rendering on iOS & Android) |
| **Dynamic Island & Lock Screen Live Activity** | ✅ | — | — | iOS `ActivityKit` exclusive (Android uses in-app live countdown + phone notification) |
| **Home & Lock Screen Widgets (`↻` Sync)** | ✅ | — | — | iOS `WidgetKit` exclusive (Android home widgets not yet implemented) |
| **In-App Tip Jar (Donationware)** | ✅ | ✅ | — | iOS StoreKit 2 and Android Google Play Billing consumable IAP (Web via GitHub Sponsors) |

---

## What's New in `v1.1.0` — Your Timepiece Across All of iPhone

| | Highlight | Experience |
| :--- | :--- | :--- |
| **01** | **Dynamic Island & Linear Power Reserve Live Activity** | Setting a one-shot Quick Alarm (`+N min Once`) instantly launches a rotating bezel countdown in Dynamic Island and a **21-tick Linear Power Reserve gauge** on your Lock Screen—synced to the watch's exact `:00`-second ring boundary & RTC drift. |
| **02** | **Home & Lock Screen Widgets (with 1-Tap `↻` Sync)** | Supports Small, Medium, and Lock Screen (Circular, Rectangular, Inline). Features the pure Fumé dial, Medium **Solar Horizon & Moon Age**, 1-tap `Voice` / `Voice AI` launch, instant Fumé theme parity, and an interactive `↻` refresh button. |
| **03** | **Offline NOAA Astronomy, Constellations & Antique Moon Face** | Zero GPS, zero network. Computes exact sunrise/sunset across all 37 cities, renders a daytime solar arc or pitch-dark starry dome with **6 seasonal & hemisphere constellations**, and engraves a 34px **Antique Horological Moon Face** with **4 lunar-phase expressions** (Slumber / Awakening / Radiant / Repose). |
| **04** | **Pure Voice-First Stage (6 Languages · 0ms Offline)** | Redesigned into a distraction-free Tap-to-Speak stage with 60fps 5-ring acoustic ripples and a calm 2×2 guide. Runs 100% offline without an API key, while syncing 12H/24H & Auto DST seamlessly across watch, app, and widgets. |

<p align="center">
  <img src="./docs/v1.1-antique-moon-face.svg" alt="Off-Grid+ v1.1.0 Antique Horological Moon Face & 4 Lunar-Phase Expressions" width="100%" />
</p>

> **Classical haute-horlogerie astronomy—computed 100% offline on your device.**  
> Built-in NOAA solar & lunar ephemeris across all 37 cities. Watch the sun arc across your Fumé horizon by day, and step into a deep night dome by night featuring seasonal constellations (Northern: `ORION`, `URSA MAJOR`, `CYGNUS`, `CASSIOPEIA`; Southern: `CRUX`, `SCORPIUS`) beside an engraved Antique Moon Face that shifts expressions across the 29.53-day synodic cycle.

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

## Key Features (`v1.1.0`: iOS WidgetKit, Live Activity & Ephemeris)

<p align="center">
  <img src="./docs/ui-overview.svg" alt="Off-Grid+ UI/UX Design System" width="100%" />
</p>

| Category | Capabilities |
| :--- | :--- |
| **Dynamic Island & Live Activity (`v1.1.0`)** | Setting a one-shot Quick Alarm 2 (`Once`) instantly launches a **chronograph Live Activity**: rotating circular bezel ring on Dynamic Island Compact/Minimal, and a **pure Fumé dial + 21-tick Linear Power Reserve gauge** on Dynamic Island Expanded and Lock Screen. Synced to the watch's `:00`-second ring boundary + `rtcDriftSec`, auto-dismisses `+2s` after ringing, and opens the **in-app Live Countdown Card (smooth 1s updates + 1-tap `STOP`)** at the top of the Quick tab. Includes an optional **Also Notify on This Phone (Quick Alarm)** toggle (default OFF; iOS `UNUserNotificationCenter`, Android AlarmManager, fully offline). |
| **Home & Lock Screen Widget (`v1.1.0`)** | Consolidated `Off-Grid+` widget supporting **Small / Medium / Lock Screen (Circular, Rectangular, Inline)** with pure Fumé dial, connection status (red `NO WATCH` / `Watch Disconnected` disables voice launch when disconnected), Medium **Solar Horizon Arc (Day: solar arc / Night: deep starry sky with seasonal & hemisphere constellation) + Moon Age**, dynamic `Voice` / `Voice AI` pill, 1-tap `↻` instant refresh button, and **instant Fumé theme sync** via App Group. |
| **Solar Horizon, Seasonal Constellations & Antique Moon Face (`v1.1.0`)** | **100% offline NOAA solar & lunar ephemeris + 6-constellation seasonal/hemisphere engine** across all 37 Moser cities (zero GPS / zero network). Featured in both the Medium widget and the app's translucent dark-glass Hero card: 64px solar/starry dome + micro constellation engraving + **34px Antique Horological Moon Face** (pitch-obsidian `#03050A` shadow + `litPath`-clipped engraving with **4 lunar-phase expressions: New / Waxing / Full / Waning**). Displays `FULL MOON` / `NEW MOON` only within `±12h`, otherwise exact lunar age (`MOON 14.1`). |
| **Authentic Off-Grid Dial & 5-Tab UI** | Faithful circular **Off-Grid Fumé dial** (double 12 o'clock baton + 12 pill indices, calligraphic *Off-Grid+* script, stepped syringe hands, concentric hub) · 3 Fumé themes (**Funky Blue / Cosmic Green / Fiery Red**) · Clear connection header pill (calm 1-line `● CONNECTED` vs. red 2-line `DISCONNECTED / Tap to Connect`) · Fixed 5-tab bar (`Quick / Voice (or AI) / Alarms / GMT / Settings`) with **horizontal swipe navigation + instant tap switching**. |
| **Quick Alarm 2 (Horological Gauge)** | Custom 36-tick precision chronograph gauge slider with metallic crown knob & haptics (`1–15m` by 1m, `20–120m` by 5m) · **3-way selector (`Once / Every day / Weekdays`)** · Hardware-verified **`mask=0x00, enabled=1` one-shot alarm (nearest-minute rounding within `±30s`) + automatic OFF on next reconnect**. |
| **On-Device Voice Commands (`v1.1.0` Redesigned)** | **Zero AI key, 100% offline, 0ms** 6-language voice command engine (full table below). Redesigned as a **pure Voice-First stage** (no text box or tap chips — tap to morph into high-sensitivity acoustic ripples + a calm 2×2 visual "Just Say" guide). Bottom tab dynamically switches between **`Voice` (mic)** when On-Device and **`AI` (✨)** when BYOK AI is configured; the voice language pill (`🎤 EN ▾`) tracks the app language by default while still allowing independent overrides. |
| **Optional BYOK Multi-Provider AI (Mobile)** | Direct device-to-provider HTTPS (no proxy server) for multi-action conversational prompts across **OpenAI**, **Google Gemini**, **Anthropic Claude**, and **Custom** endpoints. Keys are stored encrypted in **iOS Keychain / Android Keystore (Write-Only)**. |
| **Alarms 1 & 2 / GMT / Auto & Manual RTC** | 1-tap ON/OFF & bottom-sheet editor, all 37 Moser GMT cities (Home + GMT 1–5, Set Current City as Home, persisted last active city + device-timezone auto-match on first launch), **whole-second boundary (−35ms) `±0s` UTC RTC sync** + optional **Auto Time Sync (≥2s Drift)** toggle in Settings (default OFF), 24H/12H & Auto DST toggles, and BLE `0x180A` Device Info. |

> [!NOTE]
> **Why Quick Alarm (`+N min`) Can Vary by up to `±30 Seconds` (and What Exact Time Gets Set)**
> - **Hardware Reason**: The Calibre D10 / Off-Grid watch stores alarms at **hour & minute resolution only** and always rings at **`:00` seconds** (the watch firmware has no second-level countdown timer).
> - **Actual Scheduled Time (Nearest-Minute Rounding)**: To keep the real wait as close as possible to your chosen duration, Off-Grid+ rounds the current seconds to the nearest minute (`00–29s` rounds down; `30–59s` rounds up by `+1 min`).
> - **Example (`+3 min` set)**:
>   - Set at `12:00:10` (00–29s) → Scheduled for **`12:03:00`** (actual wait: **2m 50s**)
>   - Set at `12:00:40` (30–59s) → Rounded up to **`12:04:00`** (actual wait: **3m 20s**)
> - As a result, a `+3 min` alarm always rings in **2m 31s – 3m 30s (within `±30s`)**. Because Dynamic Island and the in-app Live Countdown Card sync to the watch's exact `:00`-second ring time (plus RTC drift compensation), starting at `2:50` or `3:20` is **intentional and matches the physical watch alarm to the second**.

---

## On-Device Natural Language Guide (Zero AI Key · 100% Offline)

Even **without configuring any cloud AI API key (OpenAI / Gemini / Claude)**, Off-Grid+ includes a deterministic **On-Device 6-language parser** ([moser_protocol.dart](./mobile/lib/domain/models/moser_protocol.dart) `parseNaturalLanguage`) that handles almost all everyday watch operations **100% offline, free, and at 0ms latency**.

Whether you are in Airplane Mode, underground, or traveling abroad without mobile data, simply tap the microphone in the AI tab (or the `Voice` pill on the Home Screen widget) and speak naturally. Full-width digits and multilingual phrasing variations are normalized automatically.

### What You Can Do (With Ready-to-Use Phrases)

1. **Quick Relative Timers (`+N min` / `+N hours` from now)**
   - Speak how many minutes or hours from now you want the watch to ring (up to 24 hours / 1440 min). Defaults to **Alarm 2** (which also launches the **Dynamic Island live countdown** on iPhone), or specify `alarm 1`.
   - **Examples**: `in 15 minutes` / `+10m` / `1h 30m` / `2 hours` / `alarm 1 in 5 min` / `15分後` / `1時間半後`
2. **Exact-Time Alarms (With Repeat Rules)**
   - Supports `HH:mm`, `7pm`, `6:30am`, `18h15`, and Japanese time phrasing. Add **`once`** (`0x00`), **`weekdays`** (`0x3E`), or **`weekends`** (`0x41`) to set repeat masks automatically (defaults to `everyday` `0x7F`).
   - **Examples**: `7:30 weekdays` / `7pm once` / `alarm 1 at 6:30am` / `9:00 weekends` / `平日7時半` / `午後6時15分に1回だけ`
3. **Cancel / Disable Alarms**
   - Turn Alarm 1 or Alarm 2 OFF instantly by voice (cancelling Alarm 2 also ends any active Dynamic Island Live Activity).
   - **Examples**: `turn off alarm` / `disable alarm 1` / `alarm 2 off` / `アラームオフ` / `アラーム1を消して`
4. **Switch GMT Home City (All 37 Moser Cities)**
   - Promote any of the 37 supported cities to Home in one phrase—or even just say the **bare city name** (e.g., `London`, `Tokyo`, `Schaffhausen`) when no alarm words are present.
   - **Examples**: `set London as home` / `switch to New York` / `Paris` / `ロンドンをホームにして` / `シンガポール`
5. **Watch Display Preferences (24H / 12H & Auto DST)**
   - Toggle 24-hour display (`0x24`) or Automatic Daylight Saving Time (`0x25`) without opening the Settings tab.
   - **Examples**: `24 hour format` / `24h off` / `12h mode` / `enable DST` / `daylight saving off` / `24時間表示` / `サマータイムオフ`
6. **Precision RTC Time Sync (`±0s`)**
   - Sync the watch's internal UTC clock to your phone's exact whole-second boundary (−35ms compensation).
   - **Examples**: `sync time` / `sync the clock` / `time sync` / `時刻同期` / `時計を合わせて`

### Quick Reference Table (6 Languages: JA / EN / FR / DE / IT / ES)

| Category | Watch Action | English / Multilingual Examples | Japanese Examples |
| :--- | :--- | :--- | :--- |
| **Relative Timer (Minutes)** | Sets Alarm 2 (or 1) `+N min` from now (1–1440m) | `in 15 minutes` / `+10m` / `alarm 1 in 5 min` | `15分後` / `+7分` / `アラーム1を20分後` |
| **Relative Timer (Hours)** | Converts `Xh Ym` / `X.5h` / `X hours` into minutes | `1h 30m` / `2 hours` / `1 heure 15 min` | `1時間半後` / `1時間20分後` / `2時間後` |
| **Absolute Alarm** | Sets exact time + repeat (`once / weekdays / weekends / everyday`) | `7:30 weekdays` / `7pm once` / `18h15` | `平日7時半` / `午後6時15分に1回だけ` |
| **Disable Alarm** | Turns OFF Alarm 1 or Alarm 2 | `turn off alarm` / `disable alarm 1` | `アラームオフ` / `アラーム1を消して` |
| **GMT Home City** | Promotes any of the 37 cities to Home (bare city names supported) | `set London as home` / `New York` | `ロンドンをホームにして` / `シンガポール` |
| **24H / 12H Format** | Toggles 24-hour display (`0x24`) ON/OFF | `24 hour format` / `12h mode` | `24時間表示` / `12時間表示にして` |
| **Auto DST** | Toggles Auto DST (`0x25`) ON/OFF | `enable DST` / `daylight saving off` | `サマータイムオン` / `DSTオフ` |
| **Precision RTC Sync** | Syncs UTC time on whole-second boundary (−35ms) | `sync time` / `sync the clock` | `時刻同期` / `時計を合わせて` |

> [!TIP]
> **On-Device vs. Optional BYOK Cloud AI & Independent Voice Language**
> - **On-Device (Default, Free, Offline)**: Handles every single-intent command above with zero API keys. The widget displays `Voice`.
> - **BYOK Cloud AI (Optional)**: Only needed if you want multi-action conversational prompts (e.g., *"Set Alarm 1 for 7 AM weekdays, switch Home to London, and sync the clock"*). When configured, the widget pill automatically upgrades to `Voice AI`.
> - **Independent Voice Language**: Pick your spoken recognition language (`JA / EN / FR / DE / IT / ES`) independently from the app UI language in the AI tab header.

---

## System Architecture

<p align="center">
  <img src="./docs/architecture.svg" alt="Off-Grid+ System Architecture" width="100%" />
</p>

```mermaid
flowchart LR
  subgraph Deploy["CI / Hosting & Releases"]
    GH["GitHub Repo\n(main / v1.1.0)"] -->|"push / PR"| CI["GitHub Actions\nci-deploy.yml (Web + Flutter)"]
    GH -->|"tag v*"| REL["GitHub Releases\nrelease.yml (Android .apk)"]
    CI -->|"Wait for CI"| RW["Railway\nweb/serve.mjs (Basic Auth / PUBLIC_MODE)"]
    WAI["OpenAI API\ngpt-6-luna (Web Optional)"]
    RW <-->|"/api/ai-parse"| WAI
  end

  subgraph Mobile["iOS / Android Native (mobile/ · Flutter)"]
    MUI["Off-Grid+ MVVM\nOff-Grid Dial · Solar Horizon · Live Card · 5 Tabs"]
    MVOICE["Native Voice (moser/voice)\niOS SFSpeech (6-Lang) + RMS Wave / Android SpeechRecognizer + RMS Wave"]
    MNLP["On-Device 6-Lang NLP\n0ms Offline Parser + Optional BYOK AI"]
    MWB["WidgetBridgeService\nMethodChannel('offgrid/widget')"]
    MBLE["MoserBleService\nflutter_blue_plus (100% SwiftPM)"]
    MUI <--> MVOICE
    MUI <--> MNLP
    MUI <--> MWB
    MUI <--> MBLE
  end

  subgraph iOSExt["iOS WidgetKit & ActivityKit (OffGridWidgetExtension)"]
    APPGRP["App Group Container\nUserDefaults + Application Support/*.json\n(Coalesced Foreground Reload)"]
    WGT["OffGridHomeWidget\nSmall / Medium (Solar Arc) / Lock (3)"]
    LA["OffGridLiveActivity\nDynamic Island (Compact Bezel / Expanded)\n& Lock Screen Linear Power Reserve"]
    APPGRP --> WGT
    APPGRP --> LA
  end

  subgraph Web["Web PWA (web/ · Single HTML)"]
    SW["Service Worker\nweb/sw.js (offgrid-web-v1.1.0)"]
    WUI["web/index.html\n5 Tabs · Canvas Wave · Web Audio"]
    SW <--> WUI
  end

  subgraph Watch["H. Moser & Cie. Off-Grid"]
    BLE["Calibre D10 (BLE 5.3)\n9b898526-... · 0x180F · 0x180A"]
  end

  MWB <-->|"Sync + offgridplus:// Deep Link"| APPGRP
  RW -. "HTTPS (1st load)" .-> SW
  MBLE <== "CoreBluetooth / BluetoothGatt" ==> BLE
  WUI <== "Web Bluetooth API (Direct GATT)" ==> BLE
```

---

## Getting Started (End Users)

### Mobile Native Edition (iOS / Android)
- **iOS (Live on App Store)**: **[Download Off-Grid+ on the App Store](https://apps.apple.com/app/id6850928474)** *(or open `mobile/ios/Runner.xcodeproj` in Xcode — 100% Swift Package Manager, zero CocoaPods)*.
- **Android (Hardware-Verified Release APK)**: Download the latest Android Release APK (`offgrid-plus-*-android.apk`) from GitHub Releases *(verified on both physical iOS and Android hardware for BLE, voice, notifications, and Watch Passport sharing).*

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
2. **Guided Troubleshooting Checklists**: Automatically pops up on Watch Not Found (① force-quit official app, ② press watch pusher once, ③ check Bluetooth) or `0xE1` Auth Mismatch. If Bluetooth is off, the app asks you to turn Bluetooth on.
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
| `web/index.html` | **Off-Grid+ Web Edition (`v1.1.0`)** — 5-tab UI, authentic Off-Grid SVG dial, horological gauge, Web Speech + Canvas 3-layer waveform, morphing AI composer, `MoserBLE`, 37 cities, 6-language `I18N`, Web Audio chime, `0x180A` device info, offline NL regex parser |
| `web/sw.js` | Offline Service Worker (Network-first + Cache fallback, skips `/api/*`). Always bump `CACHE_NAME` (currently `offgrid-web-v1.1.0`) on updates |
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
| `mobile/lib/data/services/tip_jar_service.dart` | Zero-dependency consumable Tip Jar bridge (`MethodChannel('offgrid/tipjar')`, iOS StoreKit 2 / Android Play Billing, USD `$2.99` / `$7.99` / `$14.99`) |
| `mobile/lib/data/services/local_prefs_service.dart` | `SharedPreferences` + `flutter_secure_storage: ^11.2.0` (Keychain/Keystore encrypted API key storage) |
| `mobile/lib/ui/features/home/view_models/watch_view_model.dart` | Full state management (auto-connect full hydration, optimistic toggle with error rollback, expired one-shot Alarm 2 auto-OFF, voice & AI history) |
| `mobile/lib/ui/features/home/views/home_screen.dart` | 5-tab UI (`PageView.builder` horizontal swipe + instant `jumpToPage` tap switching, per-tab `ScrollController`s, custom dark-glass Moser toggle, locked view/edit API key & `m1_user_id`, manual Sync Time consolidated into Settings) |
| `mobile/lib/ui/features/home/views/widgets/tip_jar_card.dart` / `device_info_card.dart` | Modular Settings cards (Tip Jar hidden until store prices load, BLE `0x180A` Device Info card) |
| `mobile/lib/ui/core/fume_dial.dart` | Authentic Off-Grid `CustomPainter` dial (12 pill batons, double 12, script logo, stepped syringe hands, concentric hub) |
| `mobile/lib/ui/core/horological_slider.dart` | 36-tick horological precision gauge slider (metallic crown knob + haptics) |
| `mobile/lib/ui/core/voice_wave.dart` | **(`v1.1.0` Redesigned)** 60fps high-sensitivity pure acoustic ripple visualizer — 5 fine concentric ripple rings + dual counter-rotating instantaneous RMS harmonic halos + 24-tick horological compass ring (no center mic icon, `110px` in Voice Stage / `92px` default, perceptual boost `((raw - 0.07) / 0.52)^0.72`) |
| `mobile/lib/ui/core/chime_player.dart` | Offline 16-bit PCM WAV two-tone chime (`C6 → G6`, `audioplayers` + iOS `playback / mixWithOthers`) |
| `mobile/lib/ui/core/i18n.dart` / `moser_icons.dart` / `theme.dart` | 6-language strings, Option C Custom SVGs, 3 Fumé themes |
| `mobile/lib/domain/models/astronomy.dart` | **(`v1.1.0`)** Offline NOAA solar position (sunrise/sunset/arc progress) & lunar age engine for all 37 Moser cities (zero GPS) |
| `mobile/lib/data/services/widget_bridge_service.dart` | **(`v1.1.0`)** Zero-dependency iOS WidgetKit / Live Activity native bridge (`MethodChannel('offgrid/widget')`, `offgridplus://` deep link parser, `forceReload` theme sync) |
| `mobile/lib/ui/core/solar_horizon.dart` | **(`v1.1.0`)** Grand 64px in-app Solar Horizon Arc (12-ray Sun / starry night dome + 6 seasonal constellations) & 34px Antique Horological Moon Face complication (4 lunar-phase expressions) |
| `mobile/ios/Shared/OffGridSharedState.swift` | **(`v1.1.0`)** App Group shared snapshot (`UserDefaults` + durable `Library/Application Support/*.json` atomic dual store + legacy Cache fallback, `widgetVisibleEquals`), 3 Fumé palettes, mini dial, NOAA ephemeris & Solar Horizon View |
| `mobile/ios/Shared/OffGridAlarmAttributes.swift` | **(`v1.1.0`)** ActivityKit `ActivityAttributes` (`startedAt`, `targetDate`, `themeId`, `cityLabel`, `alarmTimeText`, `minutesSet`, `presetLabel`) |
| `mobile/ios/OffGridWidgetExtension/OffGridHomeWidget.swift` | **(`v1.1.0`)** Consolidated Home & Lock Screen widget (Small / Medium / Lock 3 families, `↻` `RefreshOffGridWidgetIntent`, `contentMarginsDisabled()`, `.id(renderIdentity)`) |
| `mobile/ios/OffGridWidgetExtension/OffGridLiveActivity.swift` | **(`v1.1.0`)** Dynamic Island (Compact / Minimal rotating bezel, Expanded pure dial) & Lock Screen **Linear Power Reserve** Live Activity |
| `mobile/ios/OffGridWidgetExtension/OffGridWidgetBundle.swift` | **(`v1.1.0`)** Widget Extension entry point (`OffGridHomeWidget` + `OffGridLiveActivity`) |
| `mobile/ios/Runner/SceneDelegate.swift` | **(`v1.1.0`)** `offgridplus://` deep link routing, expired Live Activity cleanup on foreground resume, and deferred widget reload flush on `sceneWillResignActive` |
| `mobile/ios/Runner/AppDelegate.swift` | iOS `SFSpeechRecognizer` + `AVAudioEngine` live RMS metering, StoreKit 2 Tip Jar (`offgrid/tipjar`), and **budget-safe WidgetKit / ActivityKit bridge (`offgrid/widget`)** |
| `mobile/ios/Runner/OffGridTipJar.storekit` | Xcode local StoreKit 2 test configuration (USD `$2.99` / `$7.99` / `$14.99`) |
| `mobile/android/app/src/main/kotlin/.../MainActivity.kt` | Android `SpeechRecognizer` implementation of `moser/voice`. Recognition stays in-app and streams partial text plus level through `onPartial` / `onLevel`. Watch Passport PNG share goes through `FileProvider` to the system share sheet. Tip Jar uses `offgrid/tipjar` |
| `mobile/android/app/src/main/kotlin/.../TipJarBilling.kt` | Google Play Billing consumable Tip Jar (`offgrid_tip_coffee` / `offgrid_tip_lunch` / `offgrid_tip_patron`). Purchases are consumed so the same tip can be sent again |
| `mobile/test/widget_test.dart` | Protocol, BYOK AI, 6-language, `#XXXX` extraction, deep links, `:00`-sec/RTC drift, nearest-minute rounding, astronomy, device-timezone initial city, Auto RTC Sync (≥2s), widget theme sync & live countdown, Watch Passport, Smart Auto-Connect, and Demo Mode regression tests (**32 tests**) |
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
| `docs/index.html` / `docs/demo.mp4` / `docs/og-card.png` / `docs/icon.svg` | Bilingual luxury marketing LP (JSON-LD, `robots.txt`, `sitemap.xml`, 26s v1.1.1 product film, 8-screenshot gallery, Watch Passport / Smart Companion / Widget / Astronomy showcase) |
| `docs/appstore-screenshots-v1.1.1/01..08.png` / `docs/APP_STORE_LAUNCH_KIT.md` | 8 App Store Connect 6.9" PNG screenshots (1320×2868 — Dynamic Island, 3D Watch Passport, Astronomy/Moon Face, Widgets, Voice-First, Smart Companion, GMT/RTC, 3 Fumé Themes) + submission copy & launch templates |
| `docs/v1.1.1-watch-passport.svg` / `docs/v1.1.1-smart-companion.svg` / `docs/v1.1-widget-live-activity.svg` / `docs/v1.1-antique-moon-face.svg` / `docs/architecture.svg` / `docs/ui-overview.svg` / `docs/onboarding-demo-flow.svg` | **`v1.1.1` 3D Watch Passport & Smart Companion diagrams**, `v1.1.0` WidgetKit / Dynamic Island / Solar Horizon & Antique Moon Face 4-expression diagrams, system architecture, UI/UX design system, and BLE onboarding flow |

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
| `...a1fd40bcecdd` (`ecdd`) | **Status & Settings** | **0x20**: `bytes[2..7]` = UTC RTC `[y-2000, m, d, H, M, S]`.<br>**0x21**: **`byte[8]`=DST (0=OFF, 1=ON), `byte[9]`=24H (0=12H, 1=24H)** (hardware-verified), **`byte[17]`=Active City Index**. |

### 2. Critical Hardware-Verified Invariants & Pitfalls

1. **4-Digit Watch Code Not Needed**: The official app's 4-digit code is just the watch BLE MAC suffix for background scan filtering. The watch hardware only authenticates `m1_user_id` over `...ecda`.
2. **Hardware-Verified One-Shot Alarm (`Once`)**: Live testing confirmed **`[index, hour, minute, 0x00, 1]` (`mask=0x00, enabled=1`) is accepted (`0xAA`) AND rings once** at the scheduled time. Because `enabled` remains `1` after ringing, both Web and Mobile store expiry metadata locally and automatically turn Alarm 2 OFF on next reconnect after expiration.
3. **Whole-Second Boundary RTC Sync (`±0s`)**: Because the watch RTC write packet has 1-second resolution (truncates ms), wait until `nextWholeSecond - 35ms` before writing `nextWholeSecond`. Measure `rtcDriftSec` immediately when `0x20` read returns (integer-second delta), never after `0x21`/`0x05` reads.
4. **Active City vs. Home City**: Relative alarms (`+N min`) must always compute target time using `0x21 byte[17]` (active displayed city) + watch UTC RTC.
5. **Hardware-Verified `0x21` Byte Order for 24H & DST (Opposite of Write Opcodes!)**:
   - Write opcodes on `...ecd5` are `0x24` = 24H and `0x25` = Auto DST, **but in the `0x21` read response their byte order is reversed** (verified against live Calibre D10 hex captures `21 04 04 00 00 00 00 01 [byte8] [byte9] ... [byte17]`):
     - **`byte[8]` = Auto DST** (`0x00` OFF / `0x01` ON)
     - **`byte[9]` = 24H Format** (`0x00` 12H / `0x01` 24H)
     - **`byte[17]` = Active City Index** (e.g., `0x1B` = `27` = `SINGAPORE`)
   - NEVER swap `byte[8]` and `byte[9]` back (verified across `mobile/lib/domain/models/moser_protocol.dart`, `web/index.html`, and `mobile/test/widget_test.dart`).
   - `MoserBleService.writePref` polls `0x21` up to 3 times (`350ms → 450ms → 600ms`) after writing `0x24`/`0x25` so the committed state is always read back cleanly; Settings disables the 24H/DST switches while disconnected; voice/AI commands always send explicit `targetValue` without skipping against pre-connection defaults.
6. **Flutter 3.50+ & iOS SPM Rules**:
   - **100% Swift Package Manager (0 CocoaPods)**: Keep `flutter_secure_storage: ^11.2.0` and native `moser/voice`. Do not add CocoaPods-only plugins.
   - Use `package:material_ui/material_ui.dart` (Flutter 3.50+).
   - Dispatch all `SFSpeechRecognizer` callbacks and `Timer` on `DispatchQueue.main.async`.
   - Always check characteristic bindings in `connectAndAuth` even when `device.isConnected` is already true (`systemDevices`).
   - After a failed handshake, close GATT and do not reuse an unauthenticated leftover connection. Leaving it open makes every later reconnect fail until the app process is killed.
   - On Android, wait `androidReconnectSettle` after GATT close before the next connect. Handshake fails if reconnect starts within about 6 seconds of disconnect.
   - **UI/UX, Security & App Store Review Invariants**: Keep the dial calligraphic logo as **`Off-Grid+`** and header as **`OFF-GRID+ / Calibre D10 Companion`** (IP-safe, no third-party brand names in UI strings); keep all buttons, toggles, badges, and waves unified to the **Dark Luminous Glass + Active Fumé Theme** design language; avoid `AnimatedSwitcher` on tab switches; keep API keys write-only in Keychain (`first_unlock_this_device`) / Keystore, enforce `https://` on Custom AI endpoints (except `localhost`/`127.0.0.1`), enforce Android `allowBackup="false"` & `usesCleartextTraffic="false"`, and keep `m1_user_id` behind View/Edit mode; keep BLE `0x180A` `Serial` (`0x2A25`) hidden in Watch Device Info; hide Tip Jar card when offline or store products are unavailable; maintain `PrivacyInfo.xcprivacy` & 6-language `InfoPlist.strings` bundled in `Runner.app`, `ITSAppUsesNonExemptEncryption = false`, `TARGETED_DEVICE_FAMILY = 1` (iPhone-only), Portrait-only orientation, `LocalSigning.xcconfig` separation, `PRIVACY.md`, `SUPPORT.md`, `SECURITY.md`, dark `LaunchScreen`, virtual watch **Demo Mode**, and BLE `connectionState` auto-disconnect; bump `web/sw.js` `CACHE_NAME` whenever `web/index.html` changes.
7. **`v1.1.0` iOS WidgetKit, Live Activity & Ephemeris Invariants**:
   - **App Group ID Separation (Privacy)**: Keep only placeholder `OFFGRID_APP_GROUP_ID = group.com.offgridplus.app` in tracked `Debug.xcconfig` / `Release.xcconfig`; put personal App Group IDs exclusively in gitignored `mobile/ios/Flutter/LocalSigning.xcconfig`. Both `Runner.entitlements` and `OffGridWidgetExtension.entitlements` reference `$(OFFGRID_APP_GROUP_ID)`. `PrivacyInfo.xcprivacy` declares `1C8F.1` for App Group `UserDefaults`.
   - **WidgetKit Reload Synchronization (Hardware-Verified `chronod` Design)**:
     - Compare only rendered widget fields via `OffGridSharedSnapshot.widgetVisibleEquals` and track `lastReloadedSnapshot` to eliminate duplicate reloads.
     - **0ms Immediate Foreground (`.active`, budget-exempt) Reload (41ms verified on hardware)**: Automatic startup sync within 2s of launch (`appLaunchedAt < 2.0s` and `forceReload == false`) only persists to App Group and sets `hasPendingWidgetReload = true` to avoid burning `chronod`'s burst allowance at t=0. After that, any real visible change (theme, home city, connection status, battery, DST offset) fires `WidgetCenter.shared.reloadTimelines(ofKind: "OffGridHomeWidget")` **immediately (0ms)** while `.active`, coalescing rapid follow-ups within `0.8s` and skipping completely if `widgetVisibleEquals(lastReloadedSnapshot)`.
     - `OffGridWidgetProvider.getTimeline` emits a **3-hour timeline (`12 × 15m`, `.after(180m)`)**, cutting automatic background refreshes from 24/day to 8/day to preserve daily WidgetKit budget.
     - **Home City Sync**: When disconnected, `changeCitySlot(0)`, `makeHome`, and `setLocalTimezoneAsHomeLocal` persist and sync with `forceReload: true` immediately, and `disconnect()` clears stale `_watchStatus`. When connected, dropdown selection skips stale reloads and home city updates sync with `forceReload: true` upon writing to the watch (`saveCities` / `_applyStatus`).
     - **iOS `chronod` OS Behavior & One-Tap Sync Button (iOS 17+ `RefreshOffGridWidgetIntent`)**: Host-app `reloadTimelines` executes immediately (~41ms) on the first user edit; rapid back-to-back edits within ~15–60s are rate-limited by iOS `chronod`. Small & Medium widgets therefore include a subtle `22×22pt` refresh button (`↻` / `RefreshOffGridWidgetIntent`) that synchronously reloads the latest App Group snapshot (theme, home city, connection status, battery) on demand with zero `chronod` cooldown or budget penalty.
     - Keep `.id(renderIdentity)` on `OffGridWidgetEntryView` and `bg.id(palette.id)` in `offGridGlassBackground` so SwiftUI `Canvas` and `.containerBackground` never skip re-rendering.
     - Persist snapshots atomically to both App Group `UserDefaults` and durable `Library/Application Support/offgrid_widget_snapshot_v1.json` (with legacy `Library/Caches/` read fallback), loading whichever has the newest `updatedAt`.
   - **Deep Links & Cold-Start Queue**:
     - iOS `.systemSmall` ignores `Link(destination:)` and must use `.widgetURL(...)`. Medium separates `.widgetURL` (`quick`/`connect`) from the Voice pill's `Link` (`voice`).
     - Keep `AppDelegate.isFlutterWidgetBridgeReady` `false` until Dart calls `consumePendingDeepLink` so cold-start URLs are never dropped.
   - **Live Activity (Linear Power Reserve Unified Design) & Optional iPhone Notification**:
     - **Pure Fumé Dial + Linear Power Reserve Gauge (1:1 Lock Screen & In-App Parity)**: Lock Screen Live Activity (`48pt`), Dynamic Island Expanded (`42pt`), and the in-app Live Countdown card (`52px`) omit the redundant circular bezel ring (retaining it only on Dynamic Island `compactLeading` / `minimal`), unifying progress into the **Linear Power Reserve** gauge (21-tick Swiss baton vernier scale + `#04070D` recessed sapphire aperture + luminous Fumé bar + `● 🔔 0m` / `POWER RESERVE` / `+{N}m`).
     - **All-37-City No-Truncation & 12H Anti-Wrap Layout**: Lock Screen Live Activity dedicates row 2 exclusively to the city name (`layoutPriority(1)`, `minimumScaleFactor(0.72)`) and places `🔔 11:57 PM` on a single fixed line directly beneath the countdown on the right so even the longest Calibre D10 cities (`SCHAFFHAUSEN`, `LOS ANGELES`, `MEXICO CITY`, `SINGAPORE`) and 12H times never truncate or wrap. Small/Medium widgets and the in-app countdown card also scale-fit long city names cleanly.
     - Align end time to watch `:00`-second ring boundary minus `rtcDriftSec` (`WatchViewModel.computeWatchAlarmRingDate`) and pass explicit `startedAt`. Auto-end via `+2s` timer, `sceneWillEnterForeground` / `sceneDidBecomeActive`, `staleDate` (`DONE`), and Flutter `_countdownTimer` (500ms active ticker, auto-stopped when idle).
     - Keep **Also Notify on This Phone (Quick Alarm)** strictly **default OFF**; request notification permission only when the user enables the toggle. Schedule with `UNUserNotificationCenter` on iOS and an AlarmManager exact alarm (`USE_EXACT_ALARM`) on Android. Cancel pending notifications whenever Alarm 2 is stopped or disabled. Leave a delivered phone notification in place when the countdown ends after ring time.
   - **Offline Celestial Complication (Solar Horizon, Seasonal Constellations & Moon Phase — 1:1 Parity)**:
     - Keep Swift (`OffGridAstronomyInfo` / `OffGridSolarHorizonView` in `mobile/ios/Shared/OffGridSharedState.swift`) and Dart (`AstronomyInfo` in `mobile/lib/domain/models/astronomy.dart`, `SolarHorizonWidget` in `mobile/lib/ui/core/solar_horizon.dart`) 100% aligned on NOAA formulas (`90.833°` zenith), 37 city coordinates, constellation star/edge coordinates, and Moon Phase rules.
     - **Daytime (`sunrise <= now <= sunset`)**: Sweeping solar horizon arc + Fumé atmosphere fill + moving luminous Sun orb (12 rays in app / 8 rays in widget).
     - **Nighttime (after sunset / before sunrise)**: No moving dot on the arc. Fill the dome with a **deep dark night-sky gradient (`#02040A` 84% → `#050914` 50% → transparent)**, add a subtle dusk afterglow at the right (sunset) anchor, and render the **seasonal & hemisphere-aware constellation** (4-point sparkle major stars + delicate hairlines). The app adds a micro horological engraving (e.g. `ORION`, `8.5px, letterSpacing: 1.4`) in the upper-right; the widget stays silhouette-only.
     - **Seasonal × Hemisphere Constellation Table (6 Constellations)**:

       | Hemisphere (Active City `lat`) | Months | Constellation Label | Star Pattern | Covered Moser Cities |
       | :--- | :--- | :--- | :--- | :--- |
       | **Northern** (`lat >= 0`) | **Dec–Feb (Winter)** | `ORION` | Hourglass 4 stars (Betelgeuse, Bellatrix, Saiph, Rigel) + slanted Belt (7 stars, 8 edges) | Tokyo, Singapore, Hong Kong, London, Paris, Schaffhausen, New York, etc. (30 cities) |
       | **Northern** (`lat >= 0`) | **Mar–May (Spring)** | `URSA MAJOR` | Big Dipper ladle (7 stars, 7 edges) | Same as above |
       | **Northern** (`lat >= 0`) | **Jun–Aug (Summer)** | `CYGNUS` | Northern Cross (Deneb, Sadr, Albireo, wings: 5 stars, 4 edges) | Same as above |
       | **Northern** (`lat >= 0`) | **Sep–Nov (Autumn)** | `CASSIOPEIA` | Iconic W-shape (5 stars, 4 edges) | Same as above |
       | **Southern** (`lat < 0`) | **Dec–May** | `CRUX` | Southern Cross (Gacrux, Acrux, Mimosa, Imai + Epsilon: 5 stars, 2 edges) | Sydney, Auckland, Sao Paulo, La Paz, Noumea, Apia, S. Georgia (7 cities) |
       | **Southern** (`lat < 0`) | **Jun–Nov** | `SCORPIUS` | Antares + curved tail (7 stars, 6 edges) | Same as above |

     - **Antique Horological Moon Face (4 Lunar-Phase Expressions) & Label** (see top showcase [`v1.1-antique-moon-face.svg`](./docs/v1.1-antique-moon-face.svg)):
       - Computed from reference New Moon `2000-01-06 18:14:00 UTC` (`947182440`) and synodic month `29.53058867` days (`phase ∈ [0.0, 1.0)`).
       - Render the shadowed side in pitch-obsidian **`#03050A`** with a crisp metallic outer rim (`62% / 1.2px` app, `68% / 1.1pt` widget). Inside the illuminated hemisphere (`litPath` clip), engrave a classic Breguet/Blancpain-inspired **Antique Moon Face** whose expression evolves across the synodic cycle:

         | Phase Stage | `phase` Range (Approx. Age) | Eyes (App `34px`) | Eyes (Widget `15 / 16.5pt`) | Smile & Mood |
         | :--- | :--- | :--- | :--- | :--- |
         | **1. New Moon (Slumber)** | `< 0.06` or `> 0.94` (0–1.8d / 27.8–29.5d) | Downward closed sleeping lids | Downward closed sleeping lids | Quiet repose (mostly veiled in `#03050A`) |
         | **2. Waxing (Awakening)** | `0.06 < phase < 0.42` (1.8–12.4d) | Gentle half-open almond lids + subtle iris | Crisp dot eyes (`0.09r`) | Soft emerging smile from right lit limb |
         | **3. Full Moon (Radiant)** | `0.42 <= phase <= 0.58` (12.4–17.1d) | Poised open antique lids + pupils (`0.062r`) | Crisp dot eyes (`0.11r`) | Warm serene smile (`w=±0.29r`, `depth=0.16r`) |
         | **4. Waning (Repose)** | `0.58 < phase <= 0.94` (17.1–27.8d) | Downward closed sleeping lids | Downward closed sleeping lids | Peaceful drowsy smile receding into shadow |

       - **Engraving Proportions (Normalized to radius `r`, generously spaced)**:
         - **App (`34px`, `solar_horizon.dart`)**: Full 7-part relief — arched brows (`x=±0.17..±0.58r, y=-0.34r`), wide eyes (`x=±0.37r, y=-0.15r`), outer cheek shading (`x=±0.52r, y=+0.16r, r*0.16`), delicate nose bridge (`y=-0.22r..+0.14r`), serene smile (`y=+0.38r`), subtle chin dimple (`y=+0.59r`). Ink `#0F172A` 68% / soft `#1E293B` 36%.
         - **Widget (`15pt` day / `16.5pt` night, `OffGridSharedState.swift`)**: Focused 2-part engraving — eyes (`x=±0.37r, y=-0.16r`) + smile (`y=+0.36r`) in `#0F172A` 72% for crystal-clear legibility at small widget scale.
       - **Label**: Show `NEW MOON` / `FULL MOON` only within `±12h` (`phase < 0.017 || >= 0.983` or `0.483..0.517`), otherwise exact lunar age (`MOON XX.X`).
     - **Translucent Glass Parity**: Keep `_buildHeroDialCard` in `home_screen.dart` styled with `BackdropFilter(sigma: 18)` translucent dark glass matching the widget's Fumé gradient and top-left radial glow.
   - **UX Polish Invariants (`v1.1.0`)**:
     - **Auto Time Sync (`≥2s` Drift)**: Settings toggle `pref-auto-rtc-switch` (`SharedPreferences: moser_auto_rtc_sync`, default OFF) automatically runs `syncRtc()` on watch connect (`connectAndRead` / `_ensureConnected`) or immediately when toggled ON while connected whenever `WatchViewModel.shouldAutoSyncRtc` (`|rtcDriftSec| >= 2`) is true. Manual Sync Time buttons are consolidated into Settings only (removed from the Quick Hero Dial Card and Compact Watch Strip).
     - **Silent Auto-Connect on Launch (`v1.1.1`)**: Settings toggle `pref-auto-connect-switch` (`SharedPreferences: moser_auto_connect`, **default ON**) runs `WatchViewModel.trySilentAutoConnect()` on app launch and foreground resume (`WidgetsBindingObserver.didChangeAppLifecycleState(resumed)`) when a previously paired watch (`_lastWatchId`) exists (fast direct reconnect with 5s cooldown, zero full scan, silent fallback with no error toast/picker when watch is out of range, and zero background keep-alive to preserve watch battery).
     - **Flight Arrival / Timezone Auto-Suggest Banner & Opt-In Cell-Tower Landing Alert (`v1.1.1`)**: The in-app banner (`travel-suggestion-banner`) uses zero location permissions—whenever connected (or in Demo Mode) and the device's OS timezone UTC offset differs from the watch's active city UTC offset, it appears prominently above the Hero card across all tabs with 1-tap `applyTravelSuggestion` and per-offset dismiss (`×`). Enabling **Timezone Change Alert** (`pref-travel-notify-switch`, **default OFF**) sends a 6-language local notification. On iOS, opt-in requests notification and location permission, then `CLLocationManager.startMonitoringSignificantLocationChanges()` (`UIBackgroundModes: location`, no continuous GPS, coordinates never stored or sent) wakes a terminated app after landing. Tapping opens `offgridplus://quick`. A strict `.background` guard avoids a second notice while the in-app banner is visible. On Android, opt-in requests notification permission only. `TravelTimezoneReceiver` handles `ACTION_TIMEZONE_CHANGED` with no location permission, compares the saved Home city IANA zone with the device offset, skips the notice while the app is in the foreground, and does not repeat the same offset.
     - **5-Tab Horizontal Swipe**: `home_screen.dart` wraps the 5 tabs in `PageView.builder` with 5 independent `ScrollController`s, `HapticFeedback.selectionClick()` + keyboard dismiss on swipe, instant `jumpToPage` on bottom nav tap, while `HorologicalGaugeSlider` retains horizontal drag priority on Tab 0.
     - **Pure Acoustic Ripple Voice Visualizer**: `voice_wave.dart` renders only a pinpoint focal dot, 5 fine concentric acoustic ripple rings, 2 counter-rotating instantaneous RMS harmonic halos, and a 24-tick micro-compass (`110px` height in Voice Stage, perceptual gain curve `((raw - 0.07) / 0.52)^0.72`) with no center microphone icon.
     - **Settings-Only Theme Switching**: To prevent accidental color changes, tapping the Header or Hero `FumeDial` no longer cycles themes; theme selection is exclusively in the Settings tab.
     - **12H/24H & DST Full App + Widget Sync**: Syncs watch `0x21` prefs (`byte[8]=DST`, `byte[9]=24H`) and Settings toggles across every in-app clock, alarm card, TimePicker (`alwaysUse24HourFormat`), GMT city clock/UTC offset, Live Activity/notification time, and Widget UTC offset via `formatClockTime` and `GmtCity.nowInCity(dstEnabled:)` / `utcOffsetLabel(dstEnabled:)`, persisted in `LocalPrefsService` (`moser_is_24h` / `moser_is_dst`).
     - **Chronometer Precision & Power Reserve Log (`v1.1.1`)**: Automatically logs `rtcDriftSec` and `batteryPercent` locally in `SharedPreferences` (`moser_watch_telemetry_v1`, max 90 samples, 10-min identical-value dedupe, Demo Mode excluded) on real watch connect and `syncRtc`. Settings' `ChronometerTelemetryCard` renders zero-dependency `CustomPainter` sparklines (zero-axis drift curve + Fumé gradient battery curve) alongside latest drift, mean abs drift, estimated daily rate (`s/d`, excluding post-sync jumps), and estimated remaining battery days in 6 languages.
     - **GMT Day/Night & Business Hours + 3D Celestial Watch Passport (`v1.1.1`)**: Upgrades GMT city rows with offline NOAA `AstronomyInfo.compute` day/night icons and a subtle local business-hours (9:00–18:00) indicator. Automatically logs Home city transitions locally (`moser_travel_journal_v1`, max 2,000 entries, 10-min accidental-return undo, delete confirmation dialog, `moser_distance_miles` for `km / mi` toggle, manual Add Trip defaults destination to `SCHAFFHAUSEN`) with offline Haversine great-circle distance. `TravelJournalSheet` renders an interactive **3D Antique Celestial Globe** (1-finger inertial spin, 2-finger pinch zoom with parent scroll-lock, `3D/2D` toggle, soft feathered solar twilight penumbra, upper-left seasonal constellation, live watch dial + today's `AntiqueMoonFacePainter`, `Fumé / Noir` finishes, Earth-orbit subtitle, and per-trip historical moon phases) and exports a 3× retina 4:5 PNG through the native share sheet: iOS `UIActivityViewController`, Android `ACTION_SEND`, with zero extra packages.
     - **Pure Voice-First Tab (Option B)**: Removed the text field and tappable example chips in favor of a centered Tap-to-Speak voice stage + non-interactive 2×2 visual command guide (Timer / Alarm / GMT City / Watch) + recent history. Bottom tab dynamically switches between `Voice` (mic icon) when On-Device and `AI` (✨ icon) when BYOK AI is configured; changing app language (`setLang`) resets `_voiceLangOverride` so voice recognition automatically tracks the app language by default.
   - **iOS / Android Implementation Parity & Release Handoff Matrix (100% AI-Agent Ready)**:
     - **Single Source of Version Truth**: `mobile/pubspec.yaml` (`version: 1.1.1+1`) drives Android (`flutter.versionName` / `flutter.versionCode`), iOS `Runner` (`FLUTTER_BUILD_NAME` / `FLUTTER_BUILD_NUMBER`), and the dynamic Settings footer version string.
       - **Pre-App-Store Reminder**: `OffGridWidgetExtension` in `mobile/ios/Runner.xcodeproj/project.pbxproj` currently has `MARKETING_VERSION = 1.0` / `CURRENT_PROJECT_VERSION = 1`; align it to `1.1.1` / `1` before uploading an archive to App Store Connect.
       - **Web Edition (`web/`)**: Remains at `v1.1.0` (`web/index.html`, `web/sw.js`); mobile-only `v1.1.1` features (auto-connect, alerts, telemetry, Watch Passport) are intentionally omitted from Web.
     - **Native Bridge (`MethodChannel('offgrid/widget')` & `MethodChannel('offgrid/voice')`) Platform Map**:

       | Capability / Method | Dart Guard (`widget_bridge_service.dart` / `voice_input_service.dart`) | iOS Native (`mobile/ios/Runner/`) | Android Native (`mobile/android/.../moser_offgrid_mobile/`) |
       | :--- | :--- | :--- | :--- |
       | `shareImage` (Watch Passport PNG) | `_isIos \|\| _isAndroid` | `AppDelegate.swift` (`UIActivityViewController` + temp PNG) | `MainActivity.kt` + `res/xml/file_paths.xml` (`FileProvider` + `Intent.ACTION_SEND`) |
       | `requestNotificationPermission` | `_canNotify` (`_isIos \|\| _isAndroid`) | `AppDelegate.swift` (`UNUserNotificationCenter`) | `MainActivity.kt` (`POST_NOTIFICATIONS` on Android 13+) |
       | `scheduleQuickAlarmNotification` / `cancel...` | `_canNotify` | `AppDelegate.swift` (`UNTimeIntervalNotificationTrigger`) | `QuickAlarmNotify.kt` (`AlarmManager` `USE_EXACT_ALARM` + `BroadcastReceiver`) |
       | `setTravelNotifyConfig` | `_canNotify` | `AppDelegate.swift` (`CLLocationManager.startMonitoringSignificantLocationChanges`, `UIBackgroundModes: location`, zero stored coords) | `TravelNotify.kt` (`TravelTimezoneReceiver` listening to `ACTION_TIMEZONE_CHANGED`, zero location permissions) |
       | `syncSnapshot` | `_isIos \|\| _isAndroid` | `AppDelegate.swift` (`OffGridSharedSnapshot` + immediate WidgetKit reload) | `MainActivity.kt` (persists Home city IANA timezone for `TravelNotify` only) |
       | `startLiveActivity` / `endLiveActivity` / `getSyncedTheme` / DeepLink | `_isIos` only | `AppDelegate.swift` + `OffGridWidgetExtension` (`ActivityKit` / `WidgetKit`) | Not implemented (no-op) |
       | `startListening` / `stopListening` (`offgrid/voice`) | iOS & Android | `AppDelegate.swift` (`SFSpeechRecognizer` + `AVAudioEngine`) | `VoiceInput.kt` (`SpeechRecognizer` + `RECORD_AUDIO`) |
       | BLE Handshake & Reconnect | Shared `moser_ble_service.dart` | Direct CoreBluetooth reconnect | Post-disconnect settle cooldown (`androidReconnectSettleRemaining`) + `BLUETOOTH_SCAN` / `BLUETOOTH_CONNECT` |
     - **Test Coverage**: `flutter test` **30/30 passing** (covers Android notification permission guards, Android Watch Passport share, Android reconnect settle gap, Bluetooth-off detection, and dynamic pubspec version footer).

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
- **Android In-App Tip Jar (Google Play Billing consumable)**: Register the same 3 Product IDs as one-time products in Play Console. Settings shows the Tip Jar only after store prices load. The app does not include external payment links.
- **GitHub & Landing Page**: Configured via [`.github/FUNDING.yml`](./.github/FUNDING.yml) and [docs/index.html](./docs/index.html) for GitHub Sponsors (and optional Buy Me a Coffee / Ko-fi).

---

## Support, Privacy Policy & License

- **Support Page**: [SUPPORT.md](./SUPPORT.md) (ready to use directly as the App Store Connect Support URL)
- **Privacy Policy**: [PRIVACY.md](./PRIVACY.md) (ready to use directly as the App Store Connect Privacy Policy URL; includes iOS `PrivacyInfo.xcprivacy` and `ITSAppUsesNonExemptEncryption = NO`)
- **License**: [AGPL-3.0 License](./LICENSE) — Free for personal and open-source use, provided **AS IS** without warranty. **Commercial Licensing / Watchmakers & Partners**: Dual commercial licensing and custom horological BLE companion integration are available upon inquiry via [GitHub](https://github.com/kaz-okuhata).
