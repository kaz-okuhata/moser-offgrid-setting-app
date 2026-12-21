# moser-offgrid-setting-app (`v0.5`)

> [!WARNING]
> **Disclaimer (Unofficial Project — Use at Your Own Risk)**
> - This application and repository are **NOT an official product of H. Moser & Cie. or Sequent** and are completely unaffiliated with either company.
> - This project was created **solely for the author's own personal convenience**.
> - The author assumes no responsibility for any watch malfunction, data loss, or damages resulting from the use of this software. **Please use entirely at your own risk.**

> **Language / 言語**: [日本語](./README.md) | **English**
> **Structure**: `web/` (Web App Edition `v0.5`) / `mobile/` (Flutter iOS & Android Native Edition `v0.5`)

<p align="center">
  <img src="./docs/architecture.svg" alt="Moser Off-Grid Serverless Web BLE Architecture" width="100%" />
</p>

A **standalone, offline-first Web Bluetooth PWA** for controlling the **H. Moser & Cie. Streamliner Off-Grid (Calibre D10 / Sequent platform)** directly from your phone or desktop—no official app, no backend required for BLE, and full offline capability.

---

## Key Features (Web Edition `v0.5`)

<p align="center">
  <img src="./docs/ui-overview.svg" alt="Moser Off-Grid v2.2 UI/UX Design System" width="100%" />
</p>

| Category | Capabilities |
| :--- | :--- |
| **Quick Alarm 2** | 1–120 min mood slider (Quick Break, Cooking/Prep, Power Nap, Focus Session, Deep Work, Long Timer) · **ChatGPT (`gpt-6-luna`) natural-language commands** (automatic fallback to offline local regex parser) · URL deep links (`?in=15` / `?q=20 min`) |
| **UI / UX & Feedback** | Minimalist circular fumé analog dial + digital readout (no watch case/straps) · 3 signature Moser fumé themes (**Funky Blue / Cosmic Green / Fiery Red**, switchable in Settings or by tapping the dial) · **Option C Hybrid Custom SVG icons (zero system emojis)** · **Offline Web Audio chime + screen luminescence + SVG sparkles** triggered only on confirmed watch writes |
| **Full 6-Language Localization** | **Japanese (JA) / English (EN) / French (FR) / German (DE) / Italian (IT) / Spanish (ES)** — 92 localized keys covering all static UI labels, BLE connection steps (`1/5`–`5/5`), status/error messages, RTC drift warnings, and ChatGPT reply language |
| **Alarms 1 & 2 Editor** | Full read & write of Alarm 1 & 2 times (`HH:MM`), repeat weekdays (Sun–Sat / Every day / Weekdays / Weekends), and ON/OFF state |
| **GMT / World Time** | All 37 Moser watch cities supported. Read/edit Home + GMT 1–5 (up to 6 cities), `↑Home` promotion, and **Set Current City as Home** from device timezone |
| **Watch Preferences** | 24-Hour / 12-Hour display toggle, Auto DST toggle, internal UTC RTC sync, confirmation chime toggle, and battery percentage readout |
| **Offline-First PWA** | Service Worker (`sw.js`) caches the app so it works in Airplane Mode (with Bluetooth ON) or without cellular signal |
| **Secure Delivery** | Zero-dependency Node server (`serve.mjs`) with **Fail-Closed Basic Auth** (`503` if unconfigured), optional `PUBLIC_MODE=true` (auto-disables server-side AI), and GitHub Actions CI |

---

## System Architecture

```mermaid
flowchart LR
  subgraph Deploy["CI / Hosting (Railway)"]
    GH["GitHub Repo\n(main)"] -->|"push / PR"| CI["GitHub Actions\n(node --check + npm test)"]
    CI -->|"Wait for CI"| RW["Railway\nserve.mjs (Basic Auth / PUBLIC_MODE)"]
    AI["OpenAI API\ngpt-6-luna (Optional)"]
    RW <-->|"/api/ai-parse\n(Basic Auth only)"| AI
  end

  subgraph Client["Smartphone / PC (Offline-First PWA)"]
    SW["Service Worker\nweb/sw.js (moser-offgrid-web-v0.5)"]
    UI["web/index.html (v0.5)\nFumé Dial · 6 Langs · Custom SVG · Web Audio"]
    LS["localStorage\nm1_user_id / theme / lang / sound"]
    SW <--> UI
    LS <--> UI
  end

  subgraph Watch["H. Moser & Cie. Off-Grid"]
    BLE["Calibre D10 (BLE 5.3)\nService 9b898526-..."]
  end

  RW -. "HTTPS (1st load)" .-> SW
  UI -. "AI JSON (online only)" .-> RW
  UI <== "Web Bluetooth API\n(Direct GATT)" ==> BLE
```

---

## Getting Started (End Users)

### Supported Browsers
- **iPhone (iOS)**: Free browser app **[Bluefy](https://apps.apple.com/app/bluefy-web-ble-browser/id1492822055)** (iOS Safari does not support Web Bluetooth)
- **Android**: **Chrome** (supports "Add to Home Screen" for full offline PWA mode)
- **macOS / Windows**: **Chrome / Edge**

### First-Time Setup
1. Open your deployed HTTPS URL (e.g., `https://<your-railway-domain>/`) and sign in with Basic Auth
2. Open the **Settings** tab, enter your Moser account **`m1_user_id`** (integer, or `0` for Guest), and tap **Save m1_user_id**
   - `m1_user_id` is stored strictly in your browser's `localStorage` and is never sent to any remote server
3. Ensure the watch is not actively held by the official app on another phone, then tap **Connect BLE** → select `MOSER 2`

### How to Find Your `m1_user_id` & Guest Mode (`0`) Rules

`m1_user_id` is an internal integer account ID not displayed in the official Moser app UI.

- **About Guest Mode (`0`)**:
  - If your watch is **unbound** (factory reset or unlinked from the official app), you can connect directly with **`0`** (sends `0xFFFFFFFE`) without looking up any ID.
  - If you use this Web App standalone without the official app, Guest Mode (`0`) eliminates the need to extract any ID (note: it cannot coexist with the official app while unbound).
  - If your watch is **already paired with the official app**, the watch stores your account's `m1_user_id` and will reject `0` with `0xE1` (Auth Error). To coexist with the official app, extract your `m1_user_id` once using one of the methods below:
- **Method A: From iPhone Bluetooth Packet Log (`.pklg`)**
  1. Install Apple's "Bluetooth for iOS" logging profile on your iPhone and connect to the watch once in the official Moser app
  2. Capture a `sysdiagnose` (Volume Up + Volume Down + Side button) and AirDrop it to your Mac
  3. Extract `m1_user_id` from the `0xBD` handshake packet in `.pklg` files:
     ```bash
     python3 -c 'import glob,re,struct; [print(f, struct.unpack(">I", m.group(1))[0]) for f in glob.glob("**/*.pklg", recursive=True) for m in re.finditer(rb"\xbd(.{4})", open(f,"rb").read()) if struct.unpack(">I", m.group(1))[0] < 10_000_000]'
     ```
- **Method B: From Android Bluetooth HCI Snoop Log (`btsnoop_hci.log`)**
  1. Enable **Bluetooth HCI snoop log** in Developer Options and connect once in the official Moser app
  2. Pull `btsnoop_hci.log` via `adb bugreport` and decode the 4 bytes (Big-Endian) following `0xBD` into a decimal integer

### iPhone Home Screen Shortcut (Bluefy Deep Links)
Using Apple's **Shortcuts** app (`Open URLs` → `Add to Home Screen`), you can launch directly into Bluefy:

```text
# Open app
bluefy://open?url=https://<your-railway-domain>/

# One-tap +15 min Alarm 2 trigger
bluefy://open?url=https://<your-railway-domain>/?in=15
```

---

## Railway Deployment & Security Matrix

1. On **Railway**, choose `New Project` → `Deploy from GitHub Repo` → select this repository
2. Configure environment variables under **Variables**:

| Mode | Environment Variables | Static PWA Delivery | `/api/ai-parse` (OpenAI) |
| :--- | :--- | :--- | :--- |
| **Locked (Default)** | None | `503 Service Locked` (Fail-Closed) | Disabled |
| **Private (Recommended)** | `AUTH_USER` + `AUTH_PASS` | Protected by Basic Auth (`401` / `200`) | Enabled if `OPENAI_API_KEY` is set |
| **Public Static** | `PUBLIC_MODE=true` (no auth) | Open to anyone (`200`) | **Forced Disabled (`501`)** to protect API key |

- Optional variables:
  - `OPENAI_API_KEY`: OpenAI API key (active only when Basic Auth is enabled)
  - `OPENAI_MODEL`: OpenAI model name (defaults to `gpt-6-luna`)
3. Enable HTTPS via **Settings → Networking → Generate Domain**
4. Turn **ON** **Settings → Source / Deploy → Wait for CI** so only commits passing GitHub Actions CI are deployed

---

## Repository Structure

| Path | Purpose |
| :--- | :--- |
| `web/index.html` | **Web Edition (`v0.5`)** standalone Web Bluetooth PWA (UI + `MoserBLE` driver + 37-city table + 6-language `I18N` with 92 keys + Option C custom SVGs + Web Audio chime + local NL parser) |
| `web/sw.js` | Offline Service Worker (Network-first + Cache fallback; excludes `/api/*`). Always bump `CACHE_NAME` on updates |
| `web/manifest.json` / `web/icon.svg` | PWA manifest and minimalist fumé dial icon |
| `web/serve.mjs` | Zero-dependency Node.js server with Fail-Closed Basic Auth, `PUBLIC_MODE`, `/health`, and optional `/api/ai-parse` proxy |
| `web/test.mjs` | Automated CI test suite (validates `manifest.json`, inline JS syntax, `fetch()` whitelist, Fail-Closed `503`, Basic Auth `401`/`200`/`404`, AI `501`, and `PUBLIC_MODE` key protection) |
| `package.json` | Root entrypoint (`npm start` → `node web/serve.mjs`, `npm test` → `node web/test.mjs`, version `0.5.0`) |
| `.github/workflows/ci-deploy.yml` | GitHub Actions CI (`node --check` + `npm test` on push/PR) |
| `docs/architecture.svg` / `docs/ui-overview.svg` | System architecture & UI/UX design system diagrams (`v0.5`) |
| `README.md` / `README.en.md` | Complete Japanese & English handoff documentation |
| `mobile/` | **Native iOS & Android Edition (`v0.5`, Flutter)**: Direct CoreBluetooth / Android BLE via `flutter_blue_plus`, minimalist fumé dial `CustomPainter`, Option C SVG icons, 6-language localization, **BYOK Multi-Provider AI (OpenAI / Gemini / Claude / Custom with Keychain/Keystore encryption & offline fallback)**, all 37 timezones, and unit/widget tests |

> **Privacy Rule**: Local research/config files (`config.json`, `ble_scan.json`, `gatt_dump.json`, `*.py`, etc.) are excluded via `.gitignore`. Never commit personal `m1_user_id`, watch MAC address/suffix, or personal Railway URLs to tracked files.

---

## 100% AI Agent & Developer Handoff Specification

Everything below is hardware-verified on a real Moser Off-Grid watch so any engineer or AI agent can maintain or extend this project without guesswork.

### 1. BLE GATT Communication Sequence

```mermaid
sequenceDiagram
  autonumber
  participant App as Web App (MoserBLE)
  participant Watch as MOSER 2 (Calibre D10)

  App->>Watch: requestDevice(filters: [{ namePrefix: "MOSER" }])
  App->>Watch: gatt.connect() (+400ms wait for Bluefy)
  App->>Watch: startNotifications(...ecda)
  App->>Watch: Write ...ecda: [0xBD, m1_user_id (4B BE)]
  Watch-->>App: Notify ...ecda: [0xAA] (OK) / [0xE1] (Mismatch) / [0xF0] (Pair req)

  Note over App,Watch: Status, Cities & Alarms (Strictly sequential: Write → Wait 80ms → GATT Read)
  App->>Watch: Write ...ecdd: [0x20] → Read (UTC RTC)
  App->>Watch: Write ...ecdd: [0x21] → Read (24H, DST, Active City[17])
  App->>Watch: Write ...ecd8: [0x05] → Read (Home + GMT 1..5)
  App->>Watch: Write ...ecd9: [0xA0] → Read (12B: Alarm 1 & 2)

  Note over App,Watch: Alarm Write (Wait for 0xAA Notify ACK → Chime & Glow on success only)
  App->>Watch: startNotifications(...ecd9)
  App->>Watch: Write ...ecd9: [index, hour, minute, repeat_mask, enabled]
  Watch-->>App: Notify ...ecd9: [0xAA]
```

### 2. GATT Services & Characteristics

- **Primary Custom Service UUID**: `9b898526-b17d-4048-96d8-a84da9733dd1`
- **Battery Service UUID**: `0000180f-0000-1000-8000-00805f9b34fb` (Char: `00002a19-0000-1000-8000-00805f9b34fb`, 1B `uint8` 0..100%)
- **OTA Service (DO NOT WRITE)**: `00002760-08c2-11e1-9073-0e8ac72e1001` (Ambiq firmware update service — never write to this)
- **Advertising**: Local name starts with `MOSER` (`filters: [{ namePrefix: "MOSER" }]`). Manufacturer ID `0x61C2` last 6 bytes contain the watch MAC. Connects directly via GATT without OS-level BLE pairing.

| Characteristic UUID | Role | Read / Write Format |
| :--- | :--- | :--- |
| `...a1fd40bcecda` (`ecda`) | **Handshake Auth** | Enable Notify → Write **5B** `[0xBD, u32_be(m1_user_id)]` (`0xFFFFFFFE` for guest `0`). Notify `0xAA` = success, `0xE1` = ID mismatch, `0xF0` = pairing required. |
| `...a1fd40bcecd9` (`ecd9`) | **Alarms 1 & 2** | **Read**: Write `[0xA0]` → GATT Read **12B** (2 × 6B: `[index, hour, minute, repeat_mask, enabled, 0x00]`).<br>**Write**: Enable Notify → Write **5B** `[index, hour(0-23), minute(0-59), repeat_mask, enabled(0/1)]` → Notify `0xAA`. |
| `...a1fd40bcecd8` (`ecd8`) | **GMT Cities (up to 6)** | **Read**: Write `[0x05]` → GATT Read `[0x15, ts(4B BE), c0(Home), c1, c2, c3, c4, c5]` (`0xFF` = empty).<br>**Write**: Write **11B** `[0x15, unix_ts(4B BE), c0, c1, c2, c3, c4, c5]`. |
| `...a1fd40bcecd5` (`ecd5`) | **RTC Sync / 24H / DST** | **RTC Sync**: Write **6B** `[year-2000, month(1-12), day(1-31), utc_hour, utc_min, utc_sec]`.<br>**24H Format**: Write **2B** `[0x24, 1(24H) or 0(12H)]`.<br>**Auto DST**: Write **2B** `[0x25, 1(ON) or 0(OFF)]`. |
| `...a1fd40bcecdd` (`ecdd`) | **Watch Status & Settings** | **Watch Status**: Write `[0x20]` → GATT Read (`bytes[2..7]` = UTC RTC `[y-2000, m, d, H, M, S]`).<br>**User Settings**: Write `[0x21]` → GATT Read (`byte[8]`=24H, `byte[9]`=DST, **`byte[17]`=currently displayed active city index**). |

### 3. GMT City Index Table (All 37 Cities)

`0:HAWAII`, `1:ANCHORAGE`, `2:LOS ANGELES`, `3:DENVER`, `4:MEXICO CITY`, `5:CHICAGO`, `6:BOGOTA`, `7:NEW YORK`, `8:TORONTO`, `9:LA PAZ`, `10:SAO PAULO`, `11:S. GEORGIA`, `12:AZORES`, `13:LONDON`, `14:SCHAFFHAUSEN`, `15:PARIS`, `16:BERLIN`, `17:MILAN`, `18:MADRID`, `19:CAIRO`, `20:ISTANBUL`, `21:MOSCOW`, `22:DUBAI`, `23:KARACHI`, `24:DELHI`, `25:DHAKA`, `26:BANGKOK`, `27:SINGAPORE`, `28:HONG KONG`, `29:TAIPEI`, `30:BEIJING`, `31:TOKYO`, `32:SEOUL`, `33:SYDNEY`, `34:NOUMEA`, `35:AUCKLAND`, `36:APIA`

### 4. Critical Implementation Invariants & Gotchas

1. **Why the Official App's 4-Digit Watch Code Is Not Needed (vs. `m1_user_id`)**
   - The 4-character hex code displayed on the watch during official-app pairing is **not a Bluetooth PIN or cryptographic key**—it is simply the **last 4 hex digits of the watch's BLE MAC address** (advertised in the last 6 bytes of Manufacturer ID `0x61C2`).
   - The official app only asked for that 4-digit code to auto-filter the user's watch during background scanning without showing an OS device picker.
   - **The only authentication the watch hardware (Calibre D10) actually enforces over BLE is `m1_user_id`** via the `0xBD` handshake on `...ecda`. Because this Web App uses the browser's Web Bluetooth picker (`namePrefix: "MOSER"`), no 4-digit watch code is required—entering `m1_user_id` (or `0` for guest/unbound watches) is sufficient to connect to any Moser Off-Grid unit.
2. **Alarm Weekday Bitmask (`repeat_mask`)**
   - `Sun=bit0 .. Sat=bit6` (`0x7F` = every day, `0x3E` = weekdays, `0x41` = weekends).
   - If `repeat_mask == 0`, the watch forces `enabled = 0`. Always write `0x7F` for quick relative alarms (`+N min`).
3. **Active Displayed City vs. Home City**
   - `...ecd8 (0x05)` `byte[5]` is the **Home city**, whereas `...ecdd (0x21)` `byte[17]` is the **currently displayed active city**.
   - There is **no BLE command** to switch the active displayed city without changing Home (watch hardware pusher only).
   - Relative alarms (`+N min`) **must** be computed from `active_city` (`byte[17]`) + watch UTC RTC (`0x20`), never from `home_city`, otherwise alarms misfire when traveling.
4. **Bluefy (iOS) Web Bluetooth Compatibility Rules**
   - Always use `writeChar(ch, bytes)` to fall back from `writeValueWithResponse()` to `writeValue()`.
   - Never use `Promise.all` on GATT operations—CoreBluetooth requires strictly sequential `await` calls with 250–400ms delays between `connect()`, `getPrimaryService()`, and `getCharacteristic()`.
   - Use 128-bit lowercase UUID strings (`"0000180f-0000-1000-8000-00805f9b34fb"`) instead of numeric `0x180F`.
   - Keep `formatErr(e)` and `[${currentStep}]` because Bluefy sometimes rejects with raw numbers/strings instead of `Error` objects.
5. **OpenAI `gpt-6-luna` Compatibility**
   - `/api/ai-parse` in `serve.mjs` **must omit `temperature`** (rejected by `gpt-6-luna` / reasoning models).
   - Pass `body.lang` so `summary` is returned in the user's currently selected UI language.
6. **UI / UX Design Invariants (Intentional Decisions — Do Not Revert)**
   - Keep the hero dial minimalist (circular fumé dial + hands + digital readout only; no Apple Watch case/straps/pushers).
   - Do not re-add the `+5/+10/...` preset button grid (Quick tab uses slider + natural language only).
   - Keep fumé theme swatches inside the **Settings** tab (not the topbar, where colored dots were mistaken for BLE connection status).
   - Keep **zero system emojis** in `index.html`; use Option C custom inline SVGs only.
   - Trigger the Web Audio chime + luminescence flash + SVG sparkles **only after a confirmed watch write**.
   - Keep the version footer subtle at the bottom of the Settings tab.
7. **Offline Cache Rule**
   - Whenever `web/index.html` changes, always increment `CACHE_NAME` in `web/sw.js` (currently `moser-offgrid-web-v0.5`).

---

## Local Development & Testing

### Web Edition (`web/`)
```bash
# 1. Syntax checks + full CI test suite (Fail-Closed 503 / Basic Auth / PUBLIC_MODE / AI)
node --check web/serve.mjs && node --check web/sw.js && node --check web/test.mjs && npm test

# 2. Run locally with Basic Auth
PORT=8765 AUTH_USER=dev AUTH_PASS=devpass npm start
# → Open http://localhost:8765 in Chrome
```

### Native iOS & Android Edition (`mobile/`, Flutter)
```bash
cd mobile
flutter pub get
flutter analyze
flutter test

# Android Release APK
flutter build apk --release

# iOS Release build (on macOS with Xcode)
flutter build ios --release
```
> GitHub Actions CI (`.github/workflows/ci-deploy.yml`) automatically runs **Web tests, Flutter analyze & tests, and Android/iOS compile verification** on every push.
> Pushing a version tag (e.g., `git tag v0.5 && git push origin v0.5`) triggers `.github/workflows/release.yml` to automatically publish a **GitHub Release** with the directly downloadable Android `.apk` attached.

---

## License

[MIT License](./LICENSE) — Free to use, modify, and distribute, provided **"AS IS"** without warranty of any kind. Use entirely at your own risk.
