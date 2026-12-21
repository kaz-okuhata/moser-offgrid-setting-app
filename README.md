# H. Moser & Cie. Off-Grid — Serverless Web Bluetooth Control Center

<p align="center">
  <img src="./docs/architecture.svg" alt="Moser Off-Grid Serverless Web BLE Architecture" width="100%" />
</p>

**H. Moser & Cie. Streamliner Off-Grid（Calibre D10 / Sequent 基盤）** を、公式アプリなし・バックエンドサーバーなし・オフライン環境でもスマホや PC から直感的に操作できる **スタンドアロン Web Bluetooth PWA** です。

---

## ✨ 主な機能

| カテゴリ | できること |
| :--- | :--- |
| **⏱ クイック Alarm 2** | 1〜120分のムード付きスライダー（コーヒー・パスタ・パワーナップ・集中タイム）・**ChatGPT（OpenAI API）自然言語コマンド**（オフライン時はローカル解析へ自動フォールバック）・URLディープリンク（`?in=15` / `?q=20分後`） |
| **🎨 楽しげな UI / 演出** | モーザー伝統のフュメカラー切替（**Funky Blue / Cosmic Green / Fiery Red**・文字盤タップでも切替）・設定成功時の**完了音（ピピッ♪）＋画面全体の光＋スパークル演出** |
| **⏰ アラーム 1 & 2 詳細** | Alarm 1・2 の時刻（`HH:MM`）、繰り返し曜日（日〜土／毎日／平日／週末）、ON/OFF の読み取り＆書き込み |
| **🌍 GMT / タイムゾーン** | 全37都市対応。Home（基準都市）＋ GMT 1〜5 の最大6都市の読み取り・編集・`↑Home` 入替・**「スマホの現在都市をHomeに設定」** |
| **⚙️ 時計の基本設定** | 24時間表示（12H/24H）切替、Auto DST（サマータイム自動調整）切替、内部時刻（UTC RTC）同期、バッテリー残量確認 |
| **✈️ 完全オフライン対応** | Service Worker（`sw.js`）により、一度ロードすれば機内モード（Bluetooth ON）や圏外でもそのまま動作 |
| **🔒 プライベート配信** | `serve.mjs` による **Fail-Closed Basic認証**（環境変数未設定時は `503` で自動ロック）＋ GitHub Actions CI |

---

## 🏗️ システム構成図

```mermaid
flowchart LR
  subgraph Deploy["CI / Private Hosting"]
    GH["GitHub Private Repo\n(main)"] -->|"push / PR"| CI["GitHub Actions\n(npm test)"]
    CI -->|"Wait for CI ✓"| RW["Railway\nserve.mjs (Basic Auth)"]
  end

  subgraph Client["Smartphone / PC (Offline Ready)"]
    SW["Service Worker\nsw.js Cache"]
    UI["index.html\nMinimalist Fumé Dial + Controls"]
    LS["localStorage\nm1_user_id"]
    SW <--> UI
    LS <--> UI
  end

  subgraph Watch["H. Moser & Cie. Off-Grid"]
    BLE["Calibre D10 (BLE 5.3)\nService 9b898526-..."]
  end

  RW -. "HTTPS (初回のみ)" .-> SW
  UI <== "Web Bluetooth API\n(Direct GATT)" ==> BLE
```

---

## 📱 使い方（エンドユーザー向け）

### 対応ブラウザ
- **iPhone (iOS)**: 無料ブラウザアプリ **[Bluefy](https://apps.apple.com/app/bluefy-web-ble-browser/id1492822055)**（iOS Safari は Web Bluetooth 非対応のため）
- **Android**: 標準 **Chrome**（「ホーム画面に追加」で完全オフライン PWA 化可能）
- **Mac / Windows**: **Chrome / Edge**

### 初回セットアップ
1. デプロイ先 URL（例: `https://<your-railway-domain>/`）を開き、Basic認証でログインする
2. 画面下の **⚙️ 設定** タブで、自分の Moser アカウントの **`m1_user_id`**（整数、`0` はゲスト）を入力して **「m1_user_id を保存」**
   - ※ `m1_user_id` はブラウザの `localStorage` にのみ保存され、外部サーバーへは一切送信されません
3. 時計が他のスマホの公式アプリに接続していないことを確認し、右上の **「BLE接続」** → `MOSER 2` を選択

### iPhone ホーム画面アイコン（ショートカット連携）
Bluefy の公式 URL スキームを使い、iPhone 標準の **ショートカット** アプリで **「URLを開く」** → **「ホーム画面に追加」** を作ると 1タップ起動できます：

```text
# 通常起動
bluefy://open?url=https://<your-railway-domain>/

# +15分後アラーム2 専用アイコン
bluefy://open?url=https://<your-railway-domain>/?in=15
```

---

## 🚀 Railway へのプライベートデプロイ手順

1. **Railway** で `New Project` → `Deploy from GitHub Repo` → 本リポジトリを選択
2. **Variables** タブで以下を設定（未設定のままでは `503` でロックされる安全設計）：
   - **プライベート運用（推奨）**: `AUTH_USER` / `AUTH_PASS` を設定（Basic認証保護）
   - **公開運用したい場合**: `PUBLIC_MODE=true` を設定（Basic認証なしで静的アプリを公開。安全のため、公開モードではサーバー側の `OPENAI_API_KEY` は自動的に無効化され、ローカル解析のみで動作します）
   - `OPENAI_API_KEY`: OpenAI API キー（任意・Basic認証有効時のみ動作。自然言語欄が **✨ ChatGPT** モードに）
   - `OPENAI_MODEL`: 使用モデル（任意・デフォルト `gpt-6-luna`）
3. **Settings → Networking → Generate Domain** で HTTPS ドメインを発行
4. **Settings → Source / Deploy → Wait for CI** を **ON** にする（GitHub Actions の `CI` が成功したコミットのみ自動デプロイされます）

---

## 📂 リポジトリ構成

| ファイル | 役割 |
| :--- | :--- |
| `index.html` | 単一ファイルのスタンドアロン Web Bluetooth アプリ本体（UI + `MoserBLE` ドライバ + 37都市テーブル + 自然言語パーサー） |
| `sw.js` | オフライン動作のための Service Worker（Network-first + Cache fallback）。更新時は `CACHE_NAME` をインクリメントすること |
| `manifest.json` / `icon.svg` | PWA マニフェストおよびミニマル・フュメ文字盤アイコン |
| `serve.mjs` | 依存ゼロの Node.js Basic認証付き静的配信サーバー（`/health` のみ無認証、それ以外は `AUTH_USER`/`AUTH_PASS` 必須の Fail-Closed 設計） |
| `test.mjs` | CI 自動テスト（JS構文、`index.html` の `fetch()` 非使用確認、`503`/`401`/`200`/`404` 検証） |
| `.github/workflows/ci-deploy.yml` | GitHub Actions CI（push / PR ごとに構文チェック＋`npm test`） |
| `docs/architecture.svg` | README 用アーキテクチャ図解イラスト |

> **セキュリティ原則**: `config.json`, `ble_scan.json`, `gatt_dump.json`, `*.py` 等の個人・ローカル調査ファイルは `.gitignore` で除外しており、リポジトリには個人IDや時計のMACアドレスを一切含めない運用とします。

---

## 🤖 AI エージェント引き継ぎ用・完全技術仕様（BLE GATT Protocol）

別の AI エージェントや開発者がゼロから完璧に引き継げるよう、実機検証済みの BLE プロトコル仕様とブラウザ固有の注意点をすべて記載します。

### 1. BLE 通信シーケンス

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

  Note over App,Watch: 状態・都市・アラーム読み取り（すべて Write → Wait 80ms → GATT Read）
  App->>Watch: Write ...ecdd: [0x20] → Read (UTC RTC)
  App->>Watch: Write ...ecdd: [0x21] → Read (24H, DST, Active City)
  App->>Watch: Write ...ecd8: [0x05] → Read (Home + GMT 1..5)
  App->>Watch: Write ...ecd9: [0xA0] → Read (12B: Alarm 1 & 2)

  Note over App,Watch: アラーム書き込み（Notify で 0xAA ACK を待機）
  App->>Watch: startNotifications(...ecd9)
  App->>Watch: Write ...ecd9: [index, hour, minute, repeat_mask, enabled]
  Watch-->>App: Notify ...ecd9: [0xAA]
```

### 2. GATT Service & Characteristic 一覧

- **Primary Custom Service UUID**: `9b898526-b17d-4048-96d8-a84da9733dd1`
- **Battery Service UUID**: `0000180f-0000-1000-8000-00805f9b34fb` (Char: `00002a19-0000-1000-8000-00805f9b34fb`, 1B `uint8` 0..100%)
- **OTA Service (DO NOT WRITE)**: `00002760-08c2-11e1-9073-0e8ac72e1001`（Ambiq 系ファームウェア更新用。絶対に書き込まないこと）
- **Advertising**: デバイス名は `MOSER 2` 等（`namePrefix: "MOSER"`）。Manufacturer ID `0x61C2` のペイロード末尾6バイトが時計の MAC アドレス。OS ペアリング不要で直接 GATT 接続可能。

| Characteristic UUID | 役割 | Read / Write フォーマット |
| :--- | :--- | :--- |
| `...a1fd40bcecda` (`ecda`) | **ハンドシェイク認証** | Notify 有効化 → Write **5B** `[0xBD, u32_be(m1_user_id)]`（ゲストは `0xFFFFFFFE`）。Notify で `0xAA` が返れば認証成功、`0xE1` は ID 不一致。 |
| `...a1fd40bcecd9` (`ecd9`) | **アラーム 1 & 2** | **Read**: Write `[0xA0]` → GATT Read **12B**（6B × 2件: `[index, hour, minute, repeat_mask, enabled, 0x00]`）。<br>**Write**: Notify 有効化 → Write **5B** `[index, hour(0-23), minute(0-59), repeat_mask, enabled(0/1)]` → Notify `0xAA`。 |
| `...a1fd40bcecd8` (`ecd8`) | **GMT 都市（最大6都市）** | **Read**: Write `[0x05]` → GATT Read `[0x15, ts(4B BE), c0(Home), c1, c2, c3, c4, c5]`（空きスロットは `0xFF`）。<br>**Write**: Write **11B** `[0x15, unix_ts(4B BE), c0, c1, c2, c3, c4, c5]`。 |
| `...a1fd40bcecd5` (`ecd5`) | **RTC 時刻同期・24H・DST** | **RTC 同期**: Write **6B** `[year-2000, month(1-12), day(1-31), utc_hour, utc_min, utc_sec]`。<br>**24時間表示**: Write **2B** `[0x24, 1(24H) or 0(12H)]`。<br>**Auto DST**: Write **2B** `[0x25, 1(ON) or 0(OFF)]`。 |
| `...a1fd40bcecdd` (`ecdd`) | **時計ステータス・設定読取** | **Watch Status**: Write `[0x20]` → GATT Read（`bytes[2..7]` が UTC RTC `[y-2000, m, d, H, M, S]`）。<br>**User Settings**: Write `[0x21]` → GATT Read（`byte[8]`=24H, `byte[9]`=DST, **`byte[17]`=現在表示中のアクティブ都市 index**）。 |

### 3. 実装上ハマりやすい重要仕様（引き継ぎ必須事項）

1. **アラームの曜日ビットマスク (`repeat_mask`)**
   - `bit 0 = Sun`, `bit 1 = Mon`, `bit 2 = Tue`, `bit 3 = Wed`, `bit 4 = Thu`, `bit 5 = Fri`, `bit 6 = Sat`
   - 毎日 = `0x7F` / 平日 = `0x3E` / 週末 = `0x41`
   - `repeat_mask == 0` の場合、公式仕様上 `enabled` が `0` になるため、クイック相対アラーム（`+N分`）は `0x7F`（全曜日）で書き込む。
2. **「Home 都市」と「現在表示中のアクティブ都市」の違い**
   - `...ecd8 (0x05)` の `byte[5]` は **Home 都市**、`...ecdd (0x21)` の `byte[17]` が **時計が現在表示している都市**。
   - **重要**: BLE プロトコルには「Home を変えずに現在表示中の都市だけを切り替える」コマンドが存在しない（時計本体のプッシャー操作のみ）。
   - 相対時間アラーム（`+N分後`）は **必ず `active_city`（`byte[17]`）のタイムゾーン＋時計の UTC RTC 基準で計算する** こと（さもないと Home と表示都市が違う時にアラームが 1時間ズレて鳴らない）。
3. **Bluefy (iOS) 互換性の必須ルール**
   - `writeValueWithResponse()` が未実装な場合があるため、必ず `writeChar()` ラッパーで `writeValue()` へフォールバックすること。
   - iOS CoreBluetooth は並列 GATT 呼び出し（`Promise.all`）に弱いため、読み書きはすべて **直列（`await` を順に実行）** にし、`connect()` / `getPrimaryService()` / `getCharacteristic()` 間に 250〜400ms の待機を入れること。
   - Bluefy は Error オブジェクトではなく数値や文字列で reject することがあるため、`formatErr(e)` で安全に文字列化すること。
   - Battery Service 等の標準 UUID も数値 `0x180F` ではなく 128-bit 小文字文字列 `"0000180f-0000-1000-8000-00805f9b34fb"` を使うこと。
4. **オフラインキャッシュ更新ルール**
   - `index.html` 等を変更したら、必ず `sw.js` の `CACHE_NAME`（例: `moser-offgrid-v1.7` → `v1.8`）を上げること。

---

## 🧪 ローカル開発 & テスト

```bash
# 1. CI テストを実行（構文チェック + Fail-Closed 503 + Basic Auth 401/200/404）
npm test

# 2. ローカルで Basic 認証付きサーバーを起動して確認
PORT=8765 AUTH_USER=dev AUTH_PASS=devpass npm start
# → Chrome で http://localhost:8765 を開く
```
