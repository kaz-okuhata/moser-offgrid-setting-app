# moser-offgrid-setting-app (`v0.5`)

> [!WARNING]
> **ご注意（非公式アプリ・自己責任でのご利用について）**
> - 本アプリおよび本リポジトリは **H. Moser & Cie. および Sequent の公式アプリではありません**（両社とは一切関係のない非公式の個人開発プロジェクトです）。
> - あくまでも **作成者自身の利便性向上のために個人で作成・公開しているもの** です。
> - 本ソフトウェアの利用によって生じた時計の不具合・データ損失・その他いかなる損害についても作成者は責任を負いかねます。**ご利用はすべて自己責任** にてお願いいたします。

> **Language / 言語**: **日本語** | [English](./README.en.md)
> **構成**: `web/`（Webアプリ版 `v0.5`） / `mobile/`（Flutter iOS & Android ネイティブ版 `v0.5`）

<p align="center">
  <img src="./docs/architecture.svg" alt="Moser Off-Grid Serverless Web BLE Architecture" width="100%" />
</p>

**H. Moser & Cie. Streamliner Off-Grid（Calibre D10 / Sequent 基盤）** を、公式アプリなし・バックエンド不要・オフライン環境でもスマホや PC から直感的に操作できる **スタンドアロン Web Bluetooth PWA** です。

---

## 主な機能（Web版 v0.5）

<p align="center">
  <img src="./docs/ui-overview.svg" alt="Moser Off-Grid v2.2 UI/UX Design System" width="100%" />
</p>

| カテゴリ | できること |
| :--- | :--- |
| **クイック Alarm 2** | 1〜120分のムード付きスライダー（休憩・料理・パワーナップ・集中タイム等）・**ChatGPT（`gpt-6-luna`）自然言語コマンド**（オフライン時はローカル正規表現パーサーへ自動フォールバック）・URLディープリンク（`?in=15` / `?q=20分後`） |
| **UI / UX & 演出** | ミニマルなフュメアナログ文字盤＋デジタル時刻表示（ケース・ベルトなし）・3種のフュメカラー（**Funky Blue / Cosmic Green / Fiery Red**・設定タブ＆文字盤タップで切替）・**案CカスタムSVGアイコン全面採用（システム絵文字 0個）**・設定書き込み成功時のみ鳴る**完了音（Web Audio・完全オフライン動作）＋画面全体の光＋SVGスパークル演出** |
| **6言語完全対応** | **日本語 (JA) / English (EN) / Français (FR) / Deutsch (DE) / Italiano (IT) / Español (ES)**。静的UIだけでなく、BLE接続ステップ（`1/5`〜`5/5`）・完了通知・エラー・時刻ズレ警告・ChatGPTの返答言語まで全92キーを完全ローカライズ |
| **アラーム 1 & 2 詳細** | Alarm 1・2 の時刻（`HH:MM`）、繰り返し曜日（日〜土／毎日／平日／週末）、ON/OFF の読み取り＆書き込み |
| **GMT / タイムゾーン** | 全37都市対応。Home（基準都市）＋ GMT 1〜5 の最大6都市の読み取り・編集・`↑Home` 入替・**「スマホの現在都市をHomeに設定」** |
| **時計の基本設定** | 24時間表示（12H/24H）切替、Auto DST（サマータイム自動調整）切替、内部時刻（UTC RTC）同期、完了音 ON/OFF、バッテリー残量確認 |
| **完全オフライン PWA** | Service Worker（`sw.js`）により、一度ロードすれば機内モード（Bluetooth ON）や圏外でもそのまま動作 |
| **セキュア配信** | `serve.mjs` による **Fail-Closed Basic認証**（環境変数未設定時は `503` で自動ロック）、任意公開の `PUBLIC_MODE=true`（AIは自動無効化）、GitHub Actions CI |

---

## システム構成図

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

  RW -. "HTTPS (初回ロード)" .-> SW
  UI -. "AI JSON (オンライン時のみ)" .-> RW
  UI <== "Web Bluetooth API\n(Direct GATT)" ==> BLE
```

---

## 使い方（エンドユーザー向け）

### 対応ブラウザ
- **iPhone (iOS)**: 無料ブラウザアプリ **[Bluefy](https://apps.apple.com/app/bluefy-web-ble-browser/id1492822055)**（iOS Safari は Web Bluetooth 非対応のため）
- **Android**: 標準 **Chrome**（「ホーム画面に追加」で完全オフライン PWA 化可能）
- **Mac / Windows**: **Chrome / Edge**

### 初回セットアップ
1. デプロイ先 URL（例: `https://<your-railway-domain>/`）を開き、Basic認証でログインする
2. 画面下の **設定** タブで、自分の Moser アカウントの **`m1_user_id`**（整数、`0` はゲスト）を入力して **「m1_user_id を保存」**
   - ※ `m1_user_id` はブラウザの `localStorage` にのみ保存され、外部サーバーへは一切送信されません
3. 時計が他のスマホの公式アプリに接続していないことを確認し、右上の **「BLE接続」** → `MOSER 2` を選択

### `m1_user_id` の調べ方 & ゲストモード（`0`）の条件

`m1_user_id` は Moser 公式アプリの画面上には表示されない内部整数 ID です。

- **ゲストモード（`0`）について**:
  - 時計が **未紐付け状態**（工場出荷リセット直後、または公式アプリで時計の登録を解除した状態）であれば、ID を調べずに **`0`**（内部的に `0xFFFFFFFE` を送信）でそのまま接続できます。
  - 公式アプリを使わず本 Web アプリ単独で運用する場合は、このゲストモード（`0`）を使うと ID 調査の手間自体が不要になります（ただし公式アプリとは併用できません）。
  - **すでに公式アプリとペアリング済みの時計** では、時計本体にアカウントの `m1_user_id` が記憶されているため、`0` を送ると `0xE1`（認証エラー）になります。公式アプリと併用したい場合は、以下のいずれかで一度だけ自分の `m1_user_id` を調べて入力してください。
- **方法 A：iPhone の Bluetooth ログ（`.pklg`）から取得**
  1. Apple 公式の「Bluetooth for iOS」ログプロファイルを iPhone にインストールし、公式 Moser アプリで時計に1回接続する
  2. iPhone で `sysdiagnose`（音量上下＋サイドボタン同時押し）を取得し、Mac へ AirDrop
  3. 展開したフォルダ内の `.pklg` に対して以下を実行すると、`0xBD` ハンドシェイクから `m1_user_id` を自動抽出できます：
     ```bash
     python3 -c 'import glob,re,struct; [print(f, struct.unpack(">I", m.group(1))[0]) for f in glob.glob("**/*.pklg", recursive=True) for m in re.finditer(rb"\xbd(.{4})", open(f,"rb").read()) if struct.unpack(">I", m.group(1))[0] < 10_000_000]'
     ```
- **方法 B：Android の HCI スヌープログ（`btsnoop_hci.log`）から取得**
  1. 「開発者向けオプション」→「Bluetooth HCI スヌープログを有効にする」を ON にし、公式 Moser アプリで時計に1回接続する
  2. `adb bugreport` 等で取得した `btsnoop_hci.log` から、上記と同様に `0xBD` に続く 4バイト（Big-Endian）を 10進数に変換する

### iPhone ホーム画面アイコン（ショートカット連携）
Bluefy の URL スキームを使い、iPhone 標準の **ショートカット** アプリで **「URLを開く」** → **「ホーム画面に追加」** を作ると 1タップ起動できます：

```text
# 通常起動
bluefy://open?url=https://<your-railway-domain>/

# +15分後アラーム2 専用アイコン
bluefy://open?url=https://<your-railway-domain>/?in=15
```

---

## Railway デプロイ手順 & セキュリティ設計

1. **Railway** で `New Project` → `Deploy from GitHub Repo` → 本リポジトリを選択
2. **Variables** タブで運用モードに応じて設定：

| 運用モード | 環境変数 | 静的アプリ配信 | `/api/ai-parse` (OpenAI) |
| :--- | :--- | :--- | :--- |
| **ロック状態（初期値）** | 未設定 | `503 Service Locked`（Fail-Closed） | 無効 |
| **プライベート運用（推奨）** | `AUTH_USER` + `AUTH_PASS` | Basic認証で保護（`401` / `200`） | `OPENAI_API_KEY` 設定時のみ有効 |
| **公開静的運用** | `PUBLIC_MODE=true`（認証なし） | 誰でも利用可能（`200`） | **強制無効（`501`）** ※APIキー保護のため |

- 任意変数:
  - `OPENAI_API_KEY`: OpenAI API キー（Basic認証有効時のみ稼働）
  - `OPENAI_MODEL`: 使用モデル（デフォルト `gpt-6-luna`）
3. **Settings → Networking → Generate Domain** で HTTPS ドメインを発行
4. **Settings → Source / Deploy → Wait for CI** を **ON** にする（GitHub Actions の `CI` が通過したコミットのみ自動デプロイ）

---

## リポジトリ構成

| パス | 役割 |
| :--- | :--- |
| `web/index.html` | **Webアプリ版 (`v0.5`)** 本体（UI + `MoserBLE` ドライバ + 37都市テーブル + 6言語 `I18N` 92キー + 案CカスタムSVG + Web Audio 完了音 + ローカル自然言語パーサー） |
| `web/sw.js` | オフライン動作のための Service Worker（Network-first + Cache fallback、`/api/*` はキャッシュ除外）。更新時は `CACHE_NAME` を必ずインクリメント |
| `web/manifest.json` / `web/icon.svg` | PWA マニフェストおよびミニマル・フュメ文字盤アイコン |
| `web/serve.mjs` | 依存ゼロの Node.js 静的配信＋Optional AIプロキシサーバー（`/health` のみ無認証、Fail-Closed Basic認証、`PUBLIC_MODE` 対応） |
| `web/test.mjs` | CI 自動テスト（`manifest.json`、inline JS 構文、`fetch()` 先制限、Fail-Closed `503`、Basic Auth `401`/`200`/`404`、AI `501`、`PUBLIC_MODE` での APIキー非露出検証） |
| `package.json` | ルートエントリポイント（`npm start` → `node web/serve.mjs`、`npm test` → `node web/test.mjs`、version `0.5.0`） |
| `.github/workflows/ci-deploy.yml` | GitHub Actions CI（push / PR ごとに `node --check` + `npm test`） |
| `docs/architecture.svg` / `docs/ui-overview.svg` | システム構成図・UI/UX デザインシステム図解イラスト（`v0.5`） |
| `README.md` / `README.en.md` | 日本語 / 英語の完全引き継ぎドキュメント |
| `mobile/` | **iOS & Android ネイティブ版 (`v0.5`, Flutter)**：`flutter_blue_plus` による直接 BLE 接続、ミニマル・フュメ文字盤 `CustomPainter`、案C SVG アイコン、6言語完全対応、**BYOK マルチAI対応（OpenAI / Gemini / Claude / Custom＋Keychain/Keystore 暗号化保存＋オフライン自動フォールバック）**、37都市タイムゾーン、`flutter test` 完備 |

> **プライバシー原則**: `config.json`, `ble_scan.json`, `gatt_dump.json`, `*.py` 等の個人・ローカル調査ファイルは `.gitignore` で除外し、追跡対象ファイルには個人の `m1_user_id`・時計の MAC アドレス／末尾4桁・個人デプロイ URL を一切含めません。

---

## AI エージェント・開発者向け 100% 引き継ぎ技術仕様

別の AI エージェントや開発者がゼロから迷わず引き継げるよう、実機検証済みの BLE プロトコル・UI設計の不変条件・ブラウザ固有の落とし穴をすべて網羅します。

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

  Note over App,Watch: 状態・都市・アラーム読み取り（すべて直列: Write → Wait 80ms → GATT Read）
  App->>Watch: Write ...ecdd: [0x20] → Read (UTC RTC)
  App->>Watch: Write ...ecdd: [0x21] → Read (24H, DST, Active City[17])
  App->>Watch: Write ...ecd8: [0x05] → Read (Home + GMT 1..5)
  App->>Watch: Write ...ecd9: [0xA0] → Read (12B: Alarm 1 & 2)

  Note over App,Watch: アラーム書き込み（Notify で 0xAA ACK を待機 → 成功時のみ完了音＆光）
  App->>Watch: startNotifications(...ecd9)
  App->>Watch: Write ...ecd9: [index, hour, minute, repeat_mask, enabled]
  Watch-->>App: Notify ...ecd9: [0xAA]
```

### 2. GATT Service & Characteristic 一覧

- **Primary Custom Service UUID**: `9b898526-b17d-4048-96d8-a84da9733dd1`
- **Battery Service UUID**: `0000180f-0000-1000-8000-00805f9b34fb`（Char: `00002a19-0000-1000-8000-00805f9b34fb`, 1B `uint8` 0..100%）
- **OTA Service（絶対書込禁止）**: `00002760-08c2-11e1-9073-0e8ac72e1001`（Ambiq 系ファームウェア更新用）
- **Advertising**: デバイス名は `MOSER ...`（`filters: [{ namePrefix: "MOSER" }]`）。Manufacturer ID `0x61C2` の末尾6バイトが時計 MAC。OS ペアリング不要で直接 GATT 接続可能。

| Characteristic UUID | 役割 | Read / Write フォーマット |
| :--- | :--- | :--- |
| `...a1fd40bcecda` (`ecda`) | **ハンドシェイク認証** | Notify 有効化 → Write **5B** `[0xBD, u32_be(m1_user_id)]`（ゲストは `0xFFFFFFFE`）。Notify `0xAA` で成功、`0xE1` は ID 不一致、`0xF0` はペアリング要求。 |
| `...a1fd40bcecd9` (`ecd9`) | **アラーム 1 & 2** | **Read**: Write `[0xA0]` → GATT Read **12B**（6B × 2件: `[index, hour, minute, repeat_mask, enabled, 0x00]`）。<br>**Write**: Notify 有効化 → Write **5B** `[index, hour(0-23), minute(0-59), repeat_mask, enabled(0/1)]` → Notify `0xAA`。 |
| `...a1fd40bcecd8` (`ecd8`) | **GMT 都市（最大6都市）** | **Read**: Write `[0x05]` → GATT Read `[0x15, ts(4B BE), c0(Home), c1, c2, c3, c4, c5]`（空きは `0xFF`）。<br>**Write**: Write **11B** `[0x15, unix_ts(4B BE), c0, c1, c2, c3, c4, c5]`。 |
| `...a1fd40bcecd5` (`ecd5`) | **RTC 同期・24H・DST** | **RTC 同期**: Write **6B** `[year-2000, month(1-12), day(1-31), utc_hour, utc_min, utc_sec]`。<br>**24時間表示**: Write **2B** `[0x24, 1(24H) or 0(12H)]`。<br>**Auto DST**: Write **2B** `[0x25, 1(ON) or 0(OFF)]`。 |
| `...a1fd40bcecdd` (`ecdd`) | **時計ステータス・設定** | **Watch Status**: Write `[0x20]` → GATT Read（`bytes[2..7]` が UTC RTC `[y-2000, m, d, H, M, S]`）。<br>**User Settings**: Write `[0x21]` → GATT Read（`byte[8]`=24H, `byte[9]`=DST, **`byte[17]`=現在表示中のアクティブ都市 index**）。 |

### 3. GMT 都市インデックス一覧（全37都市）

`0:HAWAII`, `1:ANCHORAGE`, `2:LOS ANGELES`, `3:DENVER`, `4:MEXICO CITY`, `5:CHICAGO`, `6:BOGOTA`, `7:NEW YORK`, `8:TORONTO`, `9:LA PAZ`, `10:SAO PAULO`, `11:S. GEORGIA`, `12:AZORES`, `13:LONDON`, `14:SCHAFFHAUSEN`, `15:PARIS`, `16:BERLIN`, `17:MILAN`, `18:MADRID`, `19:CAIRO`, `20:ISTANBUL`, `21:MOSCOW`, `22:DUBAI`, `23:KARACHI`, `24:DELHI`, `25:DHAKA`, `26:BANGKOK`, `27:SINGAPORE`, `28:HONG KONG`, `29:TAIPEI`, `30:BEIJING`, `31:TOKYO`, `32:SEOUL`, `33:SYDNEY`, `34:NOUMEA`, `35:AUCKLAND`, `36:APIA`

### 4. 実装上ハマりやすい重要仕様・不変条件（引き継ぎ必須）

1. **公式アプリで入力する「時計の4桁番号」が不要な理由（`m1_user_id` との違い）**
   - 公式アプリでペアリング時に時計画面へ表示される4桁の英数字は **Bluetooth の暗証番号（PIN）ではなく、時計の BLE MAC アドレス末尾4桁**（Advertising の Manufacturer ID `0x61C2` 末尾6バイトの一部）。
   - 公式アプリは OS の機器選択画面を出さずにバックグラウンドで自動接続するため、周囲の個体から本人の時計を自動判別するフィルタとして4桁番号を使っていたに過ぎない。
   - **時計本体（Calibre D10）が BLE 通信上で実際に認証チェックするのは `...ecda` の `0xBD` ハンドシェイクで送る `m1_user_id` のみ**。本 Web アプリは Web Bluetooth のブラウザ標準ピッカーで `MOSER` を手動選択するため4桁番号は一切不要で、`m1_user_id`（未紐付け・ゲスト時は `0`）の設定だけでどの Moser Off-Grid 個体にも接続できる。
2. **アラーム曜日ビットマスク (`repeat_mask`)**
   - `Sun=bit0 .. Sat=bit6`（毎日 `0x7F` / 平日 `0x3E` / 週末 `0x41`）。
   - `repeat_mask == 0` だと `enabled` が `0` になるため、クイック相対アラーム（`+N分`）は `0x7F` で書き込む。
3. **「Home 都市」と「現在表示中のアクティブ都市」の違い**
   - `...ecd8 (0x05)` の `byte[5]` が **Home 都市**、`...ecdd (0x21)` の `byte[17]` が **現在表示中の都市**。
   - BLE には「Home を変えずに表示都市だけを切り替える」コマンドは存在しない（本体プッシャーのみ）。
   - 相対時間アラーム（`+N分後`）は **必ず `active_city`（`byte[17]`）のタイムゾーン＋時計の UTC RTC 基準で計算する** こと（旅行中に Home と表示都市が異なると 1時間ズレて鳴らない）。
4. **Bluefy (iOS) 互換性の必須ルール**
   - `writeValueWithResponse()` 未実装対策として、必ず `writeChar()` で `writeValue()` へフォールバックすること。
   - iOS CoreBluetooth は並列 GATT 呼び出し（`Promise.all`）に弱いため、読み書きはすべて **直列 `await`** とし、`connect()` / `getPrimaryService()` / `getCharacteristic()` 間に 250〜400ms の待機を維持すること。
   - 標準 UUID も数値 `0x180F` ではなく 128-bit 小文字文字列 `"0000180f-0000-1000-8000-00805f9b34fb"` を使うこと。
   - Bluefy は数値や文字列で reject することがあるため `formatErr(e)` と `[${currentStep}]` を維持すること。
5. **OpenAI `gpt-6-luna` の注意点**
   - `serve.mjs` の `/api/ai-parse` は **`temperature` パラメータを送信しない** こと（`gpt-6-luna` 等のモデルでエラーになるため）。
   - リクエストに `lang` を渡し、選択中の言語で `summary` を返させる。
6. **UI / UX の確定方針（意図的な設計のため戻さないこと）**
   - 時計表示は **ミニマルな円形フュメ文字盤＋デジタル表示のみ**（Apple Watch 風のケース・ベルト・プッシャーは描かない）。
   - クイック画面のワンタッププリセット群（`+5/+10/...`）は廃止済み（スライダー＋自然言語のみ）。
   - フュメカラー切替は **設定タブ内** に配置（トップバーに色ドットを置くと BLE 接続状態と誤認されるため）。
   - 画面内のアイコンはすべて **案CカスタムSVG** とし、システム絵文字を混入させないこと。
   - 完了音＋光＋スパークルは **時計への書き込み成功時のみ** 発火する（読み取りやエラー時は鳴らさない）。
   - バージョン表示は設定タブ最下部に控えめに配置する。
7. **オフラインキャッシュ更新ルール**
   - `web/index.html` を変更したら必ず `web/sw.js` の `CACHE_NAME`（現在 `moser-offgrid-web-v0.5`）をインクリメントすること。

---

## ローカル開発 & テスト

### Web版 (`web/`)
```bash
# 1. 構文チェック & CI 自動テスト（Fail-Closed 503 / Basic Auth / PUBLIC_MODE / AI）
node --check web/serve.mjs && node --check web/sw.js && node --check web/test.mjs && npm test

# 2. ローカルで Basic 認証付きサーバーを起動して確認
PORT=8765 AUTH_USER=dev AUTH_PASS=devpass npm start
# → Chrome で http://localhost:8765 を開く
```

### iOS / Android ネイティブ版 (`mobile/`, Flutter)
```bash
cd mobile
flutter pub get
flutter analyze
flutter test

# Android 実機ビルド / APK 作成
flutter build apk --release

# iOS 実機ビルド（Xcode がインストールされた Mac 上で実行）
flutter build ios --release
```
> GitHub Actions CI（`.github/workflows/ci-deploy.yml`）では push ごとに **Web版テスト・Flutter 静的解析＆テスト・Android/iOS ビルド検証** を自動実行します。
> バージョンタグ（例: `git tag v0.5 && git push origin v0.5`）をプッシュすると、`.github/workflows/release.yml` が **GitHub Releases** を自動作成し、スマホからそのままダウンロードできる `.apk` を添付します。

---

## ライセンス

[MIT License](./LICENSE) — 個人利用・改変・再配布は自由ですが、**無保証（AS IS）・自己責任** でのご利用となります。
