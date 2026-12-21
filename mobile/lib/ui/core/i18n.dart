import '../../domain/models/moser_protocol.dart';

/// Complete 6-language localization (JA / EN / FR / DE / IT / ES) matching Web Edition v0.5.
class AppStrings {
  const AppStrings({
    required this.code,
    required this.connect,
    required this.reload,
    required this.disconnect,
    required this.disconnected,
    required this.syncBtn,
    required this.ready,
    required this.tabQuick,
    required this.tabAlarms,
    required this.tabCities,
    required this.tabSettings,
    required this.quickTitle,
    required this.fromNow,
    required this.ringAt,
    required this.nowLabel,
    required this.minUnit,
    required this.setA2,
    required this.nlTitle,
    required this.nlHint,
    required this.nlGuide,
    required this.send,
    required this.alarmsTitle,
    required this.alarm1Label,
    required this.alarm2Label,
    required this.everyday,
    required this.weekdays,
    required this.weekends,
    required this.none,
    required this.days,
    required this.saveWatch,
    required this.gmtTitle,
    required this.activeLbl,
    required this.useLocalHome,
    required this.addCity,
    required this.gmtHint,
    required this.dialThemeTitle,
    required this.prefsTitle,
    required this.pref24h,
    required this.pref24hSub,
    required this.prefDst,
    required this.prefDstSub,
    required this.prefSound,
    required this.prefSoundSub,
    required this.prefRtc,
    required this.prefRtcSub,
    required this.syncNow,
    required this.authTitle,
    required this.saveUid,
    required this.authHint,
    required this.moods,
    required this.errPrefix,
    required this.step1,
    required this.step2,
    required this.step3,
    required this.step4,
    required this.errHandshakeTimeout,
    required this.msgConnecting,
    required this.msgDisconnected,
    required this.errNoWatchFound,
    required this.msgCitiesBusy,
    required this.msgCitiesOk,
    required this.errMaxCities,
    required this.msgPrefsBusy,
    required this.msgPrefsOk,
    required this.msgRtcBusy,
    required this.msgRtcOk,
    required this.pickWatchTitle,
    required this.cancel,
    required this.editBtn,
    required this.doneBtn,
    required this.tapToEdit,
    required this.prefLang,
    required this.prefLangSub,
    required this.aiTitle,
    required this.aiProviderLbl,
    required this.aiModelLbl,
    required this.aiApiKeyLbl,
    required this.aiBaseUrlLbl,
    required this.aiSaveBtn,
    required this.aiSavedMsg,
    required this.aiHint,
    required this.aiLocalBadge,
    required this.errAiNoAction,
    required this.msgQuickAutoOff,
    required this.modeOnce,
  });

  final String code;
  final String connect;
  final String reload;
  final String disconnect;
  final String disconnected;
  final String syncBtn;
  final String ready;
  final String tabQuick;
  final String tabAlarms;
  final String tabCities;
  final String tabSettings;
  final String quickTitle;
  final String fromNow;
  final String ringAt;
  final String nowLabel;
  final String minUnit;
  final String setA2;
  final String nlTitle;
  final String nlHint;
  final String nlGuide;
  final String send;
  final String alarmsTitle;
  final String alarm1Label;
  final String alarm2Label;
  final String everyday;
  final String weekdays;
  final String weekends;
  final String none;
  final List<String> days;
  final String saveWatch;
  final String gmtTitle;
  final String activeLbl;
  final String useLocalHome;
  final String addCity;
  final String gmtHint;
  final String dialThemeTitle;
  final String prefsTitle;
  final String pref24h;
  final String pref24hSub;
  final String prefDst;
  final String prefDstSub;
  final String prefSound;
  final String prefSoundSub;
  final String prefRtc;
  final String prefRtcSub;
  final String syncNow;
  final String authTitle;
  final String saveUid;
  final String authHint;
  final List<String> moods;
  final String errPrefix;
  final String step1;
  final String step2;
  final String step3;
  final String step4;
  final String errHandshakeTimeout;
  final String msgConnecting;
  final String msgDisconnected;
  final String errNoWatchFound;
  final String msgCitiesBusy;
  final String msgCitiesOk;
  final String errMaxCities;
  final String msgPrefsBusy;
  final String msgPrefsOk;
  final String msgRtcBusy;
  final String msgRtcOk;
  final String pickWatchTitle;
  final String cancel;
  final String editBtn;
  final String doneBtn;
  final String tapToEdit;
  final String prefLang;
  final String prefLangSub;
  final String aiTitle;
  final String aiProviderLbl;
  final String aiModelLbl;
  final String aiApiKeyLbl;
  final String aiBaseUrlLbl;
  final String aiSaveBtn;
  final String aiSavedMsg;
  final String aiHint;
  final String aiLocalBadge;
  final String errAiNoAction;
  final String msgQuickAutoOff;
  final String modeOnce;

  String msgAiParsing(String provider, String model) => switch (code) {
        'ja' => '$provider ($model) で解析中...',
        'fr' => 'Analyse via $provider ($model)...',
        'de' => 'Analysiere mit $provider ($model)...',
        'it' => 'Analisi con $provider ($model)...',
        'es' => 'Analizando con $provider ($model)...',
        _ => 'Parsing with $provider ($model)...',
      };

  String editSlot(int s) => switch (code) {
        'ja' => 'Alarm $s を編集',
        'fr' => 'Modifier Alarme $s',
        'de' => 'Alarm $s bearbeiten',
        'it' => 'Modifica Sveglia $s',
        'es' => 'Editar Alarma $s',
        _ => 'Edit Alarm $s',
      };

  String step5(int uid) => switch (code) {
        'ja' => '5/5: ハンドシェイク認証中 (ID=$uid)...',
        'fr' => '5/5 : Authentification (ID=$uid)...',
        'de' => '5/5: Handshake-Auth (ID=$uid)...',
        'it' => '5/5: Autenticazione (ID=$uid)...',
        'es' => '5/5: Autenticando (ID=$uid)...',
        _ => '5/5: Authenticating handshake (ID=$uid)...',
      };

  String errAuth(String hex, int uid) => switch (code) {
        'ja' => '認証エラー (0x$hex)。設定タブの m1_user_id ($uid) を確認してください。',
        'fr' => 'Erreur d\'auth (0x$hex). Vérifiez m1_user_id ($uid) dans Réglages.',
        'de' => 'Auth-Fehler (0x$hex). Prüfe m1_user_id ($uid) im Setup.',
        'it' => 'Errore auth (0x$hex). Controlla m1_user_id ($uid) in Impost.',
        'es' => 'Error de auth (0x$hex). Revisa m1_user_id ($uid) en Ajustes.',
        _ => 'Auth error (0x$hex). Check m1_user_id ($uid) in Settings.',
      };

  String msgConnected(String name) => switch (code) {
        'ja' => '接続・読み取り完了 ($name)',
        'fr' => 'Connecté et synchronisé ($name)',
        'de' => 'Verbunden & ausgelesen ($name)',
        'it' => 'Connesso e letto ($name)',
        'es' => 'Conectado y sincronizado ($name)',
        _ => 'Connected & synced ($name)',
      };

  String msgAlarmInBusy(int m) => switch (code) {
        'ja' => 'Alarm 2 を +$m分後 にセット中...',
        'fr' => 'Réglage Alarme 2 dans +$m min...',
        'de' => 'Stelle Alarm 2 auf +$m Min...',
        'it' => 'Imposto Sveglia 2 tra +$m min...',
        'es' => 'Fijando Alarma 2 en +$m min...',
        _ => 'Setting Alarm 2 for +$m min...',
      };

  String msgAlarmInOk(String hhmm, int m) => switch (code) {
        'ja' => 'Alarm 2 を $hhmm (+$m分後) にセットしました！',
        'fr' => 'Alarme 2 réglée à $hhmm (+$m min) !',
        'de' => 'Alarm 2 auf $hhmm (+$m Min) gestellt!',
        'it' => 'Sveglia 2 impostata alle $hhmm (+$m min)!',
        'es' => '¡Alarma 2 fijada a las $hhmm (+$m min)!',
        _ => 'Alarm 2 set to $hhmm (+$m min)!',
      };

  String msgAlarmSaveBusy(int s, String hhmm) => switch (code) {
        'ja' => 'Alarm $s を $hhmm に書き込み中...',
        'fr' => 'Écriture Alarme $s ($hhmm)...',
        'de' => 'Schreibe Alarm $s ($hhmm)...',
        'it' => 'Salvataggio Sveglia $s ($hhmm)...',
        'es' => 'Guardando Alarma $s ($hhmm)...',
        _ => 'Writing Alarm $s ($hhmm)...',
      };

  String msgAlarmSaveOk(int s, String hhmm, bool on) {
    final st = on ? 'ON' : 'OFF';
    return switch (code) {
      'ja' => 'Alarm $s を $hhmm ($st) に保存しました！',
      'fr' => 'Alarme $s enregistrée à $hhmm ($st) !',
      'de' => 'Alarm $s auf $hhmm ($st) gespeichert!',
      'it' => 'Sveglia $s salvata alle $hhmm ($st)!',
      'es' => '¡Alarma $s guardada a las $hhmm ($st)!',
      _ => 'Alarm $s saved to $hhmm ($st)!',
    };
  }

  String msgAlarmOffBusy(int s) => switch (code) {
        'ja' => 'Alarm $s をOFFにしています...',
        'fr' => 'Désactivation Alarme $s...',
        'de' => 'Schalte Alarm $s AUS...',
        'it' => 'Spegnimento Sveglia $s...',
        'es' => 'Apagando Alarma $s...',
        _ => 'Turning Alarm $s OFF...',
      };

  String msgAlarmOffOk(int s) => switch (code) {
        'ja' => 'Alarm $s をOFFにしました',
        'fr' => 'Alarme $s désactivée',
        'de' => 'Alarm $s ausgeschaltet',
        'it' => 'Sveglia $s spenta',
        'es' => 'Alarma $s desactivada',
        _ => 'Alarm $s turned OFF',
      };

  String rtcDrift(int sec) {
    final s = '${sec >= 0 ? '+' : ''}$sec';
    return switch (code) {
      'ja' => '現在ズレ: $s秒',
      'fr' => 'Décalage actuel : ${s}s',
      'de' => 'Aktuelle Abweichung: ${s}s',
      'it' => 'Scarto attuale: ${s}s',
      'es' => 'Desfase actual: ${s}s',
      _ => 'Current drift: ${s}s',
    };
  }

  String rtcDriftWarn(int sec) {
    final s = '${sec >= 0 ? '+' : ''}$sec';
    return switch (code) {
      'ja' => '時計の内部時刻が $s秒 ズレています（「時刻同期」で補正できます）',
      'fr' => 'L\'horloge interne a un décalage de ${s}s (utilisez Synchroniser)',
      'de' => 'Die interne Uhr weicht um ${s}s ab (mit Zeit sync korrigieren)',
      'it' => 'L\'orologio interno è fuori di ${s}s (tocca Sincronizza)',
      'es' => 'El reloj interno tiene un desfase de ${s}s (pulsa Sincronizar)',
      _ => 'Watch clock is off by ${s}s (tap Sync Time to correct)',
    };
  }

  String errNlParse(String text) => switch (code) {
        'ja' => '解釈できませんでした: "$text"',
        'fr' => 'Commande incomprise : "$text"',
        'de' => 'Nicht verstanden: "$text"',
        'it' => 'Comando non riconosciuto: "$text"',
        'es' => 'No se pudo interpretar: "$text"',
        _ => 'Could not understand: "$text"',
      };

  String msgUidSaved(int uid) => switch (code) {
        'ja' => 'm1_user_id = $uid を端末に保存しました',
        'fr' => 'm1_user_id = $uid enregistré localement',
        'de' => 'm1_user_id = $uid lokal gespeichert',
        'it' => 'm1_user_id = $uid salvato localmente',
        'es' => 'm1_user_id = $uid guardado localmente',
        _ => 'Saved m1_user_id = $uid locally',
      };

  String decodeWeekdays(int mask) {
    if (mask == 0) return modeOnce;
    if (mask == MoserProtocol.everydayMask) return everyday;
    if (mask == MoserProtocol.weekdaysMask) return weekdays;
    if (mask == MoserProtocol.weekendsMask) return weekends;
    final list = <String>[];
    for (var i = 0; i < 7; i++) {
      if (((mask >> i) & 1) != 0) list.add(days[i]);
    }
    return list.isEmpty ? modeOnce : list.join(', ');
  }

  static const List<String> supportedCodes = ['ja', 'en', 'fr', 'de', 'it', 'es'];

  static AppStrings of(String code) => _map[code] ?? _map['en']!;

  static const Map<String, AppStrings> _map = {
    'ja': AppStrings(
      code: 'ja',
      connect: 'BLE接続',
      reload: '再読込',
      disconnect: '切断',
      disconnected: '● 未接続',
      syncBtn: '時刻同期',
      ready: '準備完了。「BLE接続」または下のスライダーから時計を操作できます。',
      tabQuick: 'クイック',
      tabAlarms: 'アラーム',
      tabCities: 'GMT都市',
      tabSettings: '設定',
      quickTitle: 'Alarm 2 · タイマー感覚でセット',
      fromNow: '今から',
      ringAt: '鳴動予定',
      nowLabel: '現在',
      minUnit: '分',
      setA2: 'Alarm 2 をセット',
      nlTitle: 'ことばでセット（アラーム・都市）',
      nlHint: '例:「パスタ8分後」「アラーム1を6:30」「東京をホーム」',
      nlGuide: 'そのまま言葉で入力するだけで、アラームや都市・設定をセットできます（AI設定時はより柔軟に解析、オフライン時はローカル解析）。',
      send: '送信',
      alarmsTitle: 'アラーム 1 & 2（タップして編集）',
      alarm1Label: 'Alarm 1 (固定)',
      alarm2Label: 'Alarm 2 (クイック)',
      everyday: '毎日',
      weekdays: '平日',
      weekends: '週末',
      none: 'なし',
      days: ['日', '月', '火', '水', '木', '金', '土'],
      saveWatch: '時計へ保存',
      gmtTitle: 'GMT / ワールドタイム（最大6都市）',
      activeLbl: '表示中',
      useLocalHome: '端末のタイムゾーンをHomeに設定',
      addCity: '＋ 都市を追加',
      gmtHint: '※先頭（Home）が時計の基準タイムゾーンになり、GMT 1〜5 は時計本体のプッシャーで切り替えられる都市リストです。',
      dialThemeTitle: 'ダイヤルカラー（フュメテーマ）',
      prefsTitle: '時計の基本設定',
      pref24h: '24時間表示',
      pref24hSub: 'OFF で 12時間 (AM/PM) 表示',
      prefDst: 'サマータイム自動調整 (Auto DST)',
      prefDstSub: '夏時間地域の自動切替',
      prefSound: '完了フィードバック',
      prefSoundSub: '時計への設定成功時に音・振動・光でお知らせ',
      prefRtc: '内部時刻 (RTC) 同期',
      prefRtcSub: 'UTC時刻をこの端末に合わせる',
      syncNow: '今すぐ同期',
      authTitle: '時計アカウント認証（端末内のみ保存）',
      saveUid: 'm1_user_id を保存',
      authHint: '※m1_user_id はこの端末内だけに保存されます。未紐付け・リセット直後の時計は「0（ゲスト）」で接続可能ですが、公式アプリとペアリング済みの時計は自分の m1_user_id が必要です。',
      moods: ['クイックブレイク', 'クッキング・準備', 'パワーナップ', '集中セッション', 'ディープワーク', 'ゆったりタイマー'],
      errPrefix: 'エラー',
      step1: '1/5: MOSER 時計を検索中...',
      step2: '2/5: GATT接続中...',
      step3: '3/5: Moserサービス取得中...',
      step4: '4/5: Characteristic取得中...',
      errHandshakeTimeout: 'ハンドシェイクがタイムアウトしました',
      msgConnecting: 'BLEで時計を検索・接続中...',
      msgDisconnected: '時計とのBLE接続を切断しました。',
      errNoWatchFound: '近くに MOSER 時計が見つかりません。公式アプリを終了し、時計を近づけて再試行してください。',
      msgCitiesBusy: 'GMT都市を時計へ書き込み中...',
      msgCitiesOk: 'GMT都市を時計へ保存しました！',
      errMaxCities: '都市は最大6つまで設定できます',
      msgPrefsBusy: '基本設定を時計へ書き込み中...',
      msgPrefsOk: '基本設定を更新しました！',
      msgRtcBusy: '内部時刻 (RTC) を同期中...',
      msgRtcOk: '時刻同期が完了しました！',
      pickWatchTitle: '接続する MOSER 時計を選択',
      cancel: 'キャンセル',
      editBtn: '編集',
      doneBtn: '完了',
      tapToEdit: 'タップで編集',
      prefLang: '言語 / Language',
      prefLangSub: '表示言語を切り替え',
      aiTitle: 'AI アシスタント設定（BYOK・端末内暗号化保存）',
      aiProviderLbl: 'AI プロバイダ',
      aiModelLbl: 'モデル名（自由入力可）',
      aiApiKeyLbl: 'API キー',
      aiBaseUrlLbl: 'Base URL (OpenAI 互換)',
      aiSaveBtn: 'AI 設定を保存',
      aiSavedMsg: 'AI 設定を端末へ安全に保存しました',
      aiHint: '※APIキーは iOS Keychain / Android Keystore に暗号化保存され、選択したAIプロバイダへ直接送信されます。オフライン時やエラー時は自動でローカル解析へ切り替わります。',
      aiLocalBadge: 'ローカル解析',
      errAiNoAction: '時計の操作として解釈できませんでした。',
      msgQuickAutoOff: '鳴動済みのクイック Alarm 2 を自動でOFFにしました',
      modeOnce: '1回だけ',
    ),
    'en': AppStrings(
      code: 'en',
      connect: 'Connect BLE',
      reload: 'Refresh',
      disconnect: 'Disconnect',
      disconnected: '● Disconnected',
      syncBtn: 'Sync Time',
      ready: 'Ready. Tap Connect BLE or use the slider below.',
      tabQuick: 'Quick',
      tabAlarms: 'Alarms',
      tabCities: 'GMT',
      tabSettings: 'Settings',
      quickTitle: 'Alarm 2 · Quick Timer Mode',
      fromNow: 'In',
      ringAt: 'Rings at',
      nowLabel: 'Now',
      minUnit: ' min',
      setA2: 'Set Alarm 2',
      nlTitle: 'Type to Set (Alarm · GMT)',
      nlHint: 'e.g. "8 min for pasta", "Alarm 1 6:30", "Tokyo as Home"',
      nlGuide: 'Just type naturally to set alarms, Home city, or preferences (uses your AI key online, local parser offline).',
      send: 'Send',
      alarmsTitle: 'Alarms 1 & 2 (Tap to edit)',
      alarm1Label: 'Alarm 1 (Fixed)',
      alarm2Label: 'Alarm 2 (Quick)',
      everyday: 'Every day',
      weekdays: 'Weekdays',
      weekends: 'Weekends',
      none: 'None',
      days: ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'],
      saveWatch: 'Save to Watch',
      gmtTitle: 'GMT / World Time (up to 6)',
      activeLbl: 'Active',
      useLocalHome: 'Set Local Timezone as Home',
      addCity: '+ Add City',
      gmtHint: 'Slot 1 (Home) is your reference timezone. GMT 1–5 can be cycled via the watch pusher.',
      dialThemeTitle: 'Dial Color (Fumé Theme)',
      prefsTitle: 'Watch Preferences',
      pref24h: '24-Hour Format',
      pref24hSub: 'OFF for 12-hour (AM/PM)',
      prefDst: 'Auto Daylight Saving (DST)',
      prefDstSub: 'Automatic summer time adjustment',
      prefSound: 'Confirmation Feedback',
      prefSoundSub: 'Sound, haptics & glow when watch confirms write',
      prefRtc: 'Sync Internal Clock (RTC)',
      prefRtcSub: 'Match watch UTC time to this device',
      syncNow: 'Sync Now',
      authTitle: 'Watch Account ID (Local Only)',
      saveUid: 'Save m1_user_id',
      authHint: 'Stored strictly on this device. Use 0 (Guest) for unbound/reset watches; watches paired with the official app require your m1_user_id.',
      moods: ['Quick Break', 'Cooking / Prep', 'Power Nap', 'Focus Session', 'Deep Work', 'Long Timer'],
      errPrefix: 'Error',
      step1: '1/5: Scanning for MOSER watch...',
      step2: '2/5: Connecting GATT...',
      step3: '3/5: Discovering Moser service...',
      step4: '4/5: Loading characteristics...',
      errHandshakeTimeout: 'Handshake timed out',
      msgConnecting: 'Searching and connecting via BLE...',
      msgDisconnected: 'Disconnected from watch.',
      errNoWatchFound: 'No MOSER watch found nearby. Close the official app and try again.',
      msgCitiesBusy: 'Writing GMT cities to watch...',
      msgCitiesOk: 'GMT cities saved to watch!',
      errMaxCities: 'You can set up to 6 cities',
      msgPrefsBusy: 'Writing preferences to watch...',
      msgPrefsOk: 'Watch preferences updated!',
      msgRtcBusy: 'Syncing internal clock (RTC)...',
      msgRtcOk: 'Clock synced successfully!',
      pickWatchTitle: 'Select MOSER Watch',
      cancel: 'Cancel',
      editBtn: 'Edit',
      doneBtn: 'Done',
      tapToEdit: 'Tap to edit',
      prefLang: 'Language',
      prefLangSub: 'Switch app display language',
      aiTitle: 'AI Assistant (BYOK · Encrypted Locally)',
      aiProviderLbl: 'AI Provider',
      aiModelLbl: 'Model Name (Editable)',
      aiApiKeyLbl: 'API Key',
      aiBaseUrlLbl: 'Base URL (OpenAI-Compatible)',
      aiSaveBtn: 'Save AI Settings',
      aiSavedMsg: 'AI settings saved securely on device',
      aiHint: 'Your API key is encrypted in iOS Keychain / Android Keystore and sent directly to your chosen provider. Automatically falls back to the offline local parser if unavailable.',
      aiLocalBadge: 'Local Parser',
      errAiNoAction: 'Could not interpret as a watch command.',
      msgQuickAutoOff: 'Auto-disabled expired quick Alarm 2',
      modeOnce: 'Once',
    ),
    'fr': AppStrings(
      code: 'fr',
      connect: 'Connexion BLE',
      reload: 'Lire',
      disconnect: 'Déconnecter',
      disconnected: '● Déconnecté',
      syncBtn: 'Synchroniser',
      ready: 'Prêt. Touchez Connexion BLE ou utilisez le curseur.',
      tabQuick: 'Rapide',
      tabAlarms: 'Alarmes',
      tabCities: 'GMT',
      tabSettings: 'Réglages',
      quickTitle: 'Alarme 2 · Mode Minuteur',
      fromNow: 'Dans',
      ringAt: 'Sonne à',
      nowLabel: 'Actuel',
      minUnit: ' min',
      setA2: 'Régler Alarme 2',
      nlTitle: 'Saisir un ordre (Alarme)',
      nlHint: 'ex : « 8 min pâtes », « Alarme 1 6:30 », « Alarme 2 off »',
      nlGuide: 'Écrivez simplement pour régler un minuteur ou une alarme hors-ligne.',
      send: 'Envoyer',
      alarmsTitle: 'Alarmes 1 & 2 (Toucher pour éditer)',
      alarm1Label: 'Alarme 1 (Fixe)',
      alarm2Label: 'Alarme 2 (Rapide)',
      everyday: 'Tous les jours',
      weekdays: 'Semaine',
      weekends: 'Week-end',
      none: 'Aucun',
      days: ['Dim', 'Lun', 'Mar', 'Mer', 'Jeu', 'Ven', 'Sam'],
      saveWatch: 'Enregistrer',
      gmtTitle: 'GMT / Villes (max 6)',
      activeLbl: 'Actif',
      useLocalHome: 'Fuseau local en Home',
      addCity: '+ Ajouter ville',
      gmtHint: 'Home est votre fuseau principal. GMT 1–5 sont accessibles via le poussoir de la montre.',
      dialThemeTitle: 'Couleur du Cadran (Fumé)',
      prefsTitle: 'Préférences de la Montre',
      pref24h: 'Format 24 heures',
      pref24hSub: 'OFF pour format 12h (AM/PM)',
      prefDst: 'Heure d\'été auto (DST)',
      prefDstSub: 'Ajustement automatique',
      prefSound: 'Confirmation',
      prefSoundSub: 'Son, vibration et halo lors de la validation',
      prefRtc: 'Synchroniser l\'heure (RTC)',
      prefRtcSub: 'Aligner l\'heure UTC sur cet appareil',
      syncNow: 'Synchroniser',
      authTitle: 'Identifiant Montre (Local)',
      saveUid: 'Enregistrer m1_user_id',
      authHint: 'Stocké uniquement sur cet appareil. Utilisez 0 (Invité) pour une montre non liée ; une montre liée à l\'app officielle nécessite votre m1_user_id.',
      moods: ['Pause café', 'Cuisine / Prépa', 'Micro-sieste', 'Concentration', 'Travail profond', 'Minuteur long'],
      errPrefix: 'Erreur',
      step1: '1/5 : Recherche de la montre MOSER...',
      step2: '2/5 : Connexion GATT...',
      step3: '3/5 : Recherche du service Moser...',
      step4: '4/5 : Chargement des caractéristiques...',
      errHandshakeTimeout: 'Délai d\'authentification dépassé',
      msgConnecting: 'Recherche et connexion BLE...',
      msgDisconnected: 'Déconnecté de la montre.',
      errNoWatchFound: 'Aucune montre MOSER détectée à proximité.',
      msgCitiesBusy: 'Envoi des villes GMT à la montre...',
      msgCitiesOk: 'Villes GMT enregistrées !',
      errMaxCities: 'Maximum 6 villes autorisées',
      msgPrefsBusy: 'Envoi des préférences...',
      msgPrefsOk: 'Préférences mises à jour !',
      msgRtcBusy: 'Synchronisation de l\'horloge (RTC)...',
      msgRtcOk: 'Heure synchronisée !',
      pickWatchTitle: 'Choisir une montre MOSER',
      cancel: 'Annuler',
      editBtn: 'Modifier',
      doneBtn: 'Terminé',
      tapToEdit: 'Toucher pour éditer',
      prefLang: 'Langue',
      prefLangSub: 'Changer la langue d\'affichage',
      aiTitle: 'Assistant IA (BYOK · Chiffré en local)',
      aiProviderLbl: 'Fournisseur IA',
      aiModelLbl: 'Nom du modèle',
      aiApiKeyLbl: 'Clé API',
      aiBaseUrlLbl: 'Base URL (Compatible OpenAI)',
      aiSaveBtn: 'Enregistrer IA',
      aiSavedMsg: 'Paramètres IA enregistrés en sécurité',
      aiHint: 'Votre clé API est chiffrée dans Keychain / Keystore et envoyée directement au fournisseur. Retour automatique en mode local hors-ligne.',
      aiLocalBadge: 'Local',
      errAiNoAction: 'Impossible d\'interpréter comme commande de montre.',
      msgQuickAutoOff: 'Alarme rapide 2 expirée désactivée automatiquement',
      modeOnce: '1 fois',
    ),
    'de': AppStrings(
      code: 'de',
      connect: 'BLE verbinden',
      reload: 'Laden',
      disconnect: 'Trennen',
      disconnected: '● Getrennt',
      syncBtn: 'Zeit sync',
      ready: 'Bereit. Tippe auf BLE verbinden oder nutze den Regler.',
      tabQuick: 'Schnell',
      tabAlarms: 'Wecker',
      tabCities: 'GMT',
      tabSettings: 'Setup',
      quickTitle: 'Alarm 2 · Timer-Modus',
      fromNow: 'In',
      ringAt: 'Klingelt um',
      nowLabel: 'Jetzt',
      minUnit: ' Min',
      setA2: 'Alarm 2 setzen',
      nlTitle: 'Per Text stellen (Alarm)',
      nlHint: 'z.B. „8 Min Pasta“, „Alarm 1 6:30“, „Alarm 2 aus“',
      nlGuide: 'Einfach natürlich eintippen, um Timer oder Weckzeiten offline zu stellen.',
      send: 'Senden',
      alarmsTitle: 'Alarm 1 & 2 (Tippen zum Bearbeiten)',
      alarm1Label: 'Alarm 1 (Fest)',
      alarm2Label: 'Alarm 2 (Schnell)',
      everyday: 'Täglich',
      weekdays: 'Werktags',
      weekends: 'Wochenende',
      none: 'Keine',
      days: ['So', 'Mo', 'Di', 'Mi', 'Do', 'Fr', 'Sa'],
      saveWatch: 'Auf Uhr speichern',
      gmtTitle: 'GMT / Weltzeit (max. 6)',
      activeLbl: 'Aktiv',
      useLocalHome: 'Lokale Zeitzone als Home',
      addCity: '+ Stadt hinzufügen',
      gmtHint: 'Home ist die Basis-Zeitzone. GMT 1–5 lassen sich über den Drücker der Uhr wechseln.',
      dialThemeTitle: 'Zifferblatt-Farbe (Fumé)',
      prefsTitle: 'Uhr-Einstellungen',
      pref24h: '24-Stunden-Format',
      pref24hSub: 'AUS für 12-Stunden (AM/PM)',
      prefDst: 'Sommerzeit auto (DST)',
      prefDstSub: 'Automatische Umstellung',
      prefSound: 'Bestätigung',
      prefSoundSub: 'Ton, Haptik & Leuchten bei Erfolg',
      prefRtc: 'Uhrzeit synchronisieren (RTC)',
      prefRtcSub: 'UTC-Zeit mit diesem Gerät abgleichen',
      syncNow: 'Jetzt sync',
      authTitle: 'Uhr-Konto-ID (Nur lokal)',
      saveUid: 'm1_user_id speichern',
      authHint: 'Wird nur lokal gespeichert. Nutze 0 (Gast) für ungebundene Uhren; gekoppelte Uhren erfordern deine m1_user_id.',
      moods: ['Kurze Pause', 'Kochen / Prep', 'Power-Nap', 'Fokuszeit', 'Deep Work', 'Langer Timer'],
      errPrefix: 'Fehler',
      step1: '1/5: Suche MOSER-Uhr...',
      step2: '2/5: GATT-Verbindung...',
      step3: '3/5: Moser-Dienst suchen...',
      step4: '4/5: Charakteristiken laden...',
      errHandshakeTimeout: 'Handshake-Zeitüberschreitung',
      msgConnecting: 'Suche und verbinde via BLE...',
      msgDisconnected: 'BLE-Verbindung getrennt.',
      errNoWatchFound: 'Keine MOSER-Uhr in der Nähe gefunden.',
      msgCitiesBusy: 'Speichere GMT-Städte auf der Uhr...',
      msgCitiesOk: 'GMT-Städte gespeichert!',
      errMaxCities: 'Maximal 6 Städte möglich',
      msgPrefsBusy: 'Schreibe Einstellungen auf die Uhr...',
      msgPrefsOk: 'Einstellungen aktualisiert!',
      msgRtcBusy: 'Synchronisiere interne Uhr (RTC)...',
      msgRtcOk: 'Uhrzeit synchronisiert!',
      pickWatchTitle: 'MOSER-Uhr auswählen',
      cancel: 'Abbrechen',
      editBtn: 'Bearbeiten',
      doneBtn: 'Fertig',
      tapToEdit: 'Tippen zum Bearbeiten',
      prefLang: 'Sprache',
      prefLangSub: 'Anzeigesprache wechseln',
      aiTitle: 'KI-Assistent (BYOK · Lokal verschlüsselt)',
      aiProviderLbl: 'KI-Anbieter',
      aiModelLbl: 'Modellname',
      aiApiKeyLbl: 'API-Schlüssel',
      aiBaseUrlLbl: 'Base URL (OpenAI-kompatibel)',
      aiSaveBtn: 'KI-Setup speichern',
      aiSavedMsg: 'KI-Einstellungen sicher gespeichert',
      aiHint: 'Dein API-Key wird in Keychain / Keystore verschlüsselt und direkt an den Anbieter gesendet. Offline wird automatisch lokal geparst.',
      aiLocalBadge: 'Lokal',
      errAiNoAction: 'Konnte nicht als Uhr-Befehl gedeutet werden.',
      msgQuickAutoOff: 'Abgelaufener Schnell-Alarm 2 automatisch ausgeschaltet',
      modeOnce: 'Einmal',
    ),
    'it': AppStrings(
      code: 'it',
      connect: 'Connetti BLE',
      reload: 'Leggi',
      disconnect: 'Disconnetti',
      disconnected: '● Disconnesso',
      syncBtn: 'Sincronizza',
      ready: 'Pronto. Tocca Connetti BLE o usa lo slider.',
      tabQuick: 'Rapido',
      tabAlarms: 'Sveglie',
      tabCities: 'GMT',
      tabSettings: 'Impost.',
      quickTitle: 'Sveglia 2 · Modalità Timer',
      fromNow: 'Tra',
      ringAt: 'Suona alle',
      nowLabel: 'Ora',
      minUnit: ' min',
      setA2: 'Imposta Sveglia 2',
      nlTitle: 'Scrivi per impostare (Sveglia)',
      nlHint: 'es: "8 min pasta", "Sveglia 1 6:30", "Sveglia 2 off"',
      nlGuide: 'Scrivi liberamente per impostare timer o sveglie anche offline.',
      send: 'Invia',
      alarmsTitle: 'Sveglie 1 & 2 (Tocca per modificare)',
      alarm1Label: 'Sveglia 1 (Fissa)',
      alarm2Label: 'Sveglia 2 (Rapida)',
      everyday: 'Ogni giorno',
      weekdays: 'Feriali',
      weekends: 'Weekend',
      none: 'Nessuno',
      days: ['Dom', 'Lun', 'Mar', 'Mer', 'Gio', 'Ven', 'Sab'],
      saveWatch: 'Salva su Orologio',
      gmtTitle: 'GMT / Fusi Orari (max 6)',
      activeLbl: 'Attiva',
      useLocalHome: 'Fuso locale come Home',
      addCity: '+ Aggiungi città',
      gmtHint: 'Home è il fuso principale. GMT 1–5 si selezionano dal pulsante dell\'orologio.',
      dialThemeTitle: 'Colore Quadrante (Fumé)',
      prefsTitle: 'Preferenze Orologio',
      pref24h: 'Formato 24 ore',
      pref24hSub: 'OFF per 12 ore (AM/PM)',
      prefDst: 'Ora legale auto (DST)',
      prefDstSub: 'Regolazione automatica',
      prefSound: 'Conferma',
      prefSoundSub: 'Suono, vibrazione e luce alla conferma',
      prefRtc: 'Sincronizza ora (RTC)',
      prefRtcSub: 'Allinea l\'ora UTC a questo dispositivo',
      syncNow: 'Sincronizza',
      authTitle: 'ID Account Orologio (Locale)',
      saveUid: 'Salva m1_user_id',
      authHint: 'Salvato solo su questo dispositivo. Usa 0 (Ospite) per orologi non associati; gli orologi abbinati all\'app ufficiale richiedono il tuo m1_user_id.',
      moods: ['Pausa caffè', 'Cucina / Pasta', 'Power Nap', 'Sessione Focus', 'Deep Work', 'Timer lungo'],
      errPrefix: 'Errore',
      step1: '1/5: Ricerca orologio MOSER...',
      step2: '2/5: Connessione GATT...',
      step3: '3/5: Ricerca servizio Moser...',
      step4: '4/5: Caricamento caratteristiche...',
      errHandshakeTimeout: 'Timeout autenticazione',
      msgConnecting: 'Ricerca e connessione BLE...',
      msgDisconnected: 'Disconnesso dall\'orologio.',
      errNoWatchFound: 'Nessun orologio MOSER trovato nelle vicinanze.',
      msgCitiesBusy: 'Invio città GMT all\'orologio...',
      msgCitiesOk: 'Città GMT salvate!',
      errMaxCities: 'Puoi impostare fino a 6 città',
      msgPrefsBusy: 'Invio preferenze all\'orologio...',
      msgPrefsOk: 'Preferenze aggiornate!',
      msgRtcBusy: 'Sincronizzazione orologio (RTC)...',
      msgRtcOk: 'Ora sincronizzata!',
      pickWatchTitle: 'Seleziona orologio MOSER',
      cancel: 'Annulla',
      editBtn: 'Modifica',
      doneBtn: 'Fine',
      tapToEdit: 'Tocca per modificare',
      prefLang: 'Lingua',
      prefLangSub: 'Cambia lingua dell\'app',
      aiTitle: 'Assistente IA (BYOK · Crittografato)',
      aiProviderLbl: 'Provider IA',
      aiModelLbl: 'Nome modello',
      aiApiKeyLbl: 'Chiave API',
      aiBaseUrlLbl: 'Base URL (Compatibile OpenAI)',
      aiSaveBtn: 'Salva impostazioni IA',
      aiSavedMsg: 'Impostazioni IA salvate in sicurezza',
      aiHint: 'La chiave API è crittografata in Keychain / Keystore e inviata direttamente al provider. Fallback automatico locale offline.',
      aiLocalBadge: 'Locale',
      errAiNoAction: 'Impossibile interpretare come comando dell\'orologio.',
      msgQuickAutoOff: 'Sveglia rapida 2 scaduta spenta automaticamente',
      modeOnce: '1 volta',
    ),
    'es': AppStrings(
      code: 'es',
      connect: 'Conectar BLE',
      reload: 'Leer',
      disconnect: 'Desconectar',
      disconnected: '● Desconectado',
      syncBtn: 'Sincronizar',
      ready: 'Listo. Pulsa Conectar BLE o usa el deslizador.',
      tabQuick: 'Rápido',
      tabAlarms: 'Alarmas',
      tabCities: 'GMT',
      tabSettings: 'Ajustes',
      quickTitle: 'Alarma 2 · Modo Temporizador',
      fromNow: 'En',
      ringAt: 'Suena a las',
      nowLabel: 'Ahora',
      minUnit: ' min',
      setA2: 'Fijar Alarma 2',
      nlTitle: 'Escribe para ajustar (Alarma)',
      nlHint: 'ej: "8 min pasta", "Alarma 1 6:30", "Alarma 2 off"',
      nlGuide: 'Escribe con normalidad para ajustar temporizadores o alarmas sin conexión.',
      send: 'Enviar',
      alarmsTitle: 'Alarmas 1 y 2 (Toca para editar)',
      alarm1Label: 'Alarma 1 (Fija)',
      alarm2Label: 'Alarma 2 (Rápida)',
      everyday: 'Todos los días',
      weekdays: 'Laborables',
      weekends: 'Fin de semana',
      none: 'Ninguno',
      days: ['Dom', 'Lun', 'Mar', 'Mié', 'Jue', 'Vie', 'Sáb'],
      saveWatch: 'Guardar en Reloj',
      gmtTitle: 'GMT / Hora Mundial (máx. 6)',
      activeLbl: 'Activa',
      useLocalHome: 'Zona local como Home',
      addCity: '+ Añadir ciudad',
      gmtHint: 'Home es tu zona horaria base. GMT 1–5 se alternan desde el pulsador del reloj.',
      dialThemeTitle: 'Color de Esfera (Fumé)',
      prefsTitle: 'Preferencias del Reloj',
      pref24h: 'Formato 24 horas',
      pref24hSub: 'OFF para 12 horas (AM/PM)',
      prefDst: 'Horario de verano (DST)',
      prefDstSub: 'Ajuste automático',
      prefSound: 'Confirmación',
      prefSoundSub: 'Sonido, vibración y destello al guardar',
      prefRtc: 'Sincronizar reloj (RTC)',
      prefRtcSub: 'Igualar hora UTC con este dispositivo',
      syncNow: 'Sincronizar',
      authTitle: 'ID de Cuenta (Solo local)',
      saveUid: 'Guardar m1_user_id',
      authHint: 'Guardado solo en este dispositivo. Usa 0 (Invitado) en relojes sin vincular; los relojes vinculados a la app oficial requieren tu m1_user_id.',
      moods: ['Pausa café', 'Cocina / Prep', 'Siesta rápida', 'Sesión enfoque', 'Trabajo profundo', 'Temporizador largo'],
      errPrefix: 'Error',
      step1: '1/5: Buscando reloj MOSER...',
      step2: '2/5: Conectando GATT...',
      step3: '3/5: Buscando servicio Moser...',
      step4: '4/5: Cargando características...',
      errHandshakeTimeout: 'Tiempo de autenticación agotado',
      msgConnecting: 'Buscando y conectando por BLE...',
      msgDisconnected: 'Desconectado del reloj.',
      errNoWatchFound: 'No se encontró ningún reloj MOSER cerca.',
      msgCitiesBusy: 'Guardando ciudades GMT en el reloj...',
      msgCitiesOk: '¡Ciudades GMT guardadas!',
      errMaxCities: 'Máximo 6 ciudades permitidas',
      msgPrefsBusy: 'Guardando preferencias en el reloj...',
      msgPrefsOk: '¡Preferencias actualizadas!',
      msgRtcBusy: 'Sincronizando reloj interno (RTC)...',
      msgRtcOk: '¡Hora sincronizada!',
      pickWatchTitle: 'Seleccionar reloj MOSER',
      cancel: 'Cancelar',
      editBtn: 'Editar',
      doneBtn: 'Listo',
      tapToEdit: 'Toca para editar',
      prefLang: 'Idioma',
      prefLangSub: 'Cambiar idioma de la app',
      aiTitle: 'Asistente IA (BYOK · Cifrado local)',
      aiProviderLbl: 'Proveedor IA',
      aiModelLbl: 'Nombre del modelo',
      aiApiKeyLbl: 'Clave API',
      aiBaseUrlLbl: 'Base URL (Compatible OpenAI)',
      aiSaveBtn: 'Guardar ajustes IA',
      aiSavedMsg: 'Ajustes de IA guardados con seguridad',
      aiHint: 'Tu clave API se cifra en Keychain / Keystore y se envía directo al proveedor. Respaldo automático al modo local sin conexión.',
      aiLocalBadge: 'Local',
      errAiNoAction: 'No se pudo interpretar como comando del reloj.',
      msgQuickAutoOff: 'Alarma rápida 2 expirada apagada automáticamente',
      modeOnce: '1 vez',
    ),
  };
}
