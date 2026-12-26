# Privacy Policy / プライバシーポリシー — Off-Grid+

**Last Updated / 最終更新日**: 2026-12-26

> **Language**: **English** | [日本語](#日本語プライバシーポリシー)

---

## English

**Off-Grid+** is an unofficial, open-source companion application for compatible Calibre D10 / Off-Grid Bluetooth Low Energy (BLE) watches. The developer does **not** operate any analytics, advertising, tracking, or user-account backend servers.

### 1. Data We Collect
- **None.** Off-Grid+ does not collect, store, sell, or transmit your personal information to the developer.

### 2. Data Stored Locally on Your Device
All settings are stored strictly on your device:
- **App Preferences** (`UserDefaults` / `SharedPreferences`): display theme, language, chime toggle, last connected watch identifier, recent AI command history, and your optional `m1_user_id`.
- **Optional BYOK AI API Key** (`iOS Keychain` / `Android Keystore`): encrypted on-device and write-only (never displayed again after saving).

### 3. Device Permissions Used
- **Bluetooth (`NSBluetoothAlwaysUsageDescription`)**: Used solely to communicate directly with your compatible watch over BLE GATT to read battery/device info and write alarms, GMT cities, RTC time, and display preferences.
- **Microphone & Speech Recognition (`NSMicrophoneUsageDescription`, `NSSpeechRecognitionUsageDescription`)**: Used solely when you tap the microphone button in the AI tab to transcribe your spoken watch command into text. Audio is never uploaded to the developer.
- **Optional Notifications (Default OFF)**: Requested **only** if you enable *Timezone Change Alert* or *Also Notify on This Phone (Quick Alarm)* in Settings. Timezone alerts show a local notice when the phone's timezone differs from the watch Home city while the app is not on screen. On Android this uses the OS timezone-change broadcast and does not use location. Quick Alarm alerts fire on the phone at the Alarm 2 ring time. On Android this also uses the exact-alarm capability so the notice can arrive at that ring time.
- **Optional Location — Significant Location Changes (`NSLocationAlwaysAndWhenInUseUsageDescription`, iOS only, Default OFF)**: Requested **only** on iOS if you explicitly enable *Timezone Change Alert* in Settings. Used solely as a low-power cell-tower handover wake trigger after flights so the app can compare your iPhone's OS timezone against your watch's GMT Home City and show a local notification. Coordinates are **never** read, stored, logged, or transmitted off your device.

### 4. Optional Third-Party AI Services (BYOK)
- By default, Off-Grid+ operates **100% offline** using its built-in local parser.
- If you voluntarily configure an AI provider (**OpenAI**, **Google Gemini**, **Anthropic Claude**, or a **Custom** endpoint) with your own API key in Settings, only the command text you submit (along with current time and active city name) is sent directly from your device to your chosen AI provider to parse watch commands. Each provider's own privacy policy applies to those requests.

### 5. Optional In-App Tip Jar (App Store / Google Play)
- All features of Off-Grid+ are 100% free with no ads or subscriptions.
- If you choose to send an optional tip on iOS or Android, payment processing is handled entirely by Apple through the App Store (StoreKit) or by Google through Google Play Billing. The developer never receives your payment details, billing address, Apple ID, or Google account.

### 6. Unofficial Disclaimer
Off-Grid+ is an independent personal project and is not affiliated with, endorsed by, or sponsored by any watch manufacturer. Provided "AS IS" under the [AGPL-3.0 License](./LICENSE) (commercial dual-licensing available upon inquiry).

### 7. Contact
For questions or issues, please open an issue on the GitHub repository:
`https://github.com/kaz-okuhata/offgrid-plus/issues`

---

## 日本語（プライバシーポリシー）

**Off-Grid+** は、互換性のある Calibre D10 / Off-Grid Bluetooth Low Energy（BLE）時計向けの非公式オープンソース・コンパニオンアプリです。開発者は、解析・広告・トラッキング・ユーザーアカウント管理用の外部サーバーを**一切運用していません**。

### 1. 開発者が収集する情報
- **ありません。** Off-Grid+ はユーザーの個人情報を開発者側へ収集・保存・送信・第三者提供しません。

### 2. 端末内にのみ保存されるデータ
すべての設定データはユーザーの端末内にのみ保存されます：
- **アプリ設定**（`UserDefaults` / `SharedPreferences`）：フュメテーマ、表示言語、完了音設定、前回接続した時計の識別子、AI 操作履歴、任意設定の `m1_user_id`。
- **任意の BYOK AI API キー**（`iOS Keychain` / `Android Keystore`）：端末内で暗号化保存され、設定後は画面から再表示できない Write-Only 方式で管理されます。

### 3. 使用する端末権限
- **Bluetooth**：互換時計と BLE GATT で直接通信し、バッテリー・端末情報の読み取り、アラーム・GMT 都市・内部時刻（RTC）・表示設定の書き込みを行うためのみに使用します。
- **マイクおよび音声認識**：AI タブでマイクボタンを押した際、話しかけた時計操作コマンドを文字起こしするためのみに使用します。音声データが開発者へ送信されることはありません。
- **任意の通知（デフォルト OFF）**：設定画面で **「タイムゾーン変更を通知」** または **「端末にも通知（クイックアラーム）」** を ON にした場合のみ許可を求めます。タイムゾーン変更の通知は、アプリが前面にないとき、端末のタイムゾーンと時計のホーム都市が違うことを知らせます。Android は OS のタイムゾーン変更を使い、位置情報は使いません。クイックアラームの通知は、Alarm 2 の鳴動時刻に端末へ出します。Android ではその時刻に届けるため、正確なアラームの権限も使います。
- **任意の位置情報（大幅な位置変化・iOS のみ・デフォルト OFF）**：iOS で **「タイムゾーン変更を通知」** を ON にした場合のみ許可を求めます。フライト着陸後の携帯基地局切替を低消費電力トリガーとして使い、iPhone の OS タイムゾーンと時計のホーム都市の差を端末内で照合してローカル通知するためだけに使用します。緯度・経度などの位置座標は**一切読み取り・保存・外部送信しません**。

### 4. 任意の外部 AI サービス（BYOK）について
- 初期状態では **100% オフライン**（端末内ローカルパーサー）で動作します。
- ユーザーが設定画面で任意に AI プロバイダー（**OpenAI** / **Google Gemini** / **Anthropic Claude** / **Custom**）とご自身の API キーを設定した場合に限り、入力した指示テキスト（および現在時刻・アクティブ都市名）が端末から選択した AI プロバイダーへ直接送信されます。この通信には各 AI プロバイダーのプライバシーポリシーが適用されます。

### 5. 任意のアプリ内 Tip Jar（App Store / Google Play 決済）について
- Off-Grid+ の全機能は完全無料・広告なし・サブスクリプションなしで利用できます。
- iOS または Android アプリ内で任意のチップ（Tip Jar）を贈る場合、決済処理はすべて Apple（App Store / StoreKit）または Google（Google Play のアプリ内課金）によって行われます。クレジットカード情報・請求先住所・Apple ID・Google アカウントなどの決済情報が開発者へ送信されることはありません。

### 6. 非公式アプリに関する免責事項
本アプリは個人開発の非公式ソフトウェアであり、いかなる時計メーカーとも関係ありません。[AGPL-3.0 License](./LICENSE) に基づき無保証（AS IS）・自己責任にて提供されます（商用ライセンスは別途ご相談ください）。

### 7. お問い合わせ
ご質問・不具合報告は GitHub リポジトリの Issues までお願いいたします：
`https://github.com/kaz-okuhata/offgrid-plus/issues`
