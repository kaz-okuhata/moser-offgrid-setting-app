# Support / サポート — Off-Grid+

> **Language / 言語**: **日本語** | [English](#english-support)

**Off-Grid+**（Calibre D10 / Off-Grid 互換 BLE コンパニオンアプリ）の公式サポートページです。  
接続方法・よくある質問・不具合報告の方法をまとめています。

---

## クイック接続ガイド（初回 30 秒）

1. **純正アプリを完全終了する**  
   Bluetooth LE（BLE）は 1対1 接続のため、純正の時計アプリがバックグラウンドで開いていると `Off-Grid+` から時計を見つけられません。まずタスクキルしてください。
2. **基本はゲストモード（`m1_user_id = 0`）のまま接続**  
   時計が未紐付け状態（純正アプリ側で時計の登録を解除した状態）であれば、ID を調べずに **`0` のまま** すぐ接続できます。
3. **「接続」をタップして Bluetooth を許可**  
   一度接続すると時計を端末に記憶し、2回目以降はスキャン待ちなしで高速再接続します。

> **実機をお持ちでない場合 / 動作確認のみの場合**: 初回画面または **設定タブ →「デモモードで試す」** から仮想時計（`Calibre D10 (Demo)`）に接続し、すべての機能をそのまま体験できます。

---

## よくある質問（FAQ）

### Q1. 「時計が見つかりませんでした」と表示されます
- ① 純正アプリがバックグラウンドで起動していないか確認し、完全に終了してください。
- ② 時計本体のプッシャーを 1回押してスリープを解除してください。
- ③ iPhone / Android の Bluetooth が ON になっており、時計がすぐ近くにあるか確認してください。

### Q2. 認証エラー（`0xE1`）が出ます
- 時計本体が純正アプリのアカウント ID（`m1_user_id`）と紐付いた状態です。
- **おすすめ（ID 調査不要）**: 純正アプリ側で時計の登録を解除すれば、`Off-Grid+` の `m1_user_id = 0`（ゲスト）のまま単独で利用できます。
- **純正アプリと併用したい場合**: [README.md](./README.md) の手順で一度だけ `m1_user_id` を取得し、設定タブの「時計アカウント認証」へ入力してください。

### Q3. クイック Alarm 2 の「1回だけ」設定はどう動きますか？なぜ 3 分設定でも少しズレるのですか？
- 指定時刻に 1回だけ鳴動するように書き込み（`mask=0x00, enabled=1`）、鳴動時刻を過ぎた後の次回接続時にアプリ側で自動的に OFF へ戻します。パスタのタイマーやパワーナップなど、日常の単発タイマーとして安心してお使いいただけます。
- **ご注意（時計の性質による `±30秒` の丸め誤差と実際の設定時刻）**:
  - 時計本体のアラームは **「時・分」単位のみ** で保存され、**毎分ちょうど `:00` 秒に鳴動** するハードウェア仕様です（秒単位タイマーはありません）。
  - そのため `+N分` 設定時は、現在時刻の秒を四捨五入します（`00〜29秒` は切り捨て、`30〜59秒` は `+1分` 繰り上げ）。
  - **例（`+3分` 設定時）**: `12:00:10` にセット → **`12:03:00`**（待ち時間 **2分50秒**）／`12:00:40` にセット → **`12:04:00`**（待ち時間 **3分20秒**）。実際の待ち時間は常に **設定分数 ±30秒以内**（`+3分` なら **2分31秒〜3分30秒**）になり、Dynamic Island のカウントダウンもこの実鳴動時刻に正確に一致します。

### Q4. AI アシスタントの API キーは安全ですか？
- API キーは **iOS Keychain / Android Keystore に端末内暗号化保存** され、設定後は画面上から二度と閲覧できない Write-Only 設計です。開発者のサーバーへは一切送信されません（オフライン時は内蔵パーサーで自動動作します）。

### Q5. 別の時計へ切り替えたいときは？
- **設定タブ →「別の時計へ変更」** をタップすると、記憶している時計をリセットして新しくスキャンできます。近くに複数台ある場合は時計画面と同じ 4桁コード（`#XXXX`）と電波距離順で表示されます。

### Q6. アプリ内 Tip Jar（開発者応援）を使わなくても全機能使えますか？返金方法は？
- はい、**課金なしで全機能が 100% 無料・広告なし**でご利用いただけます。Tip Jar は完全に任意の応援チップ（消耗型 IAP）です。
- 誤って購入された場合などの返金手続きは、Apple の公式窓口 [reportaproblem.apple.com](https://reportaproblem.apple.com/) から申請してください（決済はすべて Apple が管理しています）。

---

## お問い合わせ・不具合報告

ご質問・ご要望・不具合のご報告は、GitHub Issues よりお知らせください：
- **GitHub Issues**: https://github.com/kaz-okuhata/offgrid-plus/issues
- **プライバシーポリシー**: [PRIVACY.md](./PRIVACY.md)
- **ライセンス / 免責事項**: [AGPL-3.0 License](./LICENSE)（個人利用・OSS は無料／商用ライセンスは別途相談・無保証）

---

## English Support

Welcome to the official support page for **Off-Grid+** (Unofficial Calibre D10 / Off-Grid BLE Companion App).

### Quick 30-Second Setup
1. **Force-quit the official watch app** in the background (BLE allows only one active connection at a time).
2. **Use Guest Mode (`m1_user_id = 0`) by default**: If your watch is unbound from the official app, `0` works immediately with zero ID lookup.
3. **Tap Connect and allow Bluetooth**: Once connected, your watch is remembered locally for fast direct reconnect on future launches.

> **No physical watch nearby?** Tap **Try Demo Mode** on the welcome sheet or under **Settings** to explore every feature using the virtual `Calibre D10 (Demo)` watch.

### Frequently Asked Questions (FAQ)

- **Watch Not Found**: Ensure the official app is force-quit, press the watch pusher once to wake it up, and keep Bluetooth enabled nearby.
- **Auth Mismatch (`0xE1`)**: The watch is bound to an official app account ID. Either unpair the watch in the official app to use Guest Mode (`0`), or set your `m1_user_id` under **Settings → Watch Account Auth** (see [README.en.md](./README.en.md)).
- **One-Shot ("Once") Quick Alarm 2 & Why `+3 min` Can Vary by `±30s`**: Writes `mask=0x00, enabled=1` so it rings once at the target time, and automatically turns Alarm 2 OFF on your next reconnect after expiration. Because the watch hardware stores alarms at 1-minute resolution only (always ringing at `:00` seconds), `+N min` rounds current seconds to the nearest minute (`00–29s` rounds down; `30–59s` rounds up `+1 min`). For example, setting `+3 min` at `12:00:10` schedules `12:03:00` (2m 50s wait), while setting it at `12:00:40` schedules `12:04:00` (3m 20s wait). The actual wait is always within **±30 seconds** (`2m 31s – 3m 30s` for `+3m`), and Dynamic Island counts down to that exact watch ring second.
- **BYOK AI API Key Privacy**: Stored encrypted in iOS Keychain / Android Keystore (write-only; never revealed again). Command text goes directly from your device to your chosen AI provider, never to the developer.
- **Switching Watches**: Go to **Settings → Switch Watch** to forget the remembered watch and scan again (multi-watch pickers show `#XXXX` and sort by proximity).
- **In-App Tip Jar & Refunds**: Every feature of Off-Grid+ is **100% free** with no ads or subscriptions. The iOS Tip Jar is strictly optional. Because all payments are processed by Apple, any refund requests must be submitted through [reportaproblem.apple.com](https://reportaproblem.apple.com/).

### Contact & Links
- **Report an Issue / Ask a Question**: https://github.com/kaz-okuhata/offgrid-plus/issues
- **Privacy Policy**: [PRIVACY.md](./PRIVACY.md)
- **License / Disclaimer**: [AGPL-3.0 License](./LICENSE) (Free open-source for personal use; commercial dual-licensing available; provided AS IS)
