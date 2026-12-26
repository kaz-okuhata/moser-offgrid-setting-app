# Off-Grid+ · App Store & Community Launch Kit (`v1.1.1`)

Ready-to-use copy, 8-slide screenshot storyboard, 26-second product tour, and launch posts for App Store Connect and watch collector communities.

---

## 1. App Store Connect Metadata (`v1.1.1`)

### English (`en-US` · Primary)
- **App Name**: `Off-Grid+`
- **Subtitle** (max 30 chars): `Calibre D10 Watch Companion`
- **Category**: Utilities (Secondary: Lifestyle)
- **Promotional Text** (170 chars):
  > New in v1.1.1: 3D Watch Passport Globe with Fumé/Noir sharing, Silent Auto-Connect, opt-in Flight Arrival Timezone Alerts, and Chronometer Drift & Battery Log.
- **Keywords** (95/100 chars):
  > watch,calibre,d10,offgrid,passport,globe,widget,dynamic island,live activity,moon,alarm,gmt,ble
- **Marketing URL**: `https://kaz-okuhata.github.io/offgrid-plus/`
- **Support URL**: `https://github.com/kaz-okuhata/offgrid-plus/blob/main/SUPPORT.md`
- **Privacy Policy URL**: `https://github.com/kaz-okuhata/offgrid-plus/blob/main/PRIVACY.md`

### Japanese (`ja`)
- **App Name**: `Off-Grid+`
- **Subtitle** (30文字以内): `Calibre D10 互換時計コンパニオン`
- **Promotional Text**:
  > v1.1.1新登場：回転3D地球儀「ウォッチパスポート」（Fumé/Noir高解像度シェア対応）、開くだけの静かな自動接続、着陸時の時差自動提案、クロノメーター精度＆バッテリーログ。
- **Keywords**:
  > 腕時計,時計,パスポート,地球儀,ウィジェット,ライブアクティビティ,月齢,天文,タイマー,アラーム,GMT,Bluetooth,オフライン,音声

### App Store Review Notes (Reviewer Demo Instructions)
> Off-Grid+ is an independent, unofficial BLE companion for Calibre D10 compatible watches.
> Because physical watch hardware may not be available during review, a built-in **Virtual Watch Demo Mode (`Calibre D10 (Demo)`)** is included:
> 1. Launch the app and tap **"Try Demo Mode"** on the first-launch sheet (or open **Settings → Try Demo Mode**).
> 2. All 5 tabs (Quick one-shot timer gauge + Dynamic Island / Live Activity + Solar Horizon & Antique Moon Face + 3D Watch Passport Globe + Chronometer Drift & Power Reserve Log, Pure Voice-First commands, Alarms 1 & 2, 37-City GMT, Settings & Device Info) operate live against the virtual watch without Bluetooth hardware.
> 3. **Background Location (`UIBackgroundModes: location`)**: Strictly **OFF by default** and opt-in under **Settings → Travel & Alerts → Arrival Timezone Alert**. When enabled by the user, iOS uses only low-power `SignificantLocationChanges` (cellular-tower region changes, zero continuous GPS) solely to detect flight arrivals in a new time zone and send a local notification suggesting a one-tap Home city switch. Zero coordinates are stored, logged, or transmitted off-device.
> 4. Optional In-App Tip Jar (`offgrid_tip_coffee`, `offgrid_tip_lunch`, `offgrid_tip_patron`) is strictly voluntary; all features are 100% free with no ads or subscriptions.

---

## 2. App Store Screenshots (8-Slide Storyboard · 6.9" `1320×2868`)

Uploaded to App Store Connect (`en-US` & `ja`, 8/8 `COMPLETE`) and mirrored in [`docs/appstore-screenshots-v1.1.1/`](./appstore-screenshots-v1.1.1/):

| Slide | File | Focus | Headline (EN) | Headline (JA) |
| :---: | :--- | :--- | :--- | :--- |
| **01** | `01-dynamic-island.png` | **Dynamic Island & Linear Power Reserve + 1-Second Timer** | **Dynamic Island & 1-Second Timer.**<br>Horological gauge synced to watch :00s chime. | **1秒タイマーが Dynamic Island へ。**<br>21目盛り Linear Power Reserve で時計と完全同期 |
| **02** | `02-watch-passport.png` | **3D Horological Watch Passport Globe & 3× Share Cards** | **3D Watch Passport Globe.**<br>10-year travel chronicle with Fumé & Noir sharing. | **3D ウォッチパスポート地球儀。**<br>旅の軌跡を10年保存・Fumé / Noir 3× 高解像度シェア |
| **03** | `03-astronomy-moon.png` | **Offline NOAA Solar Arc, 6 Constellations & 4-Expression Moon Face** | **Offline Astronomy & Antique Moon Face.**<br>Solar arc, 6 constellations & 4 moon expressions. | **オフライン天文＆アンティーク月齢。**<br>太陽軌道・季節の6星座・4表情の月面を端末内計算 |
| **04** | `04-widgets.png` | **Home & Lock Screen Widgets (Medium / Small / Lock + `↻` Sync)** | **Home & Lock Screen Widgets.**<br>Fumé dial, Solar Horizon, 1-tap Voice & ↻ sync. | **ホーム＆ロック画面ウィジェット。**<br>太陽軌道・ワンタップ音声・↻即時同期を3テーマで |
| **05** | `05-voice-first.png` | **Pure Voice-First Stage (5-Ring Acoustic Ripple + 2×2 Guide)** | **Pure Voice-First. 100% Offline.**<br>6 languages at 0ms — or bring your own AI key. | **話すだけで完結。6言語 0ms オフライン。**<br>APIキー不要で即実行・好みの最新AIにも切替可能 |
| **06** | `06-smart-companion.png` | **Silent Auto-Connect, Flight Arrival Alerts & Chronometer Telemetry** | **Silent Auto-Connect & Telemetry.**<br>Arrival timezone alerts & 30-day chronometer drift. | **開くだけで自動接続＆精度ログ。**<br>着陸時の時差提案・30日間の日差＆電池残存日数 |
| **07** | `07-gmt-rtc.png` | **37 GMT Cities, 12H/24H + Auto DST & ±0s Precision Sync** | **37 Cities. ±0s Precision Sync.**<br>12H/24H + Auto DST & whole-second RTC sync. | **全37都市 GMT & ±0秒の時刻同期。**<br>12H/24H・DST 完全連動＆±2秒ズレ自動補正 |
| **08** | `08-themes-privacy.png` | **3 Fumé Themes (Funky Blue / Fiery Red / Cosmic Green) & Demo Mode** | **3 Fumé Themes. Zero Tracking.**<br>100% free, direct BLE & built-in Demo Mode. | **3種フュメテーマ。完全オフライン・広告ゼロ。**<br>アカウント不要・仮想時計デモモード内蔵 |

---

## 3. Watch Collector Community Launch Posts (26-Second Product Tour)

> **Ready-to-post 26s Product Tour Video (9:16 · 1080×1920 · 30fps · Chime Audio)**: [`docs/demo.mp4`](./demo.mp4) (also live at `https://kaz-okuhata.github.io/offgrid-plus/demo.mp4`)

### 26-Second Video Chapters
- `0:00–0:04`: Fumé dial + Solar Horizon Arc transitioning into a starry **ORION** night dome & smiling **Antique Moon Face**.
- `0:04–0:09`: Rotating **3D Watch Passport Globe** with solar twilight penumbra, great-circle arcs (Singapore → Schaffhausen → Tokyo), `48,200 km` (`1.2× AROUND THE EARTH`), 10-year archive & Fumé/Noir 3× PNG share.
- `0:09–0:13`: 36-tick Horological Gauge `+7m Once` → two-tone chime → **Dynamic Island** (`SCHAFFHAUSEN`) & Lock Screen **21-tick Linear Power Reserve** card (`10:17 AM`).
- `0:13–0:17`: **Smart Companion** — Silent Auto-Connect on launch, Flight Arrival banner (`Landed in Tokyo (UTC+9)?`), and dual **Chronometer Drift (`+0.12 s/day`) & Power Reserve (`88% · ~42d`)** sparklines.
- `0:17–0:22`: Pure **Voice-First Stage** (5-ring acoustic ripple) + **Home Widgets** cycling across **Cosmic Green → Fiery Red** with 1-tap Voice launch.
- `0:22–0:26`: End card — **Off-Grid+ v1.1.1 · Live on the App Store · 100% Free & Offline**.

### Reddit (`r/Watches`) / Watchuseek Post Template
> **Title:** I updated my free, 100% offline iOS & Android companion for Calibre D10 Off-Grid watches—now with a rotating 3D Watch Passport Globe, Silent Auto-Connect, and Chronometer Drift Telemetry
>
> **Body:**
> I love wearing fine Swiss horology every day, and I wanted a companion that respects both mechanical restraint and modern travel.
>
> **Off-Grid+ v1.1.1** is live on the App Store & Android (100% free, open-source AGPL-3.0, zero tracking):
> - **3D Horological Watch Passport Globe**: Every Home city switch logs an offline great-circle leg on a rotating, pinch-to-zoom 3D globe with live solar twilight, a 10-year 2,000-journey archive, and 3× PNG Fumé / Noir annual journey share cards.
> - **Silent Auto-Connect & Flight Arrival Alerts**: Reconnects quietly on launch with zero idle battery drain, and offers an opt-in low-power arrival prompt when you land in a new time zone (zero continuous GPS, zero stored coordinates).
> - **Chronometer Precision & Power Reserve Telemetry**: Local 30-day RTC drift sparklines (`s/day`) and estimated days of battery autonomy.
> - **Dynamic Island, Widgets & Offline Astronomy**: 21-tick Linear Power Reserve Live Activity, Home & Lock widgets across all 3 Fumé themes, 6 seasonal constellations, 4-expression Antique Moon Face, and 6-language 0ms offline Voice Control.
> - **Built-in Virtual Demo Mode**: Explore the entire app—including the 3D Watch Passport—immediately without watch hardware.
>
> App Store (iOS): https://apps.apple.com/app/id6850928474
> Product Page & 26s Demo: https://kaz-okuhata.github.io/offgrid-plus/

### X / Instagram Caption Template
> Your Swiss timepiece, chronicled across every mile & extended across all of iPhone. ⌚🌍🌙
>
> **Off-Grid+ v1.1.1** is a free, 100% offline BLE companion for Calibre D10 watches:
> • Rotating 3D Watch Passport Globe & 3× Fumé / Noir Journey Cards
> • Silent Auto-Connect, opt-in Flight Arrival Alerts & Chronometer Drift Log
> • Dynamic Island & 21-tick Linear Power Reserve Live Activity
> • Home & Lock Widgets, Offline Astronomy & 4-expression Antique Moon Face
> • 6-language offline Voice Control · Zero tracking · Built-in Demo Mode
>
> Download on the App Store: https://apps.apple.com/app/id6850928474
> Watch the 26s film: https://kaz-okuhata.github.io/offgrid-plus/
>
> #horology #independentwatchmaking #watchcollector #swisswatch #opensource
