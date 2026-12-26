# Off-Grid+ (`offgrid-plus` · `v1.1.1`)

> [!WARNING]
> **ご注意（非公式アプリ・自己責任でのご利用について）**
> - 本アプリおよび本リポジトリは **H. Moser & Cie. および Sequent の公式アプリではありません**（両社とは一切関係のない非公式の個人開発プロジェクトです）。
> - あくまでも **作成者自身の利便性向上のために個人で作成・公開しているもの** です。
> - 本ソフトウェアの利用によって生じた時計の不具合・データ損失・その他いかなる損害についても作成者は責任を負いかねます。**ご利用はすべて自己責任** にてお願いいたします。

> **Language / 言語**: **日本語** | [English](./README.en.md)
> **アプリ名**: `Off-Grid+`（Calibre D10 Companion）
> **構成**: [`web/`](./web)（Webアプリ版 `v1.1.0`） / [`mobile/`](./mobile)（Flutter iOS & Android ネイティブ版 `v1.1.1+1`）
> **App Store**: **[App Store で Off-Grid+ をダウンロード](https://apps.apple.com/app/id6850928474)**（`main` = 公開中 `v1.1.0` · 本ブランチ = 次期 `v1.1.1+1`）

<!-- Quick Navigation Menu -->
| ドキュメント | ページ内メニュー | リソース & リリース |
| :--- | :--- | :--- |
| [日本語 README](./README.md) · [English](./README.en.md) | [v1.1.1 新機能ハイライト](#whats-new-in-v111--開くだけで繋がり旅と精度を見守るスマートコンパニオン) · [v1.1.0 ハイライト](#whats-new-in-v110--腕元の高級時計を-iphone-全体へ拡張) | [紹介ページ & 26秒デモ動画 (LP)](https://kaz-okuhata.github.io/offgrid-plus/) · [App Store](https://apps.apple.com/app/id6850928474) |
| [サポート / FAQ](./SUPPORT.md) · [プライバシー](./PRIVACY.md) | [オンデバイス自然語](#オンデバイス自然語コマンドガイドaiapiキー不要完全オフライン) · [使い方 & ゲストモード](#使い方エンドユーザー向け) | [Web 版 (`web/`)](./web) · [モバイル版 (`mobile/`)](./mobile) |
| [ライセンス (AGPL-3.0)](./LICENSE) | [システム構成](#システム構成図) · [ファイルマップ](#リポジトリ構成全ファイルマップ) · [引き継ぎ仕様](#ai-エージェント開発者向け-100-引き継ぎ技術仕様) | [図解 (`docs/`)](./docs) · [Releases (APK)](https://github.com/kaz-okuhata/offgrid-plus/releases) |

<p align="center">
  <img src="./docs/v1.1-widget-live-activity.svg" alt="Off-Grid+ v1.1.0 — Dynamic Island, Linear Power Reserve Live Activity, Home & Lock Widgets, Solar Horizon & Voice-First" width="100%" />
</p>

<p align="center">
  <a href="https://apps.apple.com/app/id6850928474"><strong> App Store でダウンロード</strong></a>
  &nbsp;·&nbsp;
  <a href="https://kaz-okuhata.github.io/offgrid-plus/"><strong>紹介ページ &amp; 26秒デモ動画を見る</strong></a>
  &nbsp;·&nbsp;
  <a href="https://github.com/kaz-okuhata/offgrid-plus/releases/latest"><strong>Android 版 APK</strong></a>
</p>

**H. Moser & Cie. Streamliner Off-Grid（Calibre D10 / Sequent 基盤）** を、公式アプリなし・バックエンド不要・完全オフラインで操作できる **ネイティブ iOS / Android アプリ（Flutter）＋ セルフホスト Web Bluetooth PWA** スイートです。

---

## What's New in `v1.1.1` — 開くだけで繋がり、旅と精度を見守るスマートコンパニオン

<p align="center">
  <img src="./docs/v1.1.1-smart-companion.svg" alt="Off-Grid+ v1.1.1 — Silent Auto-Connect, Flight Arrival & Timezone Auto-Suggest, Chronometer Precision & Power Reserve Telemetry" width="100%" />
</p>

> **操作を意識させない軽快さと、スイス天文台計器のような知性を手のひらに。**  
> `v1.1.1+1` では、日々の「接続する」「旅先で時差を合わせる」「時計の調子を確かめる」という3つの瞬間を、電池消費とプライバシーを守りながら極限までシームレスに進化させました。

| | 新機能 | 体験のポイント |
| :--- | :--- | :--- |
| **01** | **起動時サイレント自動接続（電池消費最小設計）** | アプリを開く／バックグラウンドから戻るだけで、前回ペアリング済みの時計へフルスキャンなしの高速ダイレクト再接続（デフォルト ON）。待機中は BLE を自然に切断して時計バッテリーを守り、時計が近くにない時もエラーポップアップを出さず静かに待機します。 |
| **02** | **フライト到着・タイムゾーン自動提案＆着陸通知** | 時差のある都市へ到着すると、OS のタイムゾーン変化を自動検知して全タブ最上部に高コントラストのフュメ提案バナーを表示し、**1タップで現地都市を Home に切替＋時刻同期**。さらに設定で **「タイムゾーン変更を通知」**（デフォルト OFF）を ON にすれば、アプリを開いていないときも着陸後のタイムゾーン変更をローカル通知します。iOS は連続 GPS を使わない基地局切替、Android は OS のタイムゾーン変更を使い、位置座標は保存しません。 |
| **03** | **クロノメーター精度＆バッテリー履歴（天文台ログ）** | 時計に接続・時刻同期するたびに、内部時刻のズレ（RTC ドリフト）とバッテリー残量を端末内へ自動記録（最大90件・完全オフライン）。設定タブのスイス計器風カードに **最新ズレ・平均誤差・推定日差（`s/d`）・バッテリー推定残日数** と 2 本のカスタムスパークラインを美しく描画し、愛機のコンディションをひと目で把握できます。 |
| **04** | **GMT 昼夜＆営業時間表示・3D 天球儀 Watch Passport** | GMT タブの各都市に **NOAA 実測の昼夜アイコン（太陽／月）と現地ビジネス時間帯（9:00–18:00）ドット** を追加。Home 都市切替のたびに都市と大圏フライト距離（**`km / mi` 切替**・最大 2,000 件／50 年分）を自動記録し、指で 360° 回転＆ピンチズームできる **3D アンティーク天球儀＋ソフト・トワイライト昼夜影＋季節星座＋今日のムーンフェイス** 付きの **「Annual Journey Card（`Fumé` / `Noir` 装丁）」** を 3× 高精細 PNG で保存・共有できます。 |

<p align="center">
  <img src="./docs/v1.1.1-watch-passport.svg?v=3" alt="Off-Grid+ v1.1.1 Watch Passport — Interactive 3D Celestial Globe, Antique Moon Face, Fumé & Noir Annual Journey Cards, GMT Day/Night" width="100%" />
</p>

> **世界限定 2,000 本（Blue PVD 1,000 本 · Black PVD 1,000 本）のオーナーへ贈る、10 年先まで色褪せない旅のアーカイブ。**  
> 衛星写真も通信も使わず、漆黒エナメルと燻し銀の 6 大陸・大気越しに溶け込むソフトな昼夜半影・宇宙へせり上がる立体フライトアークを完全オフラインで 120fps 描画。左のリアルタイム文字盤と右のアンティーク・ムーンフェイスが左右対称に並び、過去の各フライトには「その日の夜に浮かんでいた月」まで静かに刻まれます。

### プラットフォーム別バージョン・機能対応表（iOS / Android / Web）

iOS・Android は同じ Flutter コードベース（`1.1.1+1`）で **アプリ内の全機能が 100% 揃っています**。OS 固有のシステム連携（Live Activity / ウィジェット / 通知トリガー）の違いは以下のとおりです。

| 機能カテゴリ | iOS (`v1.1.1+1`) | Android (`v1.1.1+1`) | Web (`v1.1.0`) | 違い・補足 |
| :--- | :---: | :---: | :---: | :--- |
| **BLE 接続・ハンドシェイク・自動再接続** | ✅ | ✅ | ✅ *(手動)* | iOS/Android とも起動時サイレント自動接続対応。Android は切断後の BLE クールダウン待機も内蔵 |
| **クイックアラーム 2（1回だけ鳴動・±30秒丸め）** | ✅ | ✅ | ✅ | 36目盛りホロジカルゲージ・次回接続時自動 OFF |
| **クイックアラーム端末通知（任意・デフォルト OFF）** | ✅ | ✅ | — | iOS: `UNUserNotificationCenter` / Android: `AlarmManager` 正確アラーム（`QuickAlarmNotify.kt`） |
| **オンデバイス 6 言語音声コマンド & BYOK AI** | ✅ | ✅ | ✅ *(テキスト)* | iOS: `SFSpeechRecognizer` / Android: `SpeechRecognizer`（`VoiceInput.kt`）＋6言語0msオフライン解析 |
| **フライト到着・タイムゾーン自動提案バナー** | ✅ | ✅ | — | 両 OS とも **位置情報ゼロ**（OS タイムゾーン比較のみ）で全タブ最上部に 1 タップ切替バナー表示 |
| **着陸・タイムゾーン変更通知（任意・デフォルト OFF）** | ✅ | ✅ | — | iOS: 基地局切替（`SignificantLocationChanges`・座標非保存） / Android: OS `ACTION_TIMEZONE_CHANGED`（位置情報権限ゼロ・`TravelNotify.kt`） |
| **クロノメーター精度 & バッテリー履歴** | ✅ | ✅ | — | 端末内自動記録（最大 90 件）・日差 `s/d`・推定残日数・2本スパークライン |
| **GMT 昼夜＆営業時間表示 & 3D 天球儀 Watch Passport** | ✅ | ✅ | — | 3D 地球儀ピンチズーム・ソフト昼夜半影・季節星座・アンティーク月齢・`Fumé/Noir`・`km/mi`・2,000件保存 |
| **Watch Passport 3× PNG 共有シート** | ✅ | ✅ | — | iOS: `UIActivityViewController` / Android: `Intent.ACTION_SEND` + `FileProvider`（外部パッケージゼロ） |
| **NOAA 太陽軌道・季節星座 & アンティーク・ムーンフェイス** | ✅ | ✅ | — | 全 37 都市完全オフライン計算（アプリ本体は iOS/Android 完全同一） |
| **Dynamic Island & ロック画面 Live Activity** | ✅ | — | — | iOS `ActivityKit` 固有機能（Android はアプリ内ライブカウントダウン＋端末通知で対応） |
| **Home / Lock Screen ウィジェット（`↻` 即時同期）** | ✅ | — | — | iOS `WidgetKit` 固有機能（Android ウィジェットは未実装） |
| **アプリ内 Tip Jar（ドネーション）** | ✅ | ✅ | — | iOS は StoreKit 2、Android は Google Play Billing の消耗型 IAP。Web は GitHub Sponsors |

---

## What's New in `v1.1.0` — 腕元の高級時計を iPhone 全体へ拡張

| | 新機能 | 体験のポイント |
| :--- | :--- | :--- |
| **01** | **Dynamic Island & Linear Power Reserve ライブアクティビティ** | 単発クイックアラーム（`+N分 Once`）をセットした瞬間に、Dynamic Island の回転ベゼルとロック画面の **21目盛り Linear Power Reserve 計** が起動。時計本体の `:00` 秒鳴動＆RTC ズレに1秒単位で完全同期します。 |
| **02** | **Home & Lock Screen ウィジェット（`↻` ワンタップ即時同期）** | Small / Medium / Lock 3種に対応。純粋フュメ文字盤、Medium の **Solar Horizon & 月齢**、ワンタップ音声起動（`Voice` / `Voice AI`）、フュメテーマ連動、そして iOS 制限を飛び越えて即更新する `↻` 同期ボタンを搭載。 |
| **03** | **オフライン NOAA 天文・季節星座 & アンティーク・ムーンフェイス** | GPS も通信も一切不要。全37都市の日の出/日の入り、昼の太陽軌道、夜の漆黒夜空に浮かぶ **季節×南北半球の6代表星座**、そして月齢に応じて **4つの表情（眠り／目覚め／満月／微睡み）** を見せる 34px アンティーク・ムーンフェイスを彫刻。 |
| **04** | **純粋ボイス主役ステージ（6言語 0ms・完全オフライン）** | テキスト欄を排したタップ即発話ステージと 60fps 5重音波リップルへ刷新。API キー不要で 6 言語の音声コマンドを 0ms 実行し、12H/24H・Auto DST も時計・アプリ・ウィジェット間で完全同期します。 |

<p align="center">
  <img src="./docs/v1.1-antique-moon-face.svg" alt="Off-Grid+ v1.1.0 Antique Horological Moon Face & 4 Lunar-Phase Expressions" width="100%" />
</p>

> **クラシカルな高級時計の天文機構を、完全オフラインで手のひらに。**  
> NOAA 天文計算＋全37都市座標を端末内に内蔵。昼はフュメに輝く太陽軌道アーチ、夜は漆黒の夜空に季節の星座（北半球：`ORION` / `URSA MAJOR` / `CYGNUS` / `CASSIOPEIA`、南半球：`CRUX` / `SCORPIUS`）と、満ち欠けに連動して表情が移ろうアンティーク・ムーンフェイスが浮かび上がります。

---

## なぜこのアプリを作ったのか（Why I Built Off-Grid+）

美しい機械式・ハイブリッド高級時計を腕に着ける喜びと、**スマートウォッチのようなストレスのない日常の操作感**——その両方を妥協なく手に入れたくて、自分自身のために作ったのが **Off-Grid+** です。

- **「目覚まし」ではなく、日常の「単発タイマー」を 1 秒でセットしたい**  
  スマートウォッチで一番よく使うのは、実は毎朝の目覚ましではなく「パスタを茹でる 7 分」「会議前の 10 分」「パワーナップの 20 分」といった **1回きりのタイマー** です。繰り返し前提のアラーム設定を毎回オン・オフする手間をなくし、時計のベゼルを回すようなホロジカル・ゲージで **「今から＋N分、1回だけ鳴る」** を一瞬でセットできるようにしました。
- **「声と自然なことば」で、思い立った瞬間に時計を操りたい**  
  画面を何度もタップする代わりに、「15分後に鳴らして」「平日の朝7時にアラーム1」「ロンドンをホームにして」と話しかけるだけで設定が完結する——自分だけのパーソナル・ウォッチアシスタントを目指しました。
- **移動や出張が多い日常で、GMT 都市切替と正確な時刻同期をストレスフリーにしたい**  
  タイムゾーンを跨ぐたびに設定を探し回るのではなく、到着したらワンタップで現在地を Home に設定し、内部時刻も正秒ジャスト（`±0秒`）にスッと合わせられる軽快さを重視しています。
- **本当の意味で「Off-Grid（誰のサーバーにも縛られない自由）」でありたい**  
  機内モードや圏外でも Bluetooth だけでそのまま動き、AI も自分の好きな最新モデル・自分の API キー（BYOK）で端末から直接使える。時計の世界観を壊さないフュメ文字盤とダークグラスの質感までこだわり抜きました。

---

## 主な機能（`v1.1.0`: iOS WidgetKit / Live Activity / 天文コンプリケーション）

<p align="center">
  <img src="./docs/ui-overview.svg" alt="Off-Grid+ UI/UX Design System" width="100%" />
</p>

| カテゴリ | できること |
| :--- | :--- |
| **Dynamic Island & Live Activity (`v1.1.0`)** | クイック Alarm 2（`Once / 1回だけ`）をセットした瞬間に、Dynamic Island（Compact / Minimal の回転ベゼルカウントダウン・Expanded の純粋フュメ文字盤）およびロック画面バナー（**純粋フュメ文字盤＋21目盛り Linear Power Reserve 計**）を表示。時計本体の `:00` 秒鳴動＆RTC ズレ補正（`rtcDriftSec`）に完全同期し、鳴動後 `+2秒` で自動終了。タップするとアプリ内 Quick タブ最上部の **ライブカウントダウン・カード（毎秒滑らか更新・1タップ `停止 / STOP` 付き）** が開く。設定タブにデフォルト OFF の **「端末にも通知（クイックアラーム）」**（iOS は `UNUserNotificationCenter`、Android は AlarmManager による完全オフラインローカル通知）も搭載 |
| **Home & Lock Screen ウィジェット (`v1.1.0`)** | 1種類の洗練された `Off-Grid+` ウィジェットで **Small / Medium / Lock Screen（Circular・Rectangular・Inline）** に対応。純粋フュメ文字盤・接続状態（未接続時は赤 `NO WATCH` / `Watch Disconnected` で音声ボタンを自動無効化）・Medium サイズの **Solar Horizon Arc（昼：太陽軌道／夜：季節＆南北半球の代表星座＋漆黒夜空ドーム）＋月齢**・ワンタップ音声入力起動（BYOK 設定時は `Voice AI`、未設定時は `Voice` 表示）・`↻` ワンタップ即時同期ボタン・**App Group 同期によるフュメテーマ即時連動** |
| **Solar Horizon・季節星座 & アンティーク・ムーンフェイス (`v1.1.0`)** | GPS・ネットワーク一切不要の **オフライン NOAA 天文計算＋季節＆南北半球 6 星座エンジン**（全37都市対応）。アプリ本体の透過ダークグラス・文字盤カード下部に 64px の太陽軌道アーク（昼：12条太陽オーブ／夜：漆黒夜空ドーム＋季節の代表星座＋極小星座名印字）＋ **34px アンティーク・ムーンフェイス**（漆黒シャドウ `#03050A`＋光側 `litPath` クリップ彫刻・**月齢連動の4表情：新月／満ちる月／満月／欠ける月**）を搭載。満月/新月は `±12時間` 以内のみ `FULL MOON` / `NEW MOON`、それ以外は正確な月齢 `MOON 14.1` を表示 |
| **実機再現フュメ文字盤 & 5タブ UI** | 実機 Off-Grid の造形を再現した**円形フュメ文字盤**（12時ダブル縦バー＋全12本丸バトン・筆記体 *Off-Grid+* ロゴ・段差シリンジ針・同心円ハブ）・3種のフュメカラー（**Funky Blue / Cosmic Green / Fiery Red**）・接続状態が一目で分かるヘッダーピル（接続時：落ち着いた1行 `● 接続中`、未接続時：赤2行 `未接続 / タップで接続`）・下部固定5タブ（`Quick / Voice (or AI) / Alarms / GMT / Settings`、**左右スワイプ切替＆タップ即時切替対応**） |
| **Quick Alarm 2（ホロジカル・ゲージ）** | 36本の精密クロノグラフ目盛り＋リュウズ型金属ノブ＋ハプティクス付き非線形ゲージ（`1〜15分` は1分刻み、`20〜120分` は5分刻み）・**3モード切替（`1回だけ / 毎日 / 平日`）**・実機検証済み **`mask=0x00, enabled=1`（1回だけ鳴動・±30秒以内の四捨五入丸め）＋次回接続時の自動 OFF** |
| **オンデバイス音声コマンド (`v1.1.0` 刷新)** | **AI・APIキー不要・完全オフライン・0ms** で 6 言語の音声指示を実行可能（下記詳細一覧参照）。テキスト欄・例チップを排した **完全ボイス主役ステージ**（タップで高感度音波リップルへ変形＋静かな 2×2 話しかけガイド）。下部タブはオンデバイス時 **`音声 / Voice`（マイク）**・AI 設定時のみ **`AI`（✨）** に動的切替。音声認識言語ピル（`🎤 JA ▾`）はアプリ設定言語へ自動追従しつつ任意言語への独立切替も可能 |
| **BYOK マルチ AI（モバイル版・任意）** | より複雑な複合指示を使いたい場合のみ、端末から各 AI API へ直接通信（仲介サーバー不要）。**OpenAI** / **Google Gemini** / **Anthropic Claude** / **Custom** 対応。API キーは **iOS Keychain / Android Keystore に暗号化保存＆設定後は完全非表示（Write-Only）** |
| **アラーム 1 & 2 / GMT / 自動・手動 RTC 同期** | アラーム 1・2 の 1タップ ON/OFF＋詳細編集、全37都市の GMT 管理（Home＋GMT 1〜5・現在地を Home に設定・前回アクティブ都市保持＆初回のみ端末タイムゾーン自動選択）、**正秒（`.000`）境界 −35ms 送信による `±0秒` UTC RTC 同期**＋設定タブの **自動時刻同期（`±2秒` 以上ズレ検出で自動補正・デフォルト OFF）**、24H/12H・Auto DST 切替、BLE `0x180A` 端末情報表示 |

> [!NOTE]
> **クイックアラーム（`+N分`）で最大 `±30秒` の差が生じる理由と実際の設定時刻について**
> - **理由（時計ハードウェアの仕様）**: Calibre D10 / Off-Grid 本体のアラームは **「時・分」単位のみ** で保持され、**毎分ちょうど `:00` 秒に鳴動** する仕組みです（秒単位のカウントダウンタイマー機能は時計本体にありません）。
> - **実際に設定される時刻（四捨五入ルール）**: 待ち時間が指定分数に最も近くなるよう、セットした瞬間の「秒」を四捨五入します（`00〜29秒` は切り捨て、`30〜59秒` は `+1分` 繰り上げ）。
> - **具体例（`+3分` を設定した場合）**:
>   - `12:00:10`（00〜29秒）にセット → 設定時刻は **`12:03:00`**（実際の待ち時間：**2分50秒**）
>   - `12:00:40`（30〜59秒）にセット → 繰り上げで **`12:04:00`**（実際の待ち時間：**3分20秒**）
> - このため `+3分` の実際の待ち時間は常に **2分31秒〜3分30秒（誤差 `±30秒` 以内）** になります。Dynamic Island およびアプリ内ライブカウントダウンは時計が実際に鳴る `:00` 秒（＋RTC ズレ補正）に完全同期しているため、セット直後に `2:50` や `3:20` から始まりますが、これは **時計本体の実鳴動と 1 秒もズレないための正常な仕様** です。
>
> **カウントダウン（Dynamic Island / Live Activity / アプリ内カウントダウン）の発動パターン（タイマー専用）**
> | 操作・経路 | 発動 | 補足 |
> | :--- | :---: | :--- |
> | **Quick タブ `+N分` スライダー（`ONCE / 1回だけ`）** | ✅ 発動 | Alarm 2 に単発タイマーを設定し、カウントダウン＆Live Activity を起動 |
> | **音声 / AI「〇〇分後に鳴らして」（`alarm_in`）** | ✅ 発動 | Quick モードが `ONCE` のときに Alarm 2 で起動 |
> | **Golden Hour `-15m` ワンタップ `🔔` アラーム** | ✅ 発動 | 内部で `ONCE` モード＋`setAlarm2InMinutes` 経由で起動 |
> | **時刻指定のワンタイムアラーム（AI「20時35分にワンタイム」／Alarms タブ手動 `ONCE`）** | — 非発動 | 翌朝など長時間先（2〜10時間超）になり得るため、時計本体＋ウィジェット表示のみとし Dynamic Island を占有しない（iOS Live Activity の8時間上限も回避） |
> | **繰り返しアラーム（毎日 / 平日 / 週末）** | — 非発動 | 定時アラームとして時計本体に保存 |

---

## オンデバイス自然語コマンドガイド（AI・APIキー不要／完全オフライン）

Off-Grid+ は、**OpenAI や Gemini などの外部 AI（APIキー）を一切設定しなくても、端末内の「オンデバイス 6 言語自然語エンジン」**（[moser_protocol.dart](./mobile/lib/domain/models/moser_protocol.dart) `parseNaturalLanguage`）だけで、日常の時計操作のほとんどを **完全オフライン・無料・0ms（通信待ちゼロ）** で実行できます。

機内モードや地下鉄の中、海外ローミングなしの環境でも、AI タブのマイクボタン（またはホーム画面ウィジェットの `Voice` ボタン）を押して普段どおりに話しかけるだけで時計が動きます。全角数字（`１５分後`）や表現ゆれも自動で解釈します。

### できることの詳細（そのまま使える発話・入力例）

1. **クイックタイマー（今から＋N分／N時間後）**
   - 「パスタの 7 分」「会議の 15 分前」「1時間半後のリマインド」など、**今から何分後・何時間後** を指定すると、自動で現在時刻から計算してアラームをセットします（最大 24 時間＝1440 分）。
   - スロット未指定時は **Alarm 2（クイックアラーム）** にセットされ、iPhone では **Dynamic Island のライブカウントダウン** も同時に起動します。`アラーム1を20分後` のようにスロット指定も可能です。
   - **例**: `15分後` / `3分後に鳴らして` / `1時間半後` / `1時間20分後` / `+7分` / `アラーム1を20分後` / `in 15 minutes` / `1h 30m`
2. **時刻指定アラーム（毎日・平日・週末・1回だけ）**
   - `7:30`・`7時半`・`朝7時`・`午後6時15分`・`7pm`・`18h15` のような自然な時刻表現に対応しています。
   - **`1回だけ`**（`mask=0x00`）・**`平日`**（月〜金 `0x3E`）・**`週末／土日`**（`0x41`）を添えるだけで繰り返し設定まで自動で反映され、省略した場合は `毎日`（`0x7F`）になります。
   - **例**: `朝7時にアラーム1` / `平日7時半` / `週末9時` / `午後6時15分に1回だけ` / `夜10時` / `7:30 weekdays` / `7pm once`
3. **アラームの解除（OFF）**
   - 鳴る前にアラームを止めたいときも、画面を探さず声だけで即 OFF にできます（Alarm 2 解除時は Dynamic Island のライブカウントダウンも同時に終了します）。
   - **例**: `アラームオフ` / `アラーム1を消して` / `アラーム2を止めて` / `アラーム解除` / `turn off alarm` / `disable alarm 1`
4. **GMT ホーム都市の切替（全 37 都市）**
   - 海外出張や旅行先で、全 37 都市（東京・ロンドン・ニューヨーク・パリ・シンガポール・シャフハウゼン等、日本語・英語・欧州表記に対応）から基準都市（Home）をワンフレーズで切り替えられます。
   - アラーム関連の言葉が含まれなければ、**「ロンドン」「シンガポール」「Paris」と都市名だけ** を入力・発話してもホーム都市を切り替えてくれます。
   - **例**: `ロンドンをホームにして` / `東京に変更` / `ニューヨークに切替` / `シンガポール` / `set London as home` / `switch to New York`
5. **時計本体の表示設定（24時間／12時間表示・サマータイム）**
   - 設定タブを開かなくても、時計の 24H/12H 表示（`0x24`）や Auto DST（`0x25`）を声やテキストで切り替えられます。
   - **例**: `24時間表示` / `24時間表示オフ` / `12時間表示にして` / `サマータイムオン` / `サマータイムオフ` / `DSTオフ` / `24h off` / `daylight saving off`
6. **高精度 RTC 時刻同期（±0秒合わせ）**
   - 時計の時刻が数秒ズレたときも、ひとこと指示するだけでスマホの正確な UTC 時刻を正秒境界（−35ms 補正）で時計に同期します。
   - **例**: `時刻同期` / `時刻を合わせて` / `時計を合わせて` / `RTC同期` / `sync time` / `sync the clock`

### コマンド早見表（6言語対応：JA / EN / FR / DE / IT / ES）

| カテゴリ | 時計の動作 | 日本語の例 | 英語・他言語の例 |
| :--- | :--- | :--- | :--- |
| **相対タイマー（分）** | Alarm 2（または 1）を `+N分` 後にセット（1〜1440分） | `15分後` / `+7分` / `アラーム1を20分後` | `in 15 minutes` / `+10m` / `alarm 1 in 5 min` |
| **相対タイマー（時間）** | `X時間半` / `X時間Y分` / `X時間` を分に換算してセット | `1時間半後` / `1時間20分後` / `2時間後` | `1h 30m` / `2 hours` / `1 heure 15 min` |
| **絶対時刻アラーム** | 時刻＋繰り返し（`1回だけ / 平日 / 週末 / 毎日`）をセット | `平日7時半` / `午後6時15分に1回だけ` | `7:30 weekdays` / `7pm once` / `18h15` |
| **アラーム解除** | Alarm 1 または Alarm 2 を即座に OFF | `アラームオフ` / `アラーム1を消して` | `turn off alarm` / `disable alarm 1` |
| **GMT ホーム都市** | 全 37 都市から Home 都市を切替（都市名単体も可） | `ロンドンをホームにして` / `シンガポール` | `set London as home` / `New York` |
| **24H / 12H 切替** | 24時間表示（`0x24`）を ON / OFF | `24時間表示` / `12時間表示にして` | `24 hour format` / `12h mode` |
| **Auto DST 切替** | 自動サマータイム（`0x25`）を ON / OFF | `サマータイムオン` / `DSTオフ` | `enable DST` / `daylight saving off` |
| **RTC 時刻同期** | 正秒境界（−35ms）で時計の UTC 時刻を同期 | `時刻同期` / `時計を合わせて` | `sync time` / `sync the clock` |

> [!TIP]
> **オンデバイス vs BYOK クラウド AI の使い分け & 独立した音声言語**
> - **オンデバイス（初期設定・APIキー不要）**: 上記の単発コマンドすべてを完全オフライン・無料で即実行できます。ホーム画面ウィジェットには `Voice` と表示されます。
> - **BYOK クラウド AI（任意設定）**: 「明日の朝7時にアラーム1をセットして、ついでにロンドンをホームにして時刻同期もして」のような **複数アクションを 1 文でまとめて頼む会話指示** を使いたいときだけ設定してください。設定するとウィジェット表示が自動で `Voice AI` に切り替わります。
> - **独立した音声認識言語**: アプリの表示言語が英語（EN）のままでも、AI タブ右上の言語ピルを `JA` にすれば日本語で音声入力できます（逆も同様）。

---

## システム構成図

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
  RW -. "HTTPS (初回ロード)" .-> SW
  MBLE <== "CoreBluetooth / BluetoothGatt" ==> BLE
  WUI <== "Web Bluetooth API (Direct GATT)" ==> BLE
```

---

## 使い方（エンドユーザー向け）

### モバイル版（iOS / Android）
- **iOS（App Store 公開中）**: **[App Store から Off-Grid+ をダウンロード](https://apps.apple.com/app/id6850928474)**（開発者ビルドは `mobile/ios/Runner.xcodeproj` を Xcode で開く・100% SwiftPM）
- **Android（実機検証済み APK）**: GitHub Releases から最新の Android Release APK（`offgrid-plus-*-android.apk`）をダウンロードしてインストール（iOS / Android ともに実機で BLE・音声・通知・Watch Passport 共有の動作確認済み）

### Web 版（セルフホスト・開発者向け / ブラウザ PWA）
> **ご注意**: Web 版は一般向けの常時公開サーバーを提供していません。ご自身の PC（ローカル Node.js）または Railway 等へセルフホスト（デプロイ＆Basic 認証設定）して利用する開発者向けエディションです。そのまま使いたい場合は **iOS / Android モバイル版** をご利用ください。
- **対応ブラウザ**: iPhone（**[Bluefy](https://apps.apple.com/app/bluefy-web-ble-browser/id1492822055)**）/ Android（**Chrome**）/ Mac・Windows（**Chrome / Edge**）

### `m1_user_id` の運用方針（基本導線：ゲストモード `0` 推奨）

> [!TIP]
> **なぜゲストモード（`0`）を基本導線にしているのか？**
> - iOS / Android のセキュリティ仕様（アプリ間のサンドボックス隔離）により、`Off-Grid+` が純正 Moser アプリの内部データや BLE 通信から `m1_user_id` を自動取得することはできません。
> - 一方で、`Off-Grid+` だけで日常操作（アラーム・GMT 6都市・RTC 同期・24H・Auto DST・端末情報確認）はすべて完結するため、**純正アプリ側で時計の登録を解除して未紐付け状態にしておけば、`m1_user_id = 0`（ゲスト）のままで ID 調査を一切せずすぐ使えます**（ファームウェア更新が必要なときだけ純正アプリへ繋ぐ運用が最も手軽です）。
> - すでに純正アプリとペアリング済みの時計へ `0` で繋ぐと `0xE1`（認証エラー）になり、アプリが自動で **「ゲストモード切替 / 併用設定ガイド」** を表示します。

#### 初回ユーザー向けの BLE 接続サポート & デモモード（実装済み）

<p align="center">
  <img src="./docs/onboarding-demo-flow.svg" alt="Off-Grid+ Onboarding, BLE Auto-Connect & Demo Mode Flow" width="100%" />
</p>

1. **初回 30 秒クイックセットアップ（オンボーディング）**：初回起動時に「純正アプリを完全終了 → 単独利用なら ID `0` で OK → 時計を探す / デモモードで試す」の3ステップを自動案内（設定タブの「接続ガイド」からいつでも再表示可）。
2. **未検出・認証エラー時のチェックリスト案内**：時計が見つからない場合は「①純正アプリのタスクキル ②プッシャー押下 ③Bluetooth ON」のチェックリストを自動表示、Bluetooth がオフのときは「Bluetooth をオンにしてください」と案内、`0xE1` 時はゲストモード案内を表示。
3. **複数個体でも迷わない `#XXXX` 4桁コード＆距離順ピッカー**：アドバタイズデータ（Manufacturer ID `0x61C2` 末尾2バイト）から時計画面と同じ4桁コード（`MOSER (#XXXX)`）を抽出し、電波強度（RSSI）が近い順に表示。
4. **前回接続した時計の記憶＆ダイレクト高速再接続**：一度接続した時計の識別子を端末内に保存し、2回目以降はスキャン待ちなしでダイレクト再接続（設定タブの「別の時計へ変更」でいつでも解除・変更可能）。
5. **実機なしデモモード（App Store 審査対応）**：初回セットアップ画面・未検出ガイド・設定タブの「デモモードで試す」から仮想時計（`Calibre D10 (Demo)`）に接続し、実機なしでもアラーム・AI・GMT・RTC・端末情報など全機能を体験・審査可能（右上の電源ボタンまたは設定タブから即終了）。

#### 純正アプリと併用したい場合の `m1_user_id` 調べ方
- **方法 A：iPhone の Bluetooth ログ（`.pklg`）から取得**
  1. Apple 公式の「Bluetooth for iOS」ログプロファイルを iPhone にインストールし、公式 Moser アプリで時計に1回接続する
  2. `sysdiagnose` を取得して Mac へ転送し、展開フォルダ内の `.pklg` に対して以下を実行：
     ```bash
     python3 -c 'import glob,re,struct; [print(f, struct.unpack(">I", m.group(1))[0]) for f in glob.glob("**/*.pklg", recursive=True) for m in re.finditer(rb"\xbd(.{4})", open(f,"rb").read()) if struct.unpack(">I", m.group(1))[0] < 10_000_000]'
     ```
- **方法 B：Android の HCI スヌープログ（`btsnoop_hci.log`）から取得**
  - 「開発者向けオプション」→「Bluetooth HCI スヌープログ」を ON にして公式アプリで接続し、`0xBD` に続く4バイト（Big-Endian）を10進数に変換する。

---

## Railway デプロイ手順（Web 版） & セキュリティ設計

1. **Railway** で `New Project` → `Deploy from GitHub Repo` → 本リポジトリを選択
2. **Variables** タブで運用モードに応じて設定：

| 運用モード | 環境変数 | 静的アプリ配信 | `/api/ai-parse` (OpenAI) |
| :--- | :--- | :--- | :--- |
| **ロック状態（初期値）** | 未設定 | `503 Service Locked`（Fail-Closed） | 無効 |
| **プライベート運用（推奨）** | `AUTH_USER` + `AUTH_PASS` | Basic認証で保護（`401` / `200`） | `OPENAI_API_KEY` 設定時のみ有効 |
| **公開静的運用** | `PUBLIC_MODE=true`（認証なし） | 誰でも利用可能（`200`） | **強制無効（`501`）** ※APIキー保護のため |

- 任意変数: `OPENAI_API_KEY` / `OPENAI_MODEL`（デフォルト `gpt-6-luna`）
3. **Settings → Source / Deploy → Wait for CI** を **ON** にする。

---

## リポジトリ構成（全ファイルマップ）

### Web 版（`web/`）
| パス | 役割 |
| :--- | :--- |
| `web/index.html` | **Off-Grid+ Web 版 (`v1.1.0`)** 本体（5タブ UI・実機 Off-Grid SVG 文字盤・ホロジカルゲージ・Web Speech + Canvas 3層音声波形・兼用AIコンポーザー・`MoserBLE`・37都市・6言語 `I18N`・Web Audio 完了音・`0x180A` 端末情報・ローカル正規表現パーサー） |
| `web/sw.js` | オフライン Service Worker（Network-first + Cache fallback、`/api/*` 除外）。更新時は必ず `CACHE_NAME`（現在 `offgrid-web-v1.1.0`）をインクリメント |
| `web/manifest.json` / `web/icon.svg` | PWA マニフェスト（`Off-Grid+`）＆実機 Off-Grid フュメ文字盤アイコン |
| `web/serve.mjs` | 依存ゼロの Node.js 静的配信＋Optional AI プロキシサーバー |
| `web/test.mjs` | Web 版 CI 自動テスト |

### モバイル版（`mobile/`, Flutter 3.50+ / Dart 3）
| パス | 役割 |
| :--- | :--- |
| `mobile/lib/main.dart` | エントリポイント（`Off-Grid+`、`tzdata` 初期化、`WatchViewModel` 起動） |
| `mobile/lib/domain/models/moser_protocol.dart` | 純粋 Dart BLE パケットエンコーダ/デコーダ（`0xBD`, `0xA0`, `0x15`, `0x20`, `0x21`, `0x24`, `0x25`, `0x180A` UUID）＋ 6言語オフライン自然言語パーサー |
| `mobile/lib/domain/models/watch_models.dart` | `MoserFumeTheme`, `GmtCity`（37都市）, `AlarmItem`, `WatchStatus`, `WatchDeviceInfo`, `NaturalCommand` |
| `mobile/lib/data/services/moser_ble_service.dart` | `flutter_blue_plus` ドライバ（`BluetoothAdapterState.on` 待機、`systemDevices` 確認、名前/Manufacturer ID `0x61C2`/Service UUID 3重マッチ、再接続時 Char バインド保証、正秒境界 RTC 同期、`0x180A` 端末情報読み取り） |
| `mobile/lib/data/services/ai_watch_parser_service.dart` | BYOK マルチプロバイダー AI パーサー（OpenAI / Gemini / Claude / Custom、`AiModelOption` プルダウン定義、`temperature` 非送信） |
| `mobile/lib/data/services/voice_input_service.dart` | 依存ゼロのネイティブ音声認識ブリッジ（`MethodChannel('moser/voice')`、`onPartial` リアルタイム文字起こし＋`onLevel` 音量 RMS 配信） |
| `mobile/lib/data/services/tip_jar_service.dart` | 依存ゼロの消耗型 Tip Jar ブリッジ（`MethodChannel('offgrid/tipjar')`、iOS StoreKit 2 / Android Play Billing、USD `$2.99` / `$7.99` / `$14.99` 基準） |
| `mobile/lib/data/services/local_prefs_service.dart` | `SharedPreferences`（設定・履歴・1回だけアラーム自動OFFメタ）＋ `flutter_secure_storage: ^11.2.0`（Keychain/Keystore 暗号化 API キー保存） |
| `mobile/lib/ui/features/home/view_models/watch_view_model.dart` | 全状態管理（未接続時自動接続＋全状態ハイドレーション、即時反映トグル＋失敗時ロールバック、1回だけ Alarm 2 次回接続自動 OFF、音声・AI 履歴） |
| `mobile/lib/ui/features/home/views/home_screen.dart` | 5タブ画面本体（`PageView.builder` 左右スワイプ＋タブタップ即時 `jumpToPage`、各タブ独立 `ScrollController`、カスタムダークグラス・モーザートグル、ロック表示/編集モードの API キー & `m1_user_id`、手動時刻同期は設定タブへ集約） |
| `mobile/lib/ui/features/home/views/widgets/tip_jar_card.dart` / `device_info_card.dart` | 設定タブ用の独立ウィジェット（ストア実価格取得時のみ表示する Tip Jar カード・BLE `0x180A` 端末情報カード） |
| `mobile/lib/ui/core/fume_dial.dart` | 実機 Off-Grid 再現 `CustomPainter` 文字盤（12本丸バトン・ダブル12・筆記体ロゴ・段差シリンジ針・同心円ハブ） |
| `mobile/lib/ui/core/horological_slider.dart` | 36目盛り精密クロノグラフ・ホロジカルゲージスライダー（リュウズ型金属ノブ＋ハプティクス） |
| `mobile/lib/ui/core/voice_wave.dart` | **(`v1.1.0` 刷新)** 60fps 高感度 RMS 連動・純粋音波リップル（極細5重同心円）＋2重即時 RMS 振動ハロー＋24目盛り極細コンパスリング（中央マイクアイコンなし・ボイスステージ高さ `110px` / デフォルト `92px`・感度ブースト `((raw - 0.07) / 0.52)^0.72`） |
| `mobile/lib/ui/core/chime_player.dart` | 完全オフライン 16-bit PCM WAV 2音チャイム（`C6 → G6`、`audioplayers` + iOS `playback / mixWithOthers`） |
| `mobile/lib/ui/core/i18n.dart` / `moser_icons.dart` / `theme.dart` | 6言語完全辞書・案CカスタムSVG・3種フュメテーマ |
| `mobile/lib/domain/models/astronomy.dart` | **(`v1.1.0`)** GPS・通信不要のオフライン NOAA 太陽位置（日の出・日の入り・太陽高度進捗）＆月齢計算モデル（全37都市座標内蔵） |
| `mobile/lib/data/services/widget_bridge_service.dart` | **(`v1.1.0`)** 依存ゼロの iOS WidgetKit / Live Activity ネイティブブリッジ（`MethodChannel('offgrid/widget')`、`offgridplus://` Deep Link パーサー、`forceReload` テーマ即時同期） |
| `mobile/lib/ui/core/solar_horizon.dart` | **(`v1.1.0`)** アプリ本体向けの大型 64px Solar Horizon Arc（12条太陽オーブ／漆黒夜空＋季節・南北半球6星座）＆ 34px アンティーク・ムーンフェイス（月齢連動4表情） |
| `mobile/ios/Shared/OffGridSharedState.swift` | **(`v1.1.0`)** Runner と Widget Extension 間で共有する App Group スナップショット（`UserDefaults`＋`Library/Application Support/*.json` アトミック二重保存＋旧 Cache フォールバック、`widgetVisibleEquals`）・3フュメパレット・ミニ文字盤・NOAA 天文計算＆Solar Horizon View |
| `mobile/ios/Shared/OffGridAlarmAttributes.swift` | **(`v1.1.0`)** ActivityKit `ActivityAttributes` 定義（`startedAt` / `targetDate` / `themeId` / `cityLabel` / `alarmTimeText` / `minutesSet` / `presetLabel`） |
| `mobile/ios/OffGridWidgetExtension/OffGridHomeWidget.swift` | **(`v1.1.0`)** 統合ホーム＆ロック画面ウィジェット（Small / Medium / Lock 3種、`↻` `RefreshOffGridWidgetIntent`、`contentMarginsDisabled()`、`.id(renderIdentity)` 強制再描画） |
| `mobile/ios/OffGridWidgetExtension/OffGridLiveActivity.swift` | **(`v1.1.0`)** Dynamic Island（Compact / Minimal 回転ベゼル・Expanded 純粋文字盤）＆ロック画面 **Linear Power Reserve** ライブアクティビティ |
| `mobile/ios/OffGridWidgetExtension/OffGridWidgetBundle.swift` | **(`v1.1.0`)** Widget Extension エントリポイント（`OffGridHomeWidget` + `OffGridLiveActivity`） |
| `mobile/ios/Runner/SceneDelegate.swift` | **(`v1.1.0`)** Deep Link（`offgridplus://`）受信、フォアグラウンド復帰時の期限切れ Live Activity 清掃、`sceneWillResignActive` での遅延ウィジェット同期フラッシュ |
| `mobile/ios/Runner/AppDelegate.swift` | iOS `SFSpeechRecognizer` + `AVAudioEngine` リアルタイム RMS 計測、StoreKit 2 消耗型 Tip Jar（`offgrid/tipjar`）、**WidgetKit 省予算同期＆ActivityKit 制御（`offgrid/widget`）** ネイティブ実装 |
| `mobile/ios/Runner/OffGridTipJar.storekit` | Xcode ローカル課金テスト用 StoreKit Configuration（USD `$2.99` / `$7.99` / `$14.99`） |
| `mobile/android/app/src/main/kotlin/.../MainActivity.kt` | Android `SpeechRecognizer` による `moser/voice` 実装。認識はアプリ内で行い、途中経過と音量を `onPartial` / `onLevel` で返す。Watch Passport の PNG は `FileProvider` 経由でシステムの共有シートへ渡す。Tip Jar は `offgrid/tipjar` |
| `mobile/android/app/src/main/kotlin/.../TipJarBilling.kt` | Google Play Billing の消耗型 Tip Jar（`offgrid_tip_coffee` / `offgrid_tip_lunch` / `offgrid_tip_patron`）。購入後に consume して再購入できるようにする |
| `mobile/test/widget_test.dart` | プロトコル・BYOK AI・6言語・`#XXXX` 抽出・Deep Link・`:00`秒＆RTCズレ補正・四捨五入・天文計算・端末タイムゾーン初期都市・自動時刻同期（±2秒以上）・テーマ連動＆ライブカウントダウン・Watch Passport・Smart Auto-Connect・デモモード回帰テスト（**全32テスト**） |
| `mobile/ios/Flutter/Debug.xcconfig` / `Release.xcconfig` | `TARGETED_DEVICE_FAMILY = 1`・デフォルト Bundle ID 設定＋`#include? "LocalSigning.xcconfig"`（個人署名は `.gitignore` 済みローカルファイルへ完全分離） |
| `mobile/ios/Runner/PrivacyInfo.xcprivacy` | iOS 17+ 必須の Privacy Manifest（トラッキングなし・`UserDefaults` `CA92.1` 宣言、`project.pbxproj` で `Runner.app` へバンドル済み） |
| `mobile/ios/Runner/{en,ja,fr,de,it,es}.lproj/InfoPlist.strings` | Bluetooth / マイク / 音声認識の iOS 権限ダイアログ 6言語ローカライズ（`project.pbxproj` の `PBXVariantGroup` で `Runner.app` へバンドル済み） |
| `PRIVACY.md` / `SUPPORT.md` | 日英併記のプライバシーポリシー＆サポートガイド（App Store Connect の Privacy Policy URL / Support URL として使用可能） |

### CI / ドキュメント
| パス | 役割 |
| :--- | :--- |
| `.github/workflows/ci-deploy.yml` | push / PR ごとに Web テスト・Flutter analyze/test・Android/iOS ビルド検証（`permissions: contents: read` 最小権限） |
| `.github/workflows/release.yml` | `v*` タグプッシュ時に Android `.apk`（`offgrid-plus-v*-android.apk`）を自動ビルドし GitHub Releases へ添付 |
| `.github/workflows/auto-close-prs.yml` / `.github/PULL_REQUEST_TEMPLATE.md` | オーナー＆`dependabot[bot]` 以外の外部 PR を案内コメント付きで自動クローズ |
| `.github/dependabot.yml` / `.github/FUNDING.yml` | 週次依存脆弱性チェック（GitHub Actions / Flutter pub）および GitHub Sponsors 設定 |
| `SECURITY.md` | Public リポジトリ向け脆弱性報告ポリシー・セキュリティ設計要約 |
| `docs/index.html` / `docs/demo.mp4` / `docs/og-card.png` / `docs/icon.svg` | 日英切替対応ランディングページ（JSON-LD / `robots.txt` / `sitemap.xml` / 26秒 v1.1.1 動画 / 8枚スクリーンショットギャラリー / v1.1.1 Watch Passport・Smart Companion・天文・ウィジェット図解付き） |
| `docs/appstore-screenshots-v1.1.1/01..08.png` / `docs/APP_STORE_LAUNCH_KIT.md` | App Store Connect 提出用 6.9インチ PNG 8枚（1320×2868・Dynamic Island / 3D Watch Passport / 天文月齢 / ウィジェット / 音声 / Smart Companion / GMT / 3テーマ）＆申請メタデータ・SNS ローンチキット |
| `docs/v1.1.1-watch-passport.svg` / `docs/v1.1.1-smart-companion.svg` / `docs/v1.1-widget-live-activity.svg` / `docs/v1.1-antique-moon-face.svg` / `docs/architecture.svg` / `docs/ui-overview.svg` / `docs/onboarding-demo-flow.svg` | **`v1.1.1` 3D Watch Passport＆Smart Companion 図解**、`v1.1.0` WidgetKit / Dynamic Island / Solar Horizon・アンティーク月齢 4 表情図解、システム構成図・UI/UX デザインシステム・BLE オンボーディング図解 |
| `README.md` / `README.en.md` | 日本語 / 英語 100% 引き継ぎドキュメント |

> **プライバシー厳守ルール**: `config.json`, `ble_scan.json`, `gatt_dump.json`, `*.py`, **`mobile/ios/Flutter/LocalSigning.xcconfig`** は `.gitignore` 済み。**個人の `m1_user_id`、時計 MAC アドレス／末尾4桁、個人 Railway URL、および個人 Apple Team ID / Bundle ID は絶対に Git にコミットしないこと**（iOS 実機署名は必ず `LocalSigning.xcconfig` に記載し、`project.pbxproj` を汚さないこと）。

---

## AI エージェント・開発者向け 100% 引き継ぎ技術仕様

### 1. BLE 通信シーケンス

```mermaid
sequenceDiagram
  autonumber
  participant App as Off-Grid+ (Mobile / Web)
  participant Watch as Calibre D10 / Off-Grid Watch

  App->>Watch: Connect GATT (+350-400ms wait)
  App->>Watch: startNotifications(...ecda)
  App->>Watch: Write ...ecda: [0xBD, m1_user_id (4B BE)]
  Watch-->>App: Notify ...ecda: [0xAA] (OK) / [0xE1] (Mismatch) / [0xF0] (Pair req)

  Note over App,Watch: 接続・自動接続時の完全ハイドレーション（すべて直列 await）
  App->>Watch: Read 0x180F / 0x2A19 (Battery %)
  App->>Watch: Write ...ecdd: [0x20] → Read (UTC RTC + 直後タイムスタンプ記録)
  App->>Watch: Write ...ecdd: [0x21] → Read (24H, DST, Active City[17])
  App->>Watch: Write ...ecd8: [0x05] → Read (Home + GMT 1..5)
  App->>Watch: Write ...ecd9: [0xA0] → Read (12B: Alarm 1 & 2)
  App->>Watch: Read 0x180A (Manufacturer / Model / FW / HW / SW)

  Note over App,Watch: アラーム書き込み（Notify 0xAA 受信後のみ完了音＆発光）
  App->>Watch: startNotifications(...ecd9)
  App->>Watch: Write ...ecd9: [index, hour, minute, repeat_mask, enabled]
  Watch-->>App: Notify ...ecd9: [0xAA]
```

### 2. GATT Service & Characteristic 一覧

- **Primary Custom Service UUID**: `9b898526-b17d-4048-96d8-a84da9733dd1`
- **Battery Service**: `0000180f-0000-1000-8000-00805f9b34fb`（Char `00002a19-...`, 1B `uint8` 0..100%）
- **Device Information Service（読取専用）**: `0000180a-0000-1000-8000-00805f9b34fb`（`2a29` Manufacturer / `2a24` Model / `2a26` FW / `2a27` HW / `2a28` SW）
- **OTA Service（絶対書込禁止）**: `00002760-08c2-11e1-9073-0e8ac72e1001`（Ambiq 系ファームウェア更新用）

| Characteristic UUID | 役割 | Read / Write フォーマット |
| :--- | :--- | :--- |
| `...a1fd40bcecda` (`ecda`) | **ハンドシェイク認証** | Notify 有効化 → Write **5B** `[0xBD, u32_be(m1_user_id)]`（ゲストは `0xFFFFFFFE`）。Notify `0xAA` で成功、`0xE1` は ID 不一致、`0xF0` はペアリング要求。 |
| `...a1fd40bcecd9` (`ecd9`) | **アラーム 1 & 2** | **Read**: Write `[0xA0]` → Read **12B**（6B × 2件: `[index, hour, minute, repeat_mask, enabled, 0x00]`）。<br>**Write**: Notify 有効化 → Write **5B** `[index, hour(0-23), minute(0-59), repeat_mask, enabled(0/1)]` → Notify `0xAA`。 |
| `...a1fd40bcecd8` (`ecd8`) | **GMT 都市（最大6都市）** | **Read**: Write `[0x05]` → Read `[0x15, ts(4B BE), c0(Home), c1..c5]`（空き `0xFF`）。<br>**Write**: Write **11B** `[0x15, unix_ts(4B BE), c0..c5]`。 |
| `...a1fd40bcecd5` (`ecd5`) | **RTC 同期・24H・DST** | **RTC 同期**: Write **6B** `[y-2000, m, d, utcH, utcM, utcS]`（正秒境界 −35ms 送信）。<br>**24H**: `[0x24, 0/1]`。**Auto DST**: `[0x25, 0/1]`（書込後 220ms 待機して `0x21` 再読込）。 |
| `...a1fd40bcecdd` (`ecdd`) | **時計ステータス・設定** | **0x20**: `bytes[2..7]` = UTC RTC `[y-2000, m, d, H, M, S]`。<br>**0x21**: **`byte[8]`=DST（0=OFF, 1=ON）、`byte[9]`=24H（0=12H, 1=24H）**（実機ダンプ検証済み）、**`byte[17]`=現在表示中のアクティブ都市 index**。 |

### 3. GMT 都市インデックス一覧（全37都市）

`0:HAWAII`, `1:ANCHORAGE`, `2:LOS ANGELES`, `3:DENVER`, `4:MEXICO CITY`, `5:CHICAGO`, `6:BOGOTA`, `7:NEW YORK`, `8:TORONTO`, `9:LA PAZ`, `10:SAO PAULO`, `11:S. GEORGIA`, `12:AZORES`, `13:LONDON`, `14:SCHAFFHAUSEN`, `15:PARIS`, `16:BERLIN`, `17:MILAN`, `18:MADRID`, `19:CAIRO`, `20:ISTANBUL`, `21:MOSCOW`, `22:DUBAI`, `23:KARACHI`, `24:DELHI`, `25:DHAKA`, `26:BANGKOK`, `27:SINGAPORE`, `28:HONG KONG`, `29:TAIPEI`, `30:BEIJING`, `31:TOKYO`, `32:SEOUL`, `33:SYDNEY`, `34:NOUMEA`, `35:AUCKLAND`, `36:APIA`

### 4. 実機検証済みの重要仕様・落とし穴（引き継ぎ必須）

1. **公式アプリの「4桁番号」が不要な理由**
   - 4桁番号は PIN ではなく時計 BLE MAC アドレスの末尾4桁（バックグラウンド自動選別用フィルタ）。時計ハードウェアが BLE 上で認証するのは `...ecda` の `m1_user_id` のみ。
2. **【実機検証済み】1回だけアラーム（`Once`）の仕様**
   - 実機テストにより **`[index, hour, minute, 0x00, 1]`（`mask=0x00, enabled=1`）は時計に受理（`0xAA`）され、指定時刻に鳴動する**ことが実証済み。
   - **分単位アラームの四捨五入（誤差 `±30秒` 以内）**: 時計本体のアラームは「時・分」のみで必ず `:00` 秒に鳴動するため、クイック Alarm 2（`+N分`）は現在時刻の秒が `30秒以上` の場合に `+1分` 繰り上げる四捨五入を採用し、実際の鳴動までの誤差を常に `±30秒` 以内に抑えている（Dynamic Island のカウントダウンも時計の実鳴動 `:00` 秒＋RTC ズレ補正に同期）。
   - 鳴動後も時計側の `enabled` フラグは `1` のまま残るため、アプリ側で `Once` 実行時刻をローカル保存し、**鳴動時刻を過ぎた後の次回接続時に自動で Alarm 2 を OFF に戻す**安全機構を搭載している。
3. **高精度 RTC 同期（`±0秒`）の仕組み**
   - BLE の RTC 書き込みは秒単位（ミリ秒切り捨て）のため、次の正秒（`.000`）の **35ms 手前**まで待機して次の秒を送信する。
   - ズレ秒数（`rtcDriftSec`）は `0x20` 読み取り**直後**のタイムスタンプで秒単位比較する（`0x21`/`0x05` 読み取り後に比較すると通信遅延で常に `-1秒` ズレるため禁止）。
4. **「Home 都市」と「アクティブ表示都市」の違い**
   - 相対アラーム（`+N分後`）は必ず `0x21` `byte[17]` の **アクティブ都市タイムゾーン＋時計 UTC RTC** 基準で計算する。
5. **【実機ダンプ検証済み】`0x21` の 24H / DST バイト位置（書き込みオペコードと逆順！）**
   - 書き込みコマンドは `0x24`＝24H、`0x25`＝DST だが、**読み取りレスポンス `0x21` では順番が逆** になっており、実機ダンプ（`21 04 04 00 00 00 00 01 [byte8] [byte9] ... [byte17]`）により以下が確定済み：
     - **`byte[8]` = Auto DST**（`0x00` OFF / `0x01` ON）
     - **`byte[9]` = 24H 表示**（`0x00` 12H / `0x01` 24H）
     - **`byte[17]` = アクティブ表示都市 index**（例：`0x1B` = `27` = `SINGAPORE`）
   - 絶対に `byte[8]` と `byte[9]` を取り違えないこと（Mobile `moser_protocol.dart`・Web `web/index.html`・回帰テスト `widget_test.dart` すべて実機ダンプ基準で統一済み）。
   - `writePref`（`...ecd5` への `[0x24/0x25, 0/1]` 書込）後は時計側のレジスタ反映を確実に拾うため最大 3 回リトライ（`350ms → 450ms → 600ms`）で `0x21` を再読込する。また未接続時は設定タブの 24H / DST トグルを無効化し、音声／AI コマンドでも未接続時の仮状態によるスキップを行わず常に明示 `targetValue` で送信する。
6. **iOS ネイティブ版（Flutter 3.50+ / Xcode 27+）の必須ルール**
   - **100% Swift Package Manager（CocoaPods 不使用）**：`flutter_secure_storage: ^11.2.0` とネイティブ `moser/voice` により CocoaPods 依存を完全排除。SPM 非対応プラグイン（旧 `speech_to_text` 等）を追加しないこと。
   - **Flutter 3.50+ Import**：`package:flutter/material.dart` ではなく `package:material_ui/material_ui.dart` を使用。
   - **SFSpeechRecognizer**：コールバックと無音タイマー（1.6s）は必ず `DispatchQueue.main.async` 上で実行すること。
   - **iOS BLE 再接続**：`device.isConnected == true`（`systemDevices` 経由）でも `_rtcChar` 等が未バインドの場合があるため、`connectAndAuth` で必ず Characteristic のバインド状態を確認すること。
   - **BLE 切断と再接続**：ハンドシェイク失敗時は GATT を閉じ、未認証のまま残った接続を再利用しないこと。失敗後も接続を残すと、アプリを完全終了するまで再接続が失敗し続ける。Android では GATT 切断直後（目安 6 秒未満）に再接続するとハンドシェイクが失敗するため、切断から `androidReconnectSettle` が経過するまで次の接続を待つこと。
   - **UI/UX & App Store 審査不変条件**：
     - 文字盤は実機 Off-Grid 造形の円形フュメ文字盤のみ（ケース・ベルトなし・筆記体ロゴは商標回避のため **`Off-Grid+`**、ヘッダーは **`OFF-GRID+ / Calibre D10 Companion`**）。
     - すべてのボタン・トグル・バッジ・波形は**選択中のフュメテーマ＋ダークグラス発光スタイル**に統一し、ハードコード緑色等を混入させないこと。
     - タブ切替に `AnimatedSwitcher` を使わないこと（高さ違いによる残像・ガタつき防止）。
     - API キーは Write-Only（保存後は一切再表示不可）、Custom AI エンドポイントは `https://` 必須（ローカル開発用の `http://localhost` / `http://127.0.0.1` のみ例外）、`m1_user_id` はロック表示＋編集ボタン展開を維持すること。
     - BLE `0x180A` の `Serial`（`0x2A25`）は実機でハードウェア番号と同じ値が返るため、Watch Device Info では非表示を維持すること。
     - **App Store 審査 & セキュリティ対応**：`PrivacyInfo.xcprivacy`（`Runner.app` バンドル済み）、`ITSAppUsesNonExemptEncryption = false`、`TARGETED_DEVICE_FAMILY = 1`（iPhone 専用）、縦画面固定（Portrait のみ）、6言語 `InfoPlist.strings`（`Runner.app` バンドル済み）、`PRIVACY.md`、`SUPPORT.md`、`SECURITY.md`、iOS Keychain `first_unlock_this_device`、Android `allowBackup="false"` & `usesCleartextTraffic="false"`、Tip Jar はストア実価格取得時のみ表示、ダーク `LaunchScreen.storyboard`、仮想時計 **Demo Mode（`Calibre D10 (Demo)`）**、BLE `connectionState` 自動切断検知、UI 文言の第三者商標非使用を維持すること。
     - `web/index.html` 更新時は必ず `web/sw.js` の `CACHE_NAME` をインクリメントすること。
7. **【`v1.1.0` 必須不変条件】WidgetKit / Live Activity / 天文コンプリケーション引き継ぎ仕様**
   - **App Group ID の完全分離（個人情報保護）**: `OFFGRID_APP_GROUP_ID` は `Debug.xcconfig` / `Release.xcconfig` にプレースホルダ（`group.com.offgridplus.app`）のみ置き、個人用 App Group ID は必ず `.gitignore` 済みの `mobile/ios/Flutter/LocalSigning.xcconfig` に記載すること。`Runner.entitlements` と `OffGridWidgetExtension.entitlements` の双方で `$(OFFGRID_APP_GROUP_ID)` を参照する。`PrivacyInfo.xcprivacy` には App Group `UserDefaults` 用に `1C8F.1` を宣言済み。
   - **WidgetKit リロード同期（実機 `chronod` 対策・検証済み）**:
     - `OffGridSharedSnapshot.widgetVisibleEquals` でウィジェット表示項目のみを比較し、`lastReloadedSnapshot` で重複リロードを完全排除する。
     - **フォアグラウンド（`.active`・バジェット免除）での 0ms 即時リロード（実機 41ms 検証済み）**: 起動直後 2 秒以内の自動同期（`appLaunchedAt < 2.0s` かつ `forceReload: false`）は App Group 保存＋`hasPendingWidgetReload = true` にとどめて起動時空撃ちを防止。それ以降に表示項目の実質的な変化（テーマ・都市・接続状態・バッテリー・DST オフセット）があれば **0ms で即座に `WidgetCenter.shared.reloadTimelines(ofKind: "OffGridHomeWidget")`** を発火し、`0.8s` 以内の連打は末尾1回に集約、`lastReloadedSnapshot` と同一なら一切リロードしない。
     - `OffGridWidgetProvider.getTimeline` は **3時間分（12エントリ × 15分、`.after(180分)`）** を生成し、自動更新回数を 24回/日 → 8回/日 へ圧縮して日次バジェットを温存する。
     - **ホーム都市連動**: 未接続時は `changeCitySlot(0)` / `makeHome` / `setLocalTimezoneAsHomeLocal` で即座に永続化＋`forceReload: true` 同期し、`disconnect()` 時に古い `_watchStatus` をクリアする。接続中はドロップダウン選択での空撃ちを防ぎ、時計へ書き込んだタイミング（`saveCities` / `_applyStatus(forceWidgetReload: true)`）で即時同期する。
     - **iOS `chronod` OS 制約とワンタップ再同期ボタン（iOS 17+ `RefreshOffGridWidgetIntent`）**: 本体アプリからの `reloadTimelines` は初回は 0.04 秒で即反映されるが、直後に連続で 2 回目以降を呼ぶと iOS `chronod` のクールダウン（約 15〜60 秒）により遅延実行される。このため Small / Medium ウィジェットに控えめな `22×22pt` の再同期ボタン（`↻` / `RefreshOffGridWidgetIntent`）を配置し、押した瞬間に `chronod` クールダウン・バジェット免除で最新のスナップショット（テーマ・都市・接続状態・バッテリー）を即座に再読み込みできるようにしている。
     - `OffGridWidgetEntryView` の `.id(renderIdentity)` と `offGridGlassBackground` の `bg.id(palette.id)` を維持すること（`Canvas` と `.containerBackground` の差分描画スキップ防止）。
     - App Group 共有は `UserDefaults` と永続パス `Library/Application Support/offgrid_widget_snapshot_v1.json` の二重アトミック保存とし、旧 `Library/Caches/` 互換フォールバックを含めて `updatedAt` が最新のものを採用する。
   - **Deep Link とコールドスタート競合防止**:
     - iOS `.systemSmall` ウィジェットは `Link(destination:)` を無視するため必ず `.widgetURL(...)` を使うこと。Medium ウィジェットは左/全体 `.widgetURL`（`quick` または `connect`）、右 Voice ピル専用 `Link`（`voice`）で分離する。
     - `AppDelegate.isFlutterWidgetBridgeReady` は Dart 側が `consumePendingDeepLink` を呼ぶまで `false` を維持し、コールドスタート時の URL を取りこぼさないこと。
   - **Live Activity（Linear Power Reserve 統一デザイン）& 任意 iPhone ローカル通知**:
     - **純粋フュメ文字盤＋Linear Power Reserve 計（ロック画面・アプリ内 1:1 統一）**: ロック画面 Live Activity（`48pt`）・Dynamic Island 展開時（`42pt`）・アプリ内ライブカウントダウンカード（`52px`）では文字盤周囲の重複円形リングを廃止し（横バーのない Dynamic Island `compactLeading` / `minimal` のみ円形リングを維持）、進捗表示を下部の **Linear Power Reserve 計**（21本長短バトン目盛り＋`#04070D` サファイア窓の溝＋フュメ発光バー＋左端 `● 🔔 0m` / 中央 `POWER RESERVE` / 右端 `+{N}m`）に一本化する。
     - **全 37 都市非見切れ＆12H 表記折り返し防止**: ロック画面 Live Activity では中央列2行目を都市名専用（`layoutPriority(1)` + `minimumScaleFactor(0.72)`）とし、鳴動時刻（`🔔 11:57 PM`）を右側カウントダウンの真下へ1行固定配置することで、最長の `SCHAFFHAUSEN`（12文字）・`LOS ANGELES`・`MEXICO CITY`・`SINGAPORE` や 12H 表記でも一切見切れ・折り返しが起きないこと。Small / Medium ウィジェットおよびアプリ内カウントダウンカードも縮小フィット対応済み。
     - `WatchViewModel.computeWatchAlarmRingDate` で `:00` 秒境界＆`rtcDriftSec` を補正し、`startedAt` を明示送信する。鳴動 `+2秒` 後のタイマー、`sceneWillEnterForeground` / `sceneDidBecomeActive`、`staleDate`（`DONE` 表示）、Flutter `_countdownTimer`（稼働中のみ 500ms 更新・終了時自動停止）で自動終了を保証する。
     - **発動スコープ不変条件（タイマー専用・時刻指定アラームでは起動しない）**: Live Activity およびアプリ内ライブカウントダウンは `setAlarm2InMinutes(...)`（`QuickRepeatMode.once` 時：Quick `+N分` スライダー / 音声・AI `alarm_in` / Golden Hour `-15m` ワンタップ）**のみ**で起動すること。`saveSelectedAlarm()`（AI `alarm_set` + `repeat_mask: 0` の時刻指定ワンタイムや Alarms タブ手動 `ONCE`）には連動させない（理由：時刻指定は 120 分超〜翌朝まで幅があり、iOS ActivityKit の 8 時間稼働上限に抵触するうえ Dynamic Island を長時間占有するため）。
     - 「端末にも通知（クイックアラーム）」は必ず **デフォルト OFF** を維持し、ON にした瞬間だけ通知許可を要求すること。iOS は `UNUserNotificationCenter`、Android は AlarmManager の exact alarm（`USE_EXACT_ALARM`）で予約する。途中停止（`cancelQuickOnceAlarm` / Alarm 2 OFF）時に予約通知を即キャンセルすること。鳴動後のカウントダウン終了では、届いた端末通知を消さないこと。
   - **オフライン天体コンプリケーション（Solar Horizon・季節星座・月齢）1:1 完全仕様**:
     - Swift（`OffGridAstronomyInfo` / `OffGridSolarHorizonView` in `mobile/ios/Shared/OffGridSharedState.swift`）と Dart（`AstronomyInfo` in `mobile/lib/domain/models/astronomy.dart`, `SolarHorizonWidget` in `mobile/lib/ui/core/solar_horizon.dart`）で **完全に同じ計算式・37都市緯度経度・星座座標・月齢ルール** を維持すること。
     - **日の出・日の入り**: NOAA 太陽赤緯・均時差式（天頂角 `90.833°`）で 100% オフライン計算。
     - **昼間の表現（`sunrise <= now <= sunset`）**: 上向き太陽軌道アーチ＋フュメ発光グラデーション＋動く太陽オーブ（アプリ 12 条・ウィジェット 8 条）。
     - **夜間の表現（日没後〜日の出前）**: 動く白い丸は描かず、アーチ内を **深い漆黒の夜空ドーム（`#02040A` 84% → `#050914` 50% → 透過）** で塗りつぶし、右端（日没点）に控えめなフュメ残照を添え、中央に **季節 × 南北半球の代表星座**（4 芒星主星＋繊細な星座ライン）を描画する。アプリ本体のみ右上に極小トラッキング（`8.5px, letterSpacing: 1.4`）で星座名を印字し、ウィジェットはミニマルにシルエットのみとする。
     - **季節 × 南北半球の代表星座マッピング（全 6 星座）**:

       | 半球（アクティブ都市の緯度 `lat`） | 対象月 | 星座 ID / 印字名 | 特徴・星構成 | 対象となる主な搭載都市 |
       | :--- | :--- | :--- | :--- | :--- |
       | **北半球** (`lat >= 0`) | **12〜2月（冬）** | `ORION` | 砂時計型 4 星（ベテルギウス・ベラトリックス・サイフ・リゲル）＋中央の斜め三つ星（7星・8線） | 東京・シンガポール・香港・ロンドン・パリ・シャフハウゼン・NY 等（30都市） |
       | **北半球** (`lat >= 0`) | **3〜5月（春）** | `URSA MAJOR` | 北斗七星・ひしゃく型（7星・7線） | 同上 |
       | **北半球** (`lat >= 0`) | **6〜8月（夏）** | `CYGNUS` | はくちょう座・北十字（デネブ・サドル・アルビレオ・両翼：5星・4線） | 同上 |
       | **北半球** (`lat >= 0`) | **9〜11月（秋）** | `CASSIOPEIA` | カシオペヤ座・象徴的な W 字型（5星・4線） | 同上 |
       | **南半球** (`lat < 0`) | **12〜5月** | `CRUX` | 南十字星（ガクルクス・アクルクス・ミモザ・イマイ＋エプシロン：5星・2線） | シドニー・オークランド・サンパウロ・ラパス・ヌメア・アピア・S. GEORGIA（7都市） |
       | **南半球** (`lat < 0`) | **6〜11月** | `SCORPIUS` | さそり座（アンタレス＋優美な曲線尾：7星・6線） | 同上 |

     - **アンティーク・ムーンフェイス（月齢連動 4 表情）＆ラベル仕様**（図解は冒頭 [`v1.1-antique-moon-face.svg`](./docs/v1.1-antique-moon-face.svg) を参照）：
       - 基準新月 `2000-01-06 18:14:00 UTC`（Epoch `947182440`）・朔望月 `29.53058867日` で月齢と位相 `phase ∈ [0.0, 1.0)` を計算。
       - 影側は背景より一段暗い漆黒 **`#03050A`**＋くっきりしたシルバー外周リム（アプリ `62% / 1.2px`・ウィジェット `68% / 1.1pt`）とし、クラシカルな高級時計（Breguet / Blancpain 等）に着想を得た **アンティーク・ムーンフェイス彫刻** を **光側半球（`litPath`）のみにクリップ描画**（欠けている部分は影に隠れ、満ちるにつれて表情が現れる）。
       - **月齢による 4 段階の表情変化（Dart / Swift 共通境界）**:

         | 位相フェーズ | `phase` 範囲（月齢目安） | 目の表現（アプリ 34px） | 目の表現（ウィジェット 15/16.5pt） | 口元・雰囲気 |
         | :--- | :--- | :--- | :--- | :--- |
         | **1. 新月（Slumber）** | `< 0.06` または `> 0.94`（0〜1.8日 / 27.8〜29.5日） | 下向きアーチの閉じた眠り目 | 下向きアーチの閉じた眠り目 | 控えめな静かな微笑み（大半が漆黒 `#03050A` に隠れる） |
         | **2. 満ちる月（Awakening）** | `0.06 < phase < 0.42`（1.8〜12.4日） | 上向き半開きのアーモンド目＋控えめな瞳 | 落ち着いた点目（`0.09r`） | やわらかな微笑み（右側の光から徐々に顔が現れる） |
         | **3. 満月（Radiant）** | `0.42 <= phase <= 0.58`（12.4〜17.1日） | 気品ある開いたアンティーク目（上瞼アーチ＋瞳 `0.062r`） | くっきりした点目（`0.11r`） | 深く温かな満面の微笑み（`w=±0.29r` / `depth=0.16r`） |
         | **4. 欠ける月（Repose）** | `0.58 < phase <= 0.94`（17.1〜27.8日） | 下向きアーチの穏やかな眠り目 | 下向きアーチの閉じた眠り目 | 安らかな微睡みの口元（左側の光が徐々に影へ戻る） |

       - **パーツ比率（半径 `r` 基準・中央密集を避けたクラシック広配分）**:
         - **アプリ（`34px` · `solar_horizon.dart`）**: 7パーツ完全彫刻 — 眉（`x=±0.17..±0.58r, y=-0.34r`）・目（`x=±0.37r, y=-0.15r`）・頬の陰影（`x=±0.52r, y=+0.16r, r*0.16`）・繊細な鼻筋（`y=-0.22r..+0.14r`）・口（`y=+0.38r`）・顎えくぼ（`y=+0.59r`）。インク色 `#0F172A` 68% / 補助線 `#1E293B` 36%。
         - **ウィジェット（昼 `15pt` / 夜 `16.5pt` · `OffGridSharedState.swift`）**: 小サイズ視認性のため目（`x=±0.37r, y=-0.16r`）と口（`y=+0.36r`）の 2 パーツに厳選し、インク `#0F172A` 72% でくっきり描画。
       - **ラベル**: `±12時間` 以内（`phase < 0.017 || >= 0.983` または `0.483..0.517`）のみ `NEW MOON` / `FULL MOON`、それ以外は正確な月齢 `MOON XX.X` を表示する。
     - **Hero カード背景統一**: アプリ本体の `_buildHeroDialCard` は `BackdropFilter(sigma: 18)` の透過ダークグラス＋ウィジェットと同一のフュメグラデーション＆左上放射グローを維持すること。
   - **UX 洗練仕様（`v1.1.0`）**:
     - **自動時刻同期（`±2秒` 以上）**: 設定タブのトグル `pref-auto-rtc-switch`（`SharedPreferences: moser_auto_rtc_sync`、デフォルト OFF）を ON にすると、接続時（`connectAndRead` / `_ensureConnected`）および接続中の ON 切替時に `WatchViewModel.shouldAutoSyncRtc`（`|rtcDriftSec| >= 2`）で自動 `syncRtc()` を実行する。これに伴い、手動「時刻同期」ボタンは **設定タブのみ** に集約（クイックタブの時計カードおよびコンパクトバーには配置しない）。
     - **起動時サイレント自動接続（`v1.1.1`）**: 設定タブのトグル `pref-auto-connect-switch`（`SharedPreferences: moser_auto_connect`、**デフォルト ON**）が ON かつ過去にペアリング済みの時計（`_lastWatchId`）がある場合、アプリ起動時およびフォアグラウンド復帰時（`WidgetsBindingObserver.didChangeAppLifecycleState(resumed)`）に `WatchViewModel.trySilentAutoConnect()` でフルスキャンなしの高速再接続（5秒クールダウン付き）を実行する。時計が圏外・スリープ中でも赤いエラーやピッカーを出さず静かに未接続待機し、常時接続やバックグラウンド通信を行わないため電池消費は最小。
     - **フライト到着・タイムゾーン自動提案バナー＆オプトイン基地局着陸通知（`v1.1.1`）**: アプリ内バナー（`travel-suggestion-banner`）は位置情報ゼロで、接続中（またはデモモード中）に端末の OS タイムゾーンと時計の現在ホーム都市の UTC オフセットに差があるときだけ全タブ最上部（ヒーローカードの上）に表示され、**1タップ（`applyTravelSuggestion`）** で現地都市をスロット 0 へ書き込み＋ウィジェット即時同期する。さらに設定の **「タイムゾーン変更を通知」**（`pref-travel-notify-switch`、**デフォルト OFF**）を有効にすると、6 言語のローカル通知を配信する。iOS は ON 時のみ通知と位置情報の許可を求め、`CLLocationManager.startMonitoringSignificantLocationChanges()`（`UIBackgroundModes: location`・連続 GPS 不使用・緯度経度は保存も送信もしない）でアプリ終了後も着陸直後に通知し、タップで `offgridplus://quick` を開く。表示中の二重通知は `.background` 限定で防ぐ。Android は通知許可のみを求め、位置情報は使わない。`ACTION_TIMEZONE_CHANGED` を受け、アプリが前面にないとき、保存済みホーム都市の IANA タイムゾーンと端末オフセットが違う場合に同じ文面の通知を出す。同じオフセットでは再通知しない。
     - **5タブ左右スワイプ**: `home_screen.dart` は `PageView.builder`（5ページ・各ページ独立 `ScrollController`）で左右スワイプ移動に対応し、スワイプ切替時は `HapticFeedback.selectionClick()` とキーボード自動収納を行う。タブバータップは残像防止のため `jumpToPage` を維持し、クイックタブの `HorologicalGaugeSlider` 上の横ドラッグはスライダー側が優先される。
     - **純粋音波リップル（音声入力ビジュアライザー）**: `voice_wave.dart` は中央のマイクアイコンや重い球体を置かず、微小発光中心点＋極細 5 重の同心円音波リップル＋2 重の逆回転即時 RMS 振動ハロー＋24 目盛り極細コンパスリングのみで構成する（高さ `110px` in Voice Stage・高感度パーセプチュアルカーブ `((raw - 0.07) / 0.52)^0.72`）。
     - **設定タブ専用のテーマ変更**: 誤タップ防止のため、ヘッダーおよびヒーローカードの `FumeDial` タップによるテーマ切替は廃止し、設定タブの「ダイヤルカラー（フュメテーマ）」からのみ変更可能とする。
     - **12H/24H & DST のアプリ・ウィジェット完全連動**: 時計の `0x21` 設定（`byte[8]=DST`, `byte[9]=24H`）および設定トグルに連動し、`formatClockTime` と `GmtCity.nowInCity(dstEnabled:)` / `utcOffsetLabel(dstEnabled:)` を通じてアプリ内の全時刻表示・TimePicker（`alwaysUse24HourFormat`）・GMT 各都市時刻と UTC オフセット・ライブアクティビティ／通知時刻・ウィジェット UTC オフセットを完全同期し、`LocalPrefsService`（`moser_is_24h` / `moser_is_dst`）へ永続化する。
     - **クロノメーター精度＆バッテリー履歴（`v1.1.1`）**: 実機接続時（手動・サイレント自動接続）および時刻同期（`syncRtc`）後に、`rtcDriftSec` と `batteryPercent` を端末内 `SharedPreferences`（`moser_watch_telemetry_v1`・最大90件・10分以内の同一値重複除外・デモモード除外）へ自動記録。設定タブの `ChronometerTelemetryCard`（外部ライブラリなしの純粋 `CustomPainter` 2本スパークライン）で最新ズレ・平均絶対ズレ・推定日差（`s/d`、`syncEvent` 跨ぎ除外）・バッテリー推定残日数を 6 言語で可視化する。
     - **GMT 昼夜＆営業時間インジケーター＆3D 天球儀 Watch Passport（`v1.1.1`）**: GMT タブの各都市行を NOAA `AstronomyInfo.compute` に基づく正確な昼夜判定＋現地 9:00–18:00 の営業中インジケーターへ刷新。Home 都市切替時に端末内 `SharedPreferences`（`moser_travel_journal_v1`・最大 2,000 件・10分以内の戻し誤操作を自動取消・`moser_distance_miles` で `km / mi` 切替・削除確認ダイアログ付き・手動追加の到着都市デフォルトは `SCHAFFHAUSEN`）へ大圏距離（Haversine 公式）付きで自動記録。`TravelJournalSheet` では **1本指慣性回転＋2本指ピンチズーム（地図タッチ時スクロール完全ロック）＋`3D/2D` 切替＋ソフト・トワイライト昼夜半影＋季節星座＋左リアルタイム文字盤＆右アンティーク・ムーンフェイス＋`Fumé / Noir` 装丁切替＋地球周回サブタイトル＋各旅の過去月齢** を備え、好きな 3D 角度のまま `RepaintBoundary` 3× PNG として共有可能。iOS は `UIActivityViewController`、Android はシステムの共有シートを使う（外部パッケージゼロ）。
     - **完全ボイス主役 UI（案B）**: テキスト入力欄とタップ実行チップを廃止し、中央の「タップして話す」ボイスステージ＋非タップ型の静かな 2×2 話しかけガイド（タイマー／アラーム／GMT 都市／時計設定）＋最近の操作履歴に統一。下部タブはオンデバイス時 `音声 / Voice`（マイクアイコン）、BYOK AI 設定時のみ `AI`（✨アイコン）に動的切替し、音声認識言語（`🎤 JA ▾`）は `setLang` 時にアプリ設定言語へ自動追従リセットされる（個別上書きも可）。
   - **iOS / Android 実装パリティ＆リリース引き継ぎマトリクス（AI エージェント向け 100% 引き継ぎ）**:
     - **バージョン一元管理**: `mobile/pubspec.yaml` の `version: 1.1.1+1` が Android（`flutter.versionName` / `flutter.versionCode`）・iOS `Runner`（`FLUTTER_BUILD_NAME` / `FLUTTER_BUILD_NUMBER`）・設定画面フッター（動的表示）の唯一の正。
       - **注意（App Store 提出前チェック）**: `mobile/ios/Runner.xcodeproj/project.pbxproj` の `OffGridWidgetExtension` ターゲットは現在 `MARKETING_VERSION = 1.0` / `CURRENT_PROJECT_VERSION = 1` になっているため、App Store Connect へアーカイブ提出する前にメインアプリ（`1.1.1` / `1`）と一致させること。
       - **Web 版（`web/`）**: `v1.1.0` 維持（`web/index.html`・`web/sw.js`）。モバイル専用の `v1.1.1` 機能（自動接続・通知・テレメトリ・Watch Passport）は Web 版には含まない。
     - **ネイティブブリッジ（`MethodChannel('offgrid/widget')` / `MethodChannel('offgrid/voice')`）の OS 別実装対応表**:

       | 機能 / メソッド | Dart 側ガード (`widget_bridge_service.dart` / `voice_input_service.dart`) | iOS ネイティブ実装 (`mobile/ios/Runner/`) | Android ネイティブ実装 (`mobile/android/.../moser_offgrid_mobile/`) |
       | :--- | :--- | :--- | :--- |
       | `shareImage` (Watch Passport PNG) | `_isIos \|\| _isAndroid` | `AppDelegate.swift` (`UIActivityViewController` + tmp PNG) | `MainActivity.kt` + `res/xml/file_paths.xml` (`FileProvider` + `Intent.ACTION_SEND`) |
       | `requestNotificationPermission` | `_canNotify` (`_isIos \|\| _isAndroid`) | `AppDelegate.swift` (`UNUserNotificationCenter`) | `MainActivity.kt` (`POST_NOTIFICATIONS` Android 13+) |
       | `scheduleQuickAlarmNotification` / `cancel...` | `_canNotify` | `AppDelegate.swift` (`UNTimeIntervalNotificationTrigger`) | `QuickAlarmNotify.kt` (`AlarmManager` `USE_EXACT_ALARM` + `BroadcastReceiver`) |
       | `setTravelNotifyConfig` | `_canNotify` | `AppDelegate.swift` (`CLLocationManager.startMonitoringSignificantLocationChanges`, `UIBackgroundModes: location`, 座標非保存) | `TravelNotify.kt` (`TravelTimezoneReceiver` で `ACTION_TIMEZONE_CHANGED` 監視、位置情報権限ゼロ) |
       | `syncSnapshot` | `_isIos \|\| _isAndroid` | `AppDelegate.swift` (`OffGridSharedSnapshot` + WidgetKit 即時更新) | `MainActivity.kt` (`TravelNotify` 用の保存済み Home 都市タイムゾーン同期のみ) |
       | `startLiveActivity` / `endLiveActivity` / `getSyncedTheme` / DeepLink | `_isIos` のみ | `AppDelegate.swift` + `OffGridWidgetExtension` (`ActivityKit` / `WidgetKit`) | 未実装（no-op） |
       | `startListening` / `stopListening` (`offgrid/voice`) | iOS & Android 両対応 | `AppDelegate.swift` (`SFSpeechRecognizer` + `AVAudioEngine`) | `VoiceInput.kt` (`SpeechRecognizer` + `RECORD_AUDIO`) |
       | BLE ハンドシェイク・再接続 | `moser_ble_service.dart` 共通 | CoreBluetooth 直接再接続 | Android 固有の切断後クールダウン待機（`androidReconnectSettleRemaining`）＆ `BLUETOOTH_SCAN` / `BLUETOOTH_CONNECT` 対応 |
     - **テストカバレッジ**: `flutter test` **30/30 パス**（Android 通知権限拒否時ガード・Android Watch Passport 共有・Android 再接続クールダウン・Bluetooth OFF 検知・pubspec バージョン表示テストまで網羅済み）。

---

## ローカル開発・テスト・実機ビルド

### Web 版（`web/`）
```bash
node --check web/serve.mjs && node --check web/sw.js && node --check web/test.mjs && npm test
PORT=8765 AUTH_USER=dev AUTH_PASS=devpass npm start
```

### iOS / Android ネイティブ版（`mobile/`, Flutter）
```bash
cd mobile
flutter pub get
flutter analyze
flutter test

# Android Release APK
flutter build apk --release

# iOS 実機ビルド & USB インストール（Xcode に Apple Team 設定後）
cd ios
xcodebuild -project Runner.xcodeproj -scheme Runner -configuration Release \
  -destination "id=<YOUR_IPHONE_UDID>" -allowProvisioningUpdates build
xcrun devicectl device install app --device <YOUR_IPHONE_UDID> \
  "$(find ~/Library/Developer/Xcode/DerivedData/Runner-*/Build/Products/Release-iphoneos/Runner.app -maxdepth 0 | head -n 1)"
```

---

## ドネーションウェア & ストア審査（Tip Jar）

Off-Grid+ は**全機能完全無料・広告なし・サブスクリプションなし**のドネーションウェアです。

- **iOS アプリ内（Apple 公式 StoreKit 2 消耗型 IAP）**：設定画面最下部の **Support Off-Grid+ (Tip Jar)** から任意で応援可能（外部決済リンクは審査ガイドライン 3.1.1 準拠のため非設置）。App Store Connect には以下の 3 つの消耗型（Consumable）Product ID を USD 基準で登録します：
  - `offgrid_tip_coffee` — `$2.99 USD`（Coffee）
  - `offgrid_tip_lunch` — `$7.99 USD`（Lunch）
  - `offgrid_tip_patron` — `$14.99 USD`（Watchmaker Patron）
- **Android アプリ内（Google Play Billing 消耗型）**：同じ 3 つの Product ID を Play Console の one-time product として登録します。価格が取れたときだけ設定画面に Tip Jar を出します。アプリ内に外部決済リンクは置きません。
- **GitHub / LP**：[`.github/FUNDING.yml`](./.github/FUNDING.yml) および [docs/index.html](./docs/index.html) にて GitHub Sponsors（および任意の Buy Me a Coffee / Ko-fi）へ対応。

---

## ライセンス・サポート・プライバシーポリシー

- **サポートページ**: [SUPPORT.md](./SUPPORT.md)（App Store Connect の Support URL としてそのまま利用可能）
- **プライバシーポリシー**: [PRIVACY.md](./PRIVACY.md)（App Store Connect の Privacy Policy URL としてそのまま利用可能。iOS `PrivacyInfo.xcprivacy` および `ITSAppUsesNonExemptEncryption = NO` 同梱済み）
- **ライセンス**: [AGPL-3.0 License](./LICENSE) — 個人利用・オープンソースでの利用や改変は自由ですが、**無保証（AS IS）・自己責任** でのご利用となります。クローズドな商用アプリ／企業・時計ブランドでの採用やカスタマイズをご希望の場合は、デュアルライセンス（商用ライセンス）として個別にご相談いただけます（[GitHub Issues](https://github.com/kaz-okuhata/offgrid-plus/issues) またはプロフィールよりご連絡ください）。
