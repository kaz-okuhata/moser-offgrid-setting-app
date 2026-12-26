import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';

import '../../../../data/services/ai_watch_parser_service.dart';
import '../../../../data/services/local_prefs_service.dart';
import '../../../../data/services/moser_ble_service.dart';
import '../../../../data/services/voice_input_service.dart';
import '../../../../data/services/widget_bridge_service.dart';
import '../../../../domain/models/astronomy.dart';
import '../../../../domain/models/moser_protocol.dart';
import '../../../../domain/models/watch_models.dart';
import '../../../core/chime_player.dart';
import '../../../core/i18n.dart';

typedef WatchPicker = Future<DiscoveredWatch?> Function(List<DiscoveredWatch>);

enum StatusKind { idle, busy, ok, error }

enum QuickRepeatMode { once, everyday, weekdays }

class AiLogEntry {
  const AiLogEntry({required this.query, required this.result, this.isError = false});

  final String query;
  final String result;
  final bool isError;

  Map<String, dynamic> toJson() => {'q': query, 'r': result, 'err': isError};
  static AiLogEntry fromJson(Map<String, dynamic> j) => AiLogEntry(
        query: (j['q'] ?? '').toString(),
        result: (j['r'] ?? '').toString(),
        isError: j['err'] == true,
      );
}

class WatchViewModel extends ChangeNotifier {
  WatchViewModel({
    required MoserBleService bleService,
    required LocalPrefsService prefsService,
    AiWatchParserService? aiService,
    VoiceInputService? voiceService,
    WidgetBridgeService? widgetBridge,
  })  : _ble = bleService,
        _prefs = prefsService,
        _ai = aiService ?? AiWatchParserService(),
        _voice = voiceService ?? VoiceInputService(),
        _widgetBridge = widgetBridge ?? WidgetBridgeService() {
    _ble.onDisconnected = () {
      if (_isConnected) {
        _isConnected = false;
        _battery = null;
        _deviceInfo = null;
        _syncWidgetSnapshot();
        _setStatus(strings.msgDisconnected, StatusKind.idle);
      }
    };
  }

  final MoserBleService _ble;
  final LocalPrefsService _prefs;
  final AiWatchParserService _ai;
  final VoiceInputService _voice;
  final WidgetBridgeService _widgetBridge;

  static const List<int> sliderSteps = [
    1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15,
    20, 25, 30, 35, 40, 45, 50, 55, 60, 65, 70, 75, 80, 85, 90, 95, 100, 105, 110, 115, 120,
  ];

  Timer? _clockTimer;
  Timer? _countdownTimer;
  Timer? _toastTimer;
  DateTime _now = DateTime.now();

  MoserFumeTheme _theme = MoserFumeTheme.blue;
  String _langCode = 'ja';
  String? _voiceLangOverride;
  int _userId = 0;
  bool _soundEnabled = true;
  bool _phoneAlarmNotify = false;
  bool _autoRtcSync = false;
  bool _autoConnect = true;
  bool _travelNotify = false;
  bool _autoConnecting = false;
  DateTime? _lastAutoConnectAttemptAt;
  int? _dismissedTravelOffsetMin;
  AiConfig _aiConfig = const AiConfig();

  bool _isConnected = false;
  bool _demoMode = false;
  int? _battery;
  WatchDeviceInfo? _deviceInfo;
  WatchStatus? _watchStatus;
  List<int> _cityIndices = [31]; // Default TOKYO
  List<AlarmItem> _alarms = const [
    AlarmItem(slot: 1, indexByte: 0, hour: 6, minute: 0, repeatMask: 0x3E, enabled: true),
    AlarmItem(slot: 2, indexByte: 1, hour: 7, minute: 30, repeatMask: 0x7F, enabled: false),
  ];

  int _sliderStepIndex = 15; // 20 min
  QuickRepeatMode _quickRepeatMode = QuickRepeatMode.once;
  int _selectedAlarmSlot = 1;
  int _editHour = 6;
  int _editMinute = 0;
  int _editMask = 0x3E;
  bool _editEnabled = true;

  bool _is24h = true;
  bool _isDst = false;

  String _statusMessage = '';
  StatusKind _statusKind = StatusKind.idle;
  int _celebrationNonce = 0;
  List<AiLogEntry> _aiHistory = const [];
  List<WatchTelemetrySample> _telemetry = const [];
  List<TravelJournalEntry> _travelJournal = const [];
  bool _useMiles = false;
  bool _isListening = false;
  String _liveTranscript = '';
  double _voiceLevel = 0.0;
  String? _lastWatchId;
  bool _onboardingDone = true;
  String? _troubleshootKind; // 'not_found' | 'auth_e1'
  int _troubleshootNonce = 0;
  int? _quickOnceStartedEpochSec;
  int? _quickOnceTargetEpochSec;
  int? _quickOnceMinutesSet;
  String? _quickOnceLabel;
  String? _quickOnceTimeText;
  WidgetDeepLinkAction? _pendingWidgetAction;
  int _widgetActionNonce = 0;

  bool get isAutoConnecting => _autoConnecting;
  WidgetDeepLinkAction? get pendingWidgetAction => _pendingWidgetAction;
  int get widgetActionNonce => _widgetActionNonce;

  void clearPendingWidgetAction() {
    _pendingWidgetAction = null;
  }

  void _syncWidgetSnapshot({bool forceReload = false}) {
    _widgetBridge.syncSnapshot(
      theme: _theme,
      activeCity: activeCity,
      alarms: _alarms,
      isConnected: _isConnected,
      isDemoMode: _demoMode,
      aiConfigured: _aiConfig.isConfigured,
      isDst: _isDst,
      batteryPercent: _battery,
      quickOnceTargetEpochSec: _quickOnceTargetEpochSec,
      quickOnceLabel: _quickOnceLabel,
      forceReload: forceReload,
    );
  }

  DateTime? get activeQuickCountdownTarget {
    final targetSec = _quickOnceTargetEpochSec;
    if (targetSec == null) return null;
    final target = DateTime.fromMillisecondsSinceEpoch(targetSec * 1000);
    if (!target.isAfter(_now)) return null;
    return target;
  }

  Duration? get activeQuickCountdownRemaining {
    final target = activeQuickCountdownTarget;
    if (target == null) return null;
    final diff = target.difference(_now);
    return diff.isNegative ? Duration.zero : diff;
  }

  double get activeQuickCountdownProgress {
    final targetSec = _quickOnceTargetEpochSec;
    final startSec = _quickOnceStartedEpochSec;
    if (targetSec == null || startSec == null) return 0.0;
    final totalMs = (targetSec - startSec) * 1000;
    if (totalMs <= 0) return 0.0;
    final remMs = targetSec * 1000 - _now.millisecondsSinceEpoch;
    return (remMs / totalMs).clamp(0.0, 1.0);
  }

  String? get activeQuickCountdownLabel => _quickOnceLabel;
  int? get activeQuickCountdownMinutesSet => _quickOnceMinutesSet;
  String get activeQuickCountdownTimeText =>
      _quickOnceTimeText ?? _alarms[1].formatTime(is24h: _is24h);

  String formatTime(int hour, int minute) => formatClockTime(hour, minute, is24h: _is24h);

  void _syncCountdownTicker() {
    final active = _quickOnceTargetEpochSec != null;
    if (active && _countdownTimer == null) {
      _countdownTimer = Timer.periodic(const Duration(milliseconds: 500), (_) {
        _now = DateTime.now();
        if (_quickOnceTargetEpochSec != null &&
            _now.millisecondsSinceEpoch >= _quickOnceTargetEpochSec! * 1000 + 2000) {
          _clearQuickOnceState();
          _widgetBridge.endLiveActivity();
          _syncWidgetSnapshot();
        }
        notifyListeners();
      });
    } else if (!active && _countdownTimer != null) {
      _countdownTimer?.cancel();
      _countdownTimer = null;
    }
  }

  void _clearQuickOnceState() {
    _quickOnceStartedEpochSec = null;
    _quickOnceTargetEpochSec = null;
    _quickOnceMinutesSet = null;
    _quickOnceLabel = null;
    _quickOnceTimeText = null;
    _countdownTimer?.cancel();
    _countdownTimer = null;
  }

  Future<void> cancelQuickOnceAlarm({WatchPicker? picker}) async {
    if (_alarms[1].enabled) {
      await quickToggleAlarm(2, picker: picker);
    } else {
      _clearQuickOnceState();
      await _prefs.setQuickOneShotMeta(null);
      await _widgetBridge.endLiveActivity();
      await _widgetBridge.cancelQuickAlarmNotification();
      _syncWidgetSnapshot();
      notifyListeners();
    }
  }

  // Getters
  MoserFumeTheme get theme => _theme;
  String get langCode => _langCode;
  String get effectiveVoiceLang => _voiceLangOverride ?? _langCode;
  bool get isCustomVoiceLang => _voiceLangOverride != null && _voiceLangOverride != _langCode;
  AppStrings get strings => AppStrings.of(_langCode);
  int get userId => _userId;
  bool get soundEnabled => _soundEnabled;
  bool get phoneAlarmNotify => _phoneAlarmNotify;
  bool get autoRtcSync => _autoRtcSync;
  bool get autoConnect => _autoConnect;
  bool get travelNotify => _travelNotify;

  static const int autoRtcSyncThresholdSec = 2;

  static bool shouldAutoConnect({
    required bool enabled,
    required bool isConnected,
    required bool demoMode,
    required String? lastWatchId,
  }) {
    return enabled && !isConnected && !demoMode && lastWatchId != null && lastWatchId.isNotEmpty;
  }

  /// Suggests a new Home City when the device's OS timezone UTC offset differs from the
  /// watch's current active city (zero GPS/location permissions). Comparing UTC offset
  /// avoids false positives between same-offset cities (e.g. Singapore vs Hong Kong).
  static GmtCity? computeTravelSuggestion({
    required bool isConnectedOrDemo,
    required GmtCity activeCity,
    required bool isDst,
    Duration? deviceOffset,
    String? deviceTzName,
    DateTime? referenceUtc,
    int? dismissedOffsetMin,
  }) {
    if (!isConnectedOrDemo) return null;
    final nowLocal = DateTime.now();
    final targetOffset = deviceOffset ?? nowLocal.timeZoneOffset;
    if (dismissedOffsetMin != null && dismissedOffsetMin == targetOffset.inMinutes) {
      return null;
    }
    final utc = referenceUtc ?? nowLocal.toUtc();
    final watchOffsetMin = activeCity.nowInCity(baseUtc: utc, dstEnabled: isDst).timeZoneOffset.inMinutes;
    if (watchOffsetMin == targetOffset.inMinutes) return null;
    final suggested = findClosestCityToDevice(
      offset: targetOffset,
      timeZoneName: deviceTzName ?? nowLocal.timeZoneName,
      referenceUtc: utc,
    );
    if (suggested.index == activeCity.index) return null;
    return suggested;
  }

  GmtCity? get suggestedTravelCity => computeTravelSuggestion(
        isConnectedOrDemo: _isConnected || _demoMode,
        activeCity: activeCity,
        isDst: _isDst,
        referenceUtc: _now.toUtc(),
        dismissedOffsetMin: _dismissedTravelOffsetMin,
      );

  void dismissTravelSuggestion() {
    _dismissedTravelOffsetMin = DateTime.now().timeZoneOffset.inMinutes;
    notifyListeners();
  }

  void refreshDeviceTimezone() {
    _now = DateTime.now();
    notifyListeners();
  }

  Future<void> applyTravelSuggestion({WatchPicker? picker}) async {
    final target = suggestedTravelCity;
    if (target == null) return;
    final rest = _cityIndices.where((i) => i != target.index).toList();
    _cityIndices = [target.index, ...rest].take(6).toList();
    _dismissedTravelOffsetMin = null;
    notifyListeners();
    await saveCities(picker: picker);
  }

  static bool shouldAutoSyncRtc({
    required bool enabled,
    required int? driftSec,
    int thresholdSec = autoRtcSyncThresholdSec,
  }) =>
      enabled && driftSec != null && driftSec.abs() >= thresholdSec;
  AiConfig get aiConfig => _aiConfig;
  bool get isConnected => _isConnected;
  bool get isDemoMode => _demoMode;
  int? get battery => _battery;
  WatchDeviceInfo? get deviceInfo => _deviceInfo;
  WatchStatus? get watchStatus => _watchStatus;
  List<int> get cityIndices => List.unmodifiable(_cityIndices);
  List<AlarmItem> get alarms => List.unmodifiable(_alarms);
  int get sliderStepIndex => _sliderStepIndex;
  int get sliderMinutes => sliderSteps[_sliderStepIndex];
  QuickRepeatMode get quickRepeatMode => _quickRepeatMode;
  bool get showToast => _statusKind != StatusKind.idle && _statusMessage.isNotEmpty;
  int get selectedAlarmSlot => _selectedAlarmSlot;
  int get editHour => _editHour;
  int get editMinute => _editMinute;
  int get editMask => _editMask;
  bool get editEnabled => _editEnabled;
  bool get is24h => _is24h;
  bool get isDst => _isDst;
  String get statusMessage => _statusMessage.isEmpty ? strings.ready : _statusMessage;
  StatusKind get statusKind => _statusKind;
  int get celebrationNonce => _celebrationNonce;
  List<AiLogEntry> get aiHistory => List.unmodifiable(_aiHistory);
  List<WatchTelemetrySample> get telemetrySamples => List.unmodifiable(_telemetry);
  WatchTelemetrySummary get telemetrySummary => WatchTelemetrySummary.compute(_telemetry);
  List<TravelJournalEntry> get travelJournal => List.unmodifiable(_travelJournal);
  bool get useMiles => _useMiles;

  List<int> get travelJournalYears {
    final years = _travelJournal.map((e) => e.year).toSet().toList()..sort((a, b) => b.compareTo(a));
    final currentYear = _now.year;
    if (!years.contains(currentYear)) years.insert(0, currentYear);
    return years;
  }

  TravelJournalSummary travelJournalSummary({int? year}) =>
      TravelJournalSummary.compute(_travelJournal, year: year);

  Future<void> setUseMiles(bool value) async {
    _useMiles = value;
    await _prefs.setUseMiles(value);
    notifyListeners();
  }

  static List<TravelJournalEntry> applyTravelTransition({
    required List<TravelJournalEntry> existing,
    required int fromCityIndex,
    required int toCityIndex,
    required int nowEpochSec,
    String note = '',
  }) {
    if (fromCityIndex == toCityIndex) return existing;
    final fromCity = kCityByIndex[fromCityIndex];
    final toCity = kCityByIndex[toCityIndex];
    if (fromCity == null || toCity == null) return existing;

    final next = List<TravelJournalEntry>.from(existing);
    if (next.isNotEmpty) {
      final last = next.last;
      // Undo accidental switch back within 10 minutes instead of adding noise.
      if ((nowEpochSec - last.epochSec).abs() <= 600 &&
          last.fromCityIndex == toCityIndex &&
          last.toCityIndex == fromCityIndex) {
        next.removeLast();
        return next;
      }
      // Deduplicate identical consecutive switch within 10 minutes.
      if ((nowEpochSec - last.epochSec).abs() <= 600 &&
          last.fromCityIndex == fromCityIndex &&
          last.toCityIndex == toCityIndex) {
        return existing;
      }
    }

    final km = AstronomyInfo.distanceKmBetweenCities(fromCity.name, toCity.name);
    next.add(
      TravelJournalEntry(
        id: '${nowEpochSec}_${fromCityIndex}_$toCityIndex',
        epochSec: nowEpochSec,
        fromCityIndex: fromCityIndex,
        toCityIndex: toCityIndex,
        distanceKm: km,
        note: note.trim(),
      ),
    );
    if (next.length > 2000) {
      return next.sublist(next.length - 2000);
    }
    return next;
  }

  Future<void> _recordTravelTransition(int fromCityIndex, int toCityIndex) async {
    if (_demoMode || fromCityIndex == toCityIndex) return;
    final updated = applyTravelTransition(
      existing: _travelJournal,
      fromCityIndex: fromCityIndex,
      toCityIndex: toCityIndex,
      nowEpochSec: DateTime.now().millisecondsSinceEpoch ~/ 1000,
    );
    _travelJournal = updated;
    await _prefs.setTravelJournal(_travelJournal.map((e) => e.toJson()).toList());
    notifyListeners();
  }

  Future<void> addManualTravelEntry({
    required int fromCityIndex,
    required int toCityIndex,
    required DateTime date,
    String note = '',
  }) async {
    if (fromCityIndex == toCityIndex) return;
    final fromCity = kCityByIndex[fromCityIndex];
    final toCity = kCityByIndex[toCityIndex];
    if (fromCity == null || toCity == null) return;
    final epochSec = date.millisecondsSinceEpoch ~/ 1000;
    final km = AstronomyInfo.distanceKmBetweenCities(fromCity.name, toCity.name);
    final next = List<TravelJournalEntry>.from(_travelJournal)
      ..add(
        TravelJournalEntry(
          id: '${epochSec}_${fromCityIndex}_${toCityIndex}_${_travelJournal.length}',
          epochSec: epochSec,
          fromCityIndex: fromCityIndex,
          toCityIndex: toCityIndex,
          distanceKm: km,
          note: note.trim(),
        ),
      )
      ..sort((a, b) => a.epochSec.compareTo(b.epochSec));
    _travelJournal = next.length > 2000 ? next.sublist(next.length - 2000) : next;
    await _prefs.setTravelJournal(_travelJournal.map((e) => e.toJson()).toList());
    notifyListeners();
  }

  Future<void> updateTravelEntryNote(String id, String note) async {
    _travelJournal = _travelJournal
        .map((e) => e.id == id ? e.copyWith(note: note.trim()) : e)
        .toList();
    await _prefs.setTravelJournal(_travelJournal.map((e) => e.toJson()).toList());
    notifyListeners();
  }

  Future<void> deleteTravelEntry(String id) async {
    _travelJournal = _travelJournal.where((e) => e.id != id).toList();
    await _prefs.setTravelJournal(_travelJournal.map((e) => e.toJson()).toList());
    notifyListeners();
  }

  Future<void> clearTravelJournal() async {
    _travelJournal = const [];
    await _prefs.setTravelJournal(const []);
    notifyListeners();
  }

  Future<bool> shareJourneyCardImage(Uint8List bytes, String filename) =>
      _widgetBridge.shareImageBytes(bytes: bytes, filename: filename);
  bool get isListening => _isListening;
  String get liveTranscript => _liveTranscript;
  double get voiceLevel => _voiceLevel;
  String? get lastWatchId => _lastWatchId;
  bool get needsOnboarding => !_onboardingDone;
  String? get troubleshootKind => _troubleshootKind;
  int get troubleshootNonce => _troubleshootNonce;

  GmtCity get activeCity {
    if (_isConnected || _demoMode) {
      return _watchStatus?.effectiveCity ?? kCityByIndex[_cityIndices.first] ?? kGmtCities[31];
    }
    return kCityByIndex[_cityIndices.first] ?? _watchStatus?.effectiveCity ?? kGmtCities[31];
  }

  DateTime get _liveWatchUtc =>
      DateTime.now().toUtc().add(Duration(seconds: _watchStatus?.rtcDriftSec ?? 0));

  DateTime get currentWatchTime => activeCity.nowInCity(baseUtc: _now.toUtc(), dstEnabled: _isDst);

  DateTime get sliderTargetTime => activeCity.quickTargetInCity(
        baseUtc: _liveWatchUtc,
        addMinutes: sliderMinutes,
        dstEnabled: _isDst,
      );

  int get moodIndex {
    final m = sliderMinutes;
    if (m <= 5) return 0;
    if (m <= 12) return 1;
    if (m <= 25) return 2;
    if (m <= 45) return 3;
    if (m <= 75) return 4;
    return 5;
  }

  Future<void> init() async {
    _userId = await _prefs.getUserId();
    _theme = MoserFumeTheme.fromId(await _prefs.getThemeId());
    _soundEnabled = await _prefs.getSoundEnabled();
    _phoneAlarmNotify = await _prefs.getPhoneAlarmNotify();
    _autoRtcSync = await _prefs.getAutoRtcSync();
    _autoConnect = await _prefs.getAutoConnect();
    _travelNotify = await _prefs.getTravelNotify();
    _is24h = await _prefs.getIs24h();
    _isDst = await _prefs.getIsDst();
    _aiConfig = await _prefs.getAiConfig();
    _lastWatchId = await _prefs.getLastWatchId();
    _onboardingDone = await _prefs.getOnboardingDone();
    final savedCityIdx = await _prefs.getLastActiveCityIndex();
    if (savedCityIdx != null && kCityByIndex.containsKey(savedCityIdx)) {
      _cityIndices = [savedCityIdx];
    } else {
      _cityIndices = [findClosestCityToDevice().index];
    }
    final savedHist = await _prefs.getAiHistory();
    _aiHistory = savedHist.map(AiLogEntry.fromJson).where((e) => e.query.isNotEmpty).toList();
    final savedTelemetry = await _prefs.getWatchTelemetry();
    _telemetry = savedTelemetry
        .map(WatchTelemetrySample.fromJson)
        .whereType<WatchTelemetrySample>()
        .toList();
    final savedJournal = await _prefs.getTravelJournal();
    _travelJournal = savedJournal
        .map(TravelJournalEntry.fromJson)
        .whereType<TravelJournalEntry>()
        .toList();
    _useMiles = await _prefs.getUseMiles();
    final savedLang = await _prefs.getLang();
    if (savedLang != null && AppStrings.supportedCodes.contains(savedLang)) {
      _langCode = savedLang;
    } else {
      final sys = PlatformDispatcher.instance.locale.languageCode.toLowerCase();
      _langCode = AppStrings.supportedCodes.contains(sys) ? sys : 'en';
    }
    final savedVoiceLang = await _prefs.getVoiceLang();
    if (savedVoiceLang != null && AppStrings.supportedCodes.contains(savedVoiceLang)) {
      _voiceLangOverride = savedVoiceLang;
    }
    _statusMessage = strings.ready;
    _clockTimer = Timer.periodic(const Duration(seconds: 15), (_) {
      _now = DateTime.now();
      if (_quickOnceTargetEpochSec != null &&
          _now.millisecondsSinceEpoch >= _quickOnceTargetEpochSec! * 1000 + 2000) {
        _clearQuickOnceState();
        _widgetBridge.endLiveActivity();
        _syncWidgetSnapshot();
      }
      notifyListeners();
    });
    final savedOnceMeta = await _prefs.getQuickOneShotMeta();
    final expiresAtMs = savedOnceMeta?['expiresAtMs'];
    if (expiresAtMs != null && expiresAtMs > DateTime.now().millisecondsSinceEpoch) {
      final targetMs = expiresAtMs - 60000;
      if (targetMs > DateTime.now().millisecondsSinceEpoch) {
        _quickOnceTargetEpochSec = targetMs ~/ 1000;
        final startedMs = savedOnceMeta?['startedAtMs'];
        _quickOnceStartedEpochSec = startedMs != null
            ? startedMs ~/ 1000
            : (_quickOnceTargetEpochSec! - 900);
        _quickOnceMinutesSet = savedOnceMeta?['minutesSet'];
        final h = savedOnceMeta?['hour'];
        final m = savedOnceMeta?['minute'];
        if (h != null && m != null) {
          _quickOnceTimeText = '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}';
        }
        _syncCountdownTicker();
      }
    }
    await _widgetBridge.initialize(
      onAction: (action) {
        _pendingWidgetAction = action;
        _widgetActionNonce++;
        notifyListeners();
      },
      onThemeSynced: (synced) {
        if (synced != _theme) {
          _theme = synced;
          _prefs.setThemeId(synced.id);
          notifyListeners();
        }
      },
    );
    await _widgetBridge.setTravelNotifyConfig(enabled: _travelNotify, langCode: _langCode);
    _syncWidgetSnapshot();
    notifyListeners();
    if (_onboardingDone) {
      unawaited(trySilentAutoConnect());
    }
  }

  @override
  void dispose() {
    _clockTimer?.cancel();
    _countdownTimer?.cancel();
    _toastTimer?.cancel();
    super.dispose();
  }

  void setTheme(MoserFumeTheme next) {
    _theme = next;
    _prefs.setThemeId(next.id);
    _syncWidgetSnapshot(forceReload: true);
    notifyListeners();
  }

  void setLang(String code) {
    if (!AppStrings.supportedCodes.contains(code)) return;
    _langCode = code;
    _voiceLangOverride = null;
    _prefs.setLang(code);
    _prefs.setVoiceLang(null);
    _widgetBridge.setTravelNotifyConfig(enabled: _travelNotify, langCode: _langCode);
    if (!_isConnected) {
      _statusMessage = strings.ready;
      _statusKind = StatusKind.idle;
    }
    notifyListeners();
  }

  void setVoiceLang(String code) {
    if (!AppStrings.supportedCodes.contains(code)) return;
    if (code == _langCode) {
      _voiceLangOverride = null;
      _prefs.setVoiceLang(null);
    } else {
      _voiceLangOverride = code;
      _prefs.setVoiceLang(code);
    }
    HapticFeedback.selectionClick();
    notifyListeners();
  }

  void setSoundEnabled(bool val) {
    _soundEnabled = val;
    _prefs.setSoundEnabled(val);
    if (val) _playFeedback();
    notifyListeners();
  }

  Future<void> setPhoneAlarmNotify(bool enabled) async {
    if (enabled) {
      final granted = await _widgetBridge.requestNotificationPermission();
      _phoneAlarmNotify = granted;
      await _prefs.setPhoneAlarmNotify(granted);
    } else {
      _phoneAlarmNotify = false;
      await _prefs.setPhoneAlarmNotify(false);
      await _widgetBridge.cancelQuickAlarmNotification();
    }
    notifyListeners();
  }

  Future<void> setAutoRtcSync(bool enabled, {WatchPicker? picker}) async {
    _autoRtcSync = enabled;
    await _prefs.setAutoRtcSync(enabled);
    notifyListeners();
    if (_isConnected && shouldAutoSyncRtc(enabled: enabled, driftSec: _watchStatus?.rtcDriftSec)) {
      await syncRtc(picker: picker);
    }
  }

  Future<void> setAutoConnect(bool enabled) async {
    _autoConnect = enabled;
    await _prefs.setAutoConnect(enabled);
    notifyListeners();
    if (enabled) {
      await trySilentAutoConnect();
    }
  }

  Future<void> setTravelNotify(bool enabled) async {
    if (enabled) {
      final granted = await _widgetBridge.requestNotificationPermission();
      _travelNotify = granted;
      await _prefs.setTravelNotify(granted);
    } else {
      _travelNotify = false;
      await _prefs.setTravelNotify(false);
    }
    await _widgetBridge.setTravelNotifyConfig(enabled: _travelNotify, langCode: _langCode);
    notifyListeners();
  }

  /// Silently reconnects to the previously paired watch (`_lastWatchId`) on app launch
  /// or foreground resume. Never runs a full BLE scan, never pops a picker or error toast
  /// when the watch is out of range, and enforces a 5s cooldown between attempts.
  Future<void> clearTelemetry() async {
    _telemetry = const [];
    await _prefs.setWatchTelemetry(const []);
    notifyListeners();
  }

  void _recordTelemetry({
    int? rtcDriftSec,
    int? batteryPercent,
    bool isSyncEvent = false,
  }) {
    if (_demoMode) return;
    if (rtcDriftSec == null && batteryPercent == null) return;
    final nowSec = DateTime.now().toUtc().millisecondsSinceEpoch ~/ 1000;
    if (!isSyncEvent && _telemetry.isNotEmpty) {
      final last = _telemetry.last;
      if (nowSec - last.epochSec < 600 &&
          last.rtcDriftSec == rtcDriftSec &&
          last.batteryPercent == batteryPercent) {
        return;
      }
    }
    final next = [
      ..._telemetry,
      WatchTelemetrySample(
        epochSec: nowSec,
        rtcDriftSec: rtcDriftSec,
        batteryPercent: batteryPercent,
        isSyncEvent: isSyncEvent,
      ),
    ];
    _telemetry = next.length > 90 ? next.sublist(next.length - 90) : next;
    _prefs.setWatchTelemetry(_telemetry.map((e) => e.toJson()).toList());
  }

  Future<void> trySilentAutoConnect() async {
    if (!shouldAutoConnect(
      enabled: _autoConnect,
      isConnected: _isConnected || _ble.isConnected,
      demoMode: _demoMode,
      lastWatchId: _lastWatchId,
    )) {
      return;
    }
    if (_autoConnecting) return;
    final now = DateTime.now();
    if (_lastAutoConnectAttemptAt != null &&
        now.difference(_lastAutoConnectAttemptAt!) < const Duration(seconds: 5)) {
      return;
    }
    _autoConnecting = true;
    _lastAutoConnectAttemptAt = now;
    notifyListeners();
    try {
      final dev = await _ble.tryFastDirectDevice(_lastWatchId!);
      if (dev == null) return;
      await _ble.connectAndAuth(
        device: dev,
        userId: _userId,
        onStep: (_) {},
        handshakeTimeoutMsg: strings.errHandshakeTimeout,
        authErrBuilder: strings.errAuth,
      );
      if (!_ble.isConnected) return;
      _isConnected = true;
      _battery = await _ble.readBattery();
      final initialStatus = await _ble.readWatchStatus();
      _applyStatus(initialStatus);
      _recordTelemetry(
        rtcDriftSec: initialStatus.rtcDriftSec,
        batteryPercent: _battery,
      );
      final alarms = await _ble.readAlarms();
      _applyAlarms(alarms);
      try {
        _deviceInfo = await _ble.readDeviceInfo();
      } catch (_) {}
      int? autoSyncedFromDrift;
      if (shouldAutoSyncRtc(enabled: _autoRtcSync, driftSec: initialStatus.rtcDriftSec)) {
        try {
          autoSyncedFromDrift = initialStatus.rtcDriftSec;
          _applyStatus(await _ble.syncRtc());
        } catch (_) {
          autoSyncedFromDrift = null;
        }
      }
      if (autoSyncedFromDrift != null) {
        _recordTelemetry(
          rtcDriftSec: _watchStatus?.rtcDriftSec ?? 0,
          batteryPercent: _battery,
          isSyncEvent: true,
        );
        _setStatus(strings.msgAutoRtcOk(autoSyncedFromDrift), StatusKind.ok, celebrate: true);
      } else {
        _setStatus(strings.msgConnected(_ble.deviceName), StatusKind.ok);
      }
    } catch (_) {
      // Silent failure when watch is out of range or Bluetooth is off.
      _isConnected = _ble.isConnected;
      if (!_isConnected) {
        _statusKind = StatusKind.idle;
        _statusMessage = strings.ready;
        notifyListeners();
      }
    } finally {
      _autoConnecting = false;
      notifyListeners();
    }
  }

  Future<void> saveUserId(int id) async {
    _userId = id < 0 ? 0 : id;
    await _prefs.setUserId(_userId);
    _setStatus(strings.msgUidSaved(_userId), StatusKind.ok);
  }

  Future<void> saveAiConfig(AiConfig next) async {
    _aiConfig = next;
    await _prefs.setAiConfig(next);
    _syncWidgetSnapshot();
    _setStatus(strings.aiSavedMsg, StatusKind.ok);
  }

  void setSliderStepIndex(int idx) {
    final clamped = idx.clamp(0, sliderSteps.length - 1);
    if (clamped != _sliderStepIndex) {
      _sliderStepIndex = clamped;
      HapticFeedback.selectionClick();
      notifyListeners();
    }
  }

  void setQuickRepeatMode(QuickRepeatMode mode) {
    if (_quickRepeatMode != mode) {
      _quickRepeatMode = mode;
      HapticFeedback.selectionClick();
      notifyListeners();
    }
  }

  void dismissToast() {
    _toastTimer?.cancel();
    _statusKind = StatusKind.idle;
    notifyListeners();
  }

  void selectAlarmSlot(int slot) {
    _selectedAlarmSlot = slot == 2 ? 2 : 1;
    final a = _alarms[_selectedAlarmSlot - 1];
    _editHour = a.hour;
    _editMinute = a.minute;
    _editMask = a.repeatMask;
    _editEnabled = a.enabled;
    notifyListeners();
  }

  void setEditTime(int hour, int minute) {
    _editHour = hour.clamp(0, 23);
    _editMinute = minute.clamp(0, 59);
    notifyListeners();
  }

  void toggleEditDay(int dayIndex) {
    _editMask ^= (1 << dayIndex);
    notifyListeners();
  }

  void setEditDayMask(int mask) {
    _editMask = mask & 0x7F;
    notifyListeners();
  }

  void setEditEnabled(bool val) {
    _editEnabled = val;
    notifyListeners();
  }

  void changeCitySlot(int slotIdx, int cityIdx) {
    if (slotIdx < 0 || slotIdx >= _cityIndices.length) return;
    final copy = List<int>.from(_cityIndices);
    copy[slotIdx] = cityIdx;
    _cityIndices = copy;
    if (slotIdx == 0 && !_isConnected && !_demoMode) {
      _prefs.setLastActiveCityIndex(cityIdx);
      _syncWidgetSnapshot(forceReload: true);
    }
    notifyListeners();
  }

  void addCitySlot() {
    if (_cityIndices.length >= 6) {
      _setStatus(strings.errMaxCities, StatusKind.error);
      return;
    }
    final next = kGmtCities.firstWhere(
      (c) => !_cityIndices.contains(c.index),
      orElse: () => kGmtCities.first,
    );
    _cityIndices = [..._cityIndices, next.index];
    notifyListeners();
  }

  void removeCitySlot(int slotIdx) {
    if (_cityIndices.length <= 1 || slotIdx <= 0 || slotIdx >= _cityIndices.length) return;
    final copy = List<int>.from(_cityIndices)..removeAt(slotIdx);
    _cityIndices = copy;
    notifyListeners();
  }

  Future<void> makeHome(int slotIdx, {WatchPicker? picker}) async {
    if (slotIdx <= 0 || slotIdx >= _cityIndices.length) return;
    final copy = List<int>.from(_cityIndices);
    final picked = copy.removeAt(slotIdx);
    copy.insert(0, picked);
    _cityIndices = copy;
    _prefs.setLastActiveCityIndex(picked);
    if (!_isConnected && !_demoMode) {
      _syncWidgetSnapshot(forceReload: true);
    }
    notifyListeners();
    if (_isConnected || _demoMode) {
      await saveCities(picker: picker);
    }
  }

  void setLocalTimezoneAsHomeLocal() {
    final best = findClosestCityToDevice();
    final rest = _cityIndices.where((i) => i != best.index).toList();
    _cityIndices = [best.index, ...rest].take(6).toList();
    _prefs.setLastActiveCityIndex(best.index);
    if (!_isConnected && !_demoMode) {
      _syncWidgetSnapshot(forceReload: true);
    }
    notifyListeners();
  }

  void _setCaughtError(Object error) {
    if (MoserBleService.isBluetoothOffError(error)) {
      _setStatus(strings.errBluetoothOff, StatusKind.error);
      return;
    }
    _setStatus('${strings.errPrefix}: $error', StatusKind.error);
  }

  void _setStatus(String msg, StatusKind kind, {bool celebrate = false}) {
    _toastTimer?.cancel();
    _statusMessage = msg;
    _statusKind = kind;
    if (kind == StatusKind.ok || kind == StatusKind.error) {
      _toastTimer = Timer(
        Duration(milliseconds: kind == StatusKind.error ? 4500 : 3200),
        dismissToast,
      );
    }
    if (celebrate) {
      _celebrationNonce++;
      if (_soundEnabled) _playFeedback();
    }
    notifyListeners();
  }

  void _playFeedback() {
    HapticFeedback.mediumImpact();
    MoserChimePlayer.playSuccessChime();
  }

  Future<void> completeOnboarding() async {
    _onboardingDone = true;
    await _prefs.setOnboardingDone(true);
    notifyListeners();
  }

  Future<void> forgetSavedWatch() async {
    _lastWatchId = null;
    await _prefs.setLastWatchId(null);
    await disconnect();
  }

  void clearTroubleshoot() {
    _troubleshootKind = null;
  }

  void _triggerTroubleshoot(String kind) {
    _troubleshootKind = kind;
    _troubleshootNonce++;
    notifyListeners();
  }

  Future<bool> _ensureConnected(
    WatchPicker? picker, {
    bool hydrate = true,
  }) async {
    if (_ble.isConnected) return true;
    _setStatus(strings.step1, StatusKind.busy);

    BluetoothDevice? chosenDevice;
    // Fast direct reconnect to previously remembered watch (skips full scan)
    if (_lastWatchId != null) {
      chosenDevice = await _ble.tryFastDirectDevice(_lastWatchId!);
    }

    if (chosenDevice == null) {
      final watches = await _ble.findMoserWatches(savedRemoteId: _lastWatchId);
      if (watches.isEmpty) {
        _triggerTroubleshoot('not_found');
        throw MoserNotFoundException(strings.errNoWatchFound);
      }
      if (watches.length == 1) {
        chosenDevice = watches.first.device;
      } else if (picker != null) {
        final picked = await picker(watches);
        if (picked == null) {
          _setStatus(strings.ready, StatusKind.idle);
          return false;
        }
        chosenDevice = picked.device;
      } else {
        chosenDevice = watches.first.device;
      }
    }

    try {
      await _ble.connectAndAuth(
        device: chosenDevice,
        userId: _userId,
        onStep: (s) {
          final msg = switch (s) {
            2 => strings.step2,
            3 => strings.step3,
            4 => strings.step4,
            5 => strings.step5(_userId),
            _ => strings.step1,
          };
          _setStatus(msg, StatusKind.busy);
        },
        handshakeTimeoutMsg: strings.errHandshakeTimeout,
        authErrBuilder: strings.errAuth,
      );
    } on MoserAuthException catch (e) {
      if (e.code == 'e1') {
        _triggerTroubleshoot('auth_e1');
      }
      rethrow;
    }

    if (!_ble.isConnected) return false;

    _isConnected = true;
    final idStr = chosenDevice.remoteId.str;
    if (_lastWatchId != idStr) {
      _lastWatchId = idStr;
      await _prefs.setLastWatchId(idStr);
    }
    if (hydrate) {
      try {
        _battery = await _ble.readBattery();
      } catch (_) {}
      try {
        _applyStatus(await _ble.readWatchStatus());
      } catch (_) {}
      if (shouldAutoSyncRtc(enabled: _autoRtcSync, driftSec: _watchStatus?.rtcDriftSec)) {
        try {
          _applyStatus(await _ble.syncRtc());
        } catch (_) {}
      }
      try {
        _applyAlarms(await _ble.readAlarms());
      } catch (_) {}
      try {
        _deviceInfo = await _ble.readDeviceInfo();
      } catch (_) {}
    }
    notifyListeners();
    return true;
  }

  void _applyStatus(WatchStatus wt, {bool forceWidgetReload = false}) {
    final prevCityIdx = _watchStatus?.effectiveCity?.index;
    final prevDst = _isDst;
    _watchStatus = wt;
    if (wt.timeFormat24h != null) {
      _is24h = wt.timeFormat24h!;
      if (!_demoMode) _prefs.setIs24h(_is24h);
    }
    if (wt.dstEnabled != null) {
      _isDst = wt.dstEnabled!;
      if (!_demoMode) _prefs.setIsDst(_isDst);
    }
    if (wt.cities.isNotEmpty) {
      _cityIndices = wt.cities.map((c) => c.index).toList();
    }
    final syncedCity = wt.effectiveCity;
    if (!_demoMode && syncedCity != null) {
      _prefs.setLastActiveCityIndex(syncedCity.index);
    }
    final cityChanged = prevCityIdx != null && syncedCity != null && prevCityIdx != syncedCity.index;
    final dstChanged = prevDst != _isDst;
    _syncWidgetSnapshot(forceReload: forceWidgetReload || cityChanged || dstChanged);
  }

  void _applyAlarms(List<AlarmItem> alarms) {
    if (alarms.length >= 2) {
      _alarms = alarms.take(2).toList();
      final cur = _alarms[_selectedAlarmSlot - 1];
      _editHour = cur.hour;
      _editMinute = cur.minute;
      _editMask = cur.repeatMask;
      _editEnabled = cur.enabled;
      if (!_alarms[1].enabled && _quickOnceTargetEpochSec != null) {
        final beforeRing =
            DateTime.now().millisecondsSinceEpoch < _quickOnceTargetEpochSec! * 1000;
        _clearQuickOnceState();
        _widgetBridge.endLiveActivity();
        if (beforeRing) {
          _widgetBridge.cancelQuickAlarmNotification();
        }
      }
      _syncWidgetSnapshot();
    }
  }

  Future<void> startDemoMode() async {
    await _ble.disconnect();
    _demoMode = true;
    _isConnected = true;
    _battery = 88;
    _cityIndices = [31, 14, 13, 7, 15, 27];
    _is24h = true;
    _isDst = false;
    _alarms = const [
      AlarmItem(slot: 1, indexByte: 0, hour: 6, minute: 30, repeatMask: 0x3E, enabled: true),
      AlarmItem(slot: 2, indexByte: 1, hour: 7, minute: 30, repeatMask: 0x00, enabled: false),
    ];
    _applyAlarms(_alarms);
    _deviceInfo = const WatchDeviceInfo(
      manufacturer: 'Virtual Horology Lab',
      model: 'Calibre D10 (Demo)',
      firmware: '2.4.0-demo',
      hardware: 'Rev B',
      software: '1.0.0',
      serial: 'DEMO-0001',
    );
    _syncDemoWatchStatus();
    _setStatus(strings.demoStartedMsg, StatusKind.ok, celebrate: true);
  }

  void _syncDemoWatchStatus({bool forceWidgetReload = false}) {
    final cities = _cityIndices.map((i) => kCityByIndex[i]).whereType<GmtCity>().toList();
    final home = cities.isNotEmpty ? cities.first : kGmtCities[31];
    _watchStatus = WatchStatus(
      watchUtc: DateTime.now().toUtc(),
      activeCity: home,
      homeCity: home,
      cities: cities,
      timeFormat24h: _is24h,
      dstEnabled: _isDst,
      rtcDriftSec: 0,
    );
    _syncWidgetSnapshot(forceReload: forceWidgetReload);
  }

  Future<void> connectAndRead({WatchPicker? picker}) async {
    if (_demoMode) {
      _syncDemoWatchStatus();
      _setStatus(strings.demoStartedMsg, StatusKind.ok);
      return;
    }
    _setStatus(strings.msgConnecting, StatusKind.busy);
    try {
      if (!await _ensureConnected(picker, hydrate: false)) return;
      _battery = await _ble.readBattery();
      final initialStatus = await _ble.readWatchStatus();
      _applyStatus(initialStatus);
      _recordTelemetry(
        rtcDriftSec: initialStatus.rtcDriftSec,
        batteryPercent: _battery,
      );
      var alarms = await _ble.readAlarms();
      _applyAlarms(alarms);
      try {
        _deviceInfo = await _ble.readDeviceInfo();
      } catch (_) {}
      int? autoSyncedFromDrift;
      if (shouldAutoSyncRtc(enabled: _autoRtcSync, driftSec: initialStatus.rtcDriftSec)) {
        try {
          autoSyncedFromDrift = initialStatus.rtcDriftSec;
          _applyStatus(await _ble.syncRtc());
        } catch (_) {
          autoSyncedFromDrift = null;
        }
      }
      // Auto-OFF expired one-shot quick Alarm 2 on reconnect
      final meta = await _prefs.getQuickOneShotMeta();
      if (meta != null && alarms.length >= 2) {
        final a2 = alarms[1];
        final expiresAtMs = meta['expiresAtMs'] ?? 0;
        if (DateTime.now().millisecondsSinceEpoch >= expiresAtMs) {
          if (a2.enabled &&
              a2.hour == meta['hour'] &&
              a2.minute == meta['minute'] &&
              a2.repeatMask == meta['mask']) {
            alarms = await _ble.writeAlarm(
              slot: 2,
              hour: a2.hour,
              minute: a2.minute,
              repeatMask: a2.repeatMask,
              enabled: false,
            );
            _applyAlarms(alarms);
            await _prefs.setQuickOneShotMeta(null);
            _setStatus(strings.msgQuickAutoOff, StatusKind.ok);
            return;
          }
          await _prefs.setQuickOneShotMeta(null);
        }
      }
      if (autoSyncedFromDrift != null) {
        _recordTelemetry(
          rtcDriftSec: _watchStatus?.rtcDriftSec ?? 0,
          batteryPercent: _battery,
          isSyncEvent: true,
        );
        _setStatus(strings.msgAutoRtcOk(autoSyncedFromDrift), StatusKind.ok, celebrate: true);
      } else {
        _setStatus(strings.msgConnected(_ble.deviceName), StatusKind.ok);
      }
    } catch (e) {
      _isConnected = _ble.isConnected;
      _setCaughtError(e);
    }
  }

  Future<void> disconnect() async {
    if (_demoMode) {
      _demoMode = false;
      _isConnected = false;
      _battery = null;
      _deviceInfo = null;
      _watchStatus = null;
      _syncWidgetSnapshot();
      _setStatus(strings.msgDisconnected, StatusKind.idle);
      return;
    }
    await _ble.disconnect();
    _isConnected = false;
    _battery = null;
    _deviceInfo = null;
    _watchStatus = null;
    _syncWidgetSnapshot(forceReload: true);
    _setStatus(strings.msgDisconnected, StatusKind.idle);
  }

  static DateTime computeWatchAlarmRingDate({
    required DateTime targetInCity,
    int rtcDriftSec = 0,
  }) {
    final targetMinuteUtc = targetInCity.toUtc().subtract(
      Duration(
        seconds: targetInCity.second,
        milliseconds: targetInCity.millisecond,
        microseconds: targetInCity.microsecond,
      ),
    );
    return targetMinuteUtc.subtract(Duration(seconds: rtcDriftSec));
  }

  Future<void> setGoldenHourAlarm({WatchPicker? picker}) async {
    final astro = AstronomyInfo.compute(
      cityName: activeCity.name,
      cityLocalTime: currentWatchTime,
    );
    final leadMins = astro.nextGoldenHourLeadMinutes;
    if (leadMins == null || leadMins < 1) return;
    _quickRepeatMode = QuickRepeatMode.once;
    await setAlarm2InMinutes(
      leadMins,
      picker: picker,
      presetLabel: 'Golden Hour',
    );
  }

  Future<void> setAlarm2InMinutes(
    int minutes, {
    WatchPicker? picker,
    String? presetLabel,
  }) async {
    _setStatus(strings.msgAlarmInBusy(minutes), StatusKind.busy);
    if (_demoMode) {
      await Future<void>.delayed(const Duration(milliseconds: 160));
      final target = activeCity.quickTargetInCity(
        baseUtc: DateTime.now().toUtc(),
        addMinutes: minutes,
        dstEnabled: _isDst,
      );
      final mask = switch (_quickRepeatMode) {
        QuickRepeatMode.everyday => MoserProtocol.everydayMask,
        QuickRepeatMode.weekdays => MoserProtocol.weekdaysMask,
        QuickRepeatMode.once => 0x00,
      };
      _applyAlarms([
        _alarms[0],
        _alarms[1].copyWith(hour: target.hour, minute: target.minute, repeatMask: mask, enabled: true),
      ]);
      final hhmm = formatTime(target.hour, target.minute);
      if (_quickRepeatMode == QuickRepeatMode.once) {
        final targetDate = computeWatchAlarmRingDate(targetInCity: target);
        _now = DateTime.now();
        _quickOnceStartedEpochSec = _now.millisecondsSinceEpoch ~/ 1000;
        _quickOnceTargetEpochSec = targetDate.millisecondsSinceEpoch ~/ 1000;
        _quickOnceMinutesSet = minutes;
        _quickOnceLabel = presetLabel;
        _quickOnceTimeText = hhmm;
        _syncCountdownTicker();
        await _widgetBridge.startLiveActivity(
          targetDate: targetDate,
          theme: _theme,
          activeCity: activeCity,
          alarmTimeText: hhmm,
          minutesSet: minutes,
          presetLabel: presetLabel,
        );
        if (_phoneAlarmNotify) {
          final tag = (presetLabel != null && presetLabel.isNotEmpty) ? ' · $presetLabel' : '';
          await _widgetBridge.scheduleQuickAlarmNotification(
            targetDate: targetDate,
            title: 'Off-Grid+ Alarm 2$tag',
            body: '${activeCity.name} $hhmm (+${minutes}m)',
          );
        }
      } else {
        _clearQuickOnceState();
        await _widgetBridge.endLiveActivity();
        await _widgetBridge.cancelQuickAlarmNotification();
      }
      _syncWidgetSnapshot();
      _setStatus(strings.msgAlarmInOk(hhmm, minutes), StatusKind.ok, celebrate: true);
      return;
    }
    try {
      if (!await _ensureConnected(picker)) return;
      final wt = await _ble.readWatchStatus();
      _applyStatus(wt);
      final target = activeCity.quickTargetInCity(
        baseUtc: wt.watchUtc ?? DateTime.now().toUtc(),
        addMinutes: minutes,
        dstEnabled: _isDst,
      );
      final mask = switch (_quickRepeatMode) {
        QuickRepeatMode.everyday => MoserProtocol.everydayMask,
        QuickRepeatMode.weekdays => MoserProtocol.weekdaysMask,
        QuickRepeatMode.once => 0x00,
      };
      final alarms = await _ble.writeAlarm(
        slot: 2,
        hour: target.hour,
        minute: target.minute,
        repeatMask: mask,
        enabled: true,
      );
      _applyAlarms(alarms);
      final hhmm = formatTime(target.hour, target.minute);
      if (_quickRepeatMode == QuickRepeatMode.once) {
        _now = DateTime.now();
        final nowMs = _now.millisecondsSinceEpoch;
        final targetDate = computeWatchAlarmRingDate(
          targetInCity: target,
          rtcDriftSec: wt.rtcDriftSec ?? 0,
        );
        _quickOnceStartedEpochSec = nowMs ~/ 1000;
        _quickOnceTargetEpochSec = targetDate.millisecondsSinceEpoch ~/ 1000;
        _quickOnceMinutesSet = minutes;
        _quickOnceLabel = presetLabel;
        _quickOnceTimeText = hhmm;
        _syncCountdownTicker();
        await _prefs.setQuickOneShotMeta({
          'hour': target.hour,
          'minute': target.minute,
          'mask': mask,
          'startedAtMs': nowMs,
          'minutesSet': minutes,
          'expiresAtMs': targetDate.millisecondsSinceEpoch + 60000,
        });
        await _widgetBridge.startLiveActivity(
          targetDate: targetDate,
          theme: _theme,
          activeCity: activeCity,
          alarmTimeText: hhmm,
          minutesSet: minutes,
          presetLabel: presetLabel,
        );
        if (_phoneAlarmNotify) {
          final tag = (presetLabel != null && presetLabel.isNotEmpty) ? ' · $presetLabel' : '';
          await _widgetBridge.scheduleQuickAlarmNotification(
            targetDate: targetDate,
            title: 'Off-Grid+ Alarm 2$tag',
            body: '${activeCity.name} $hhmm (+${minutes}m)',
          );
        }
      } else {
        _clearQuickOnceState();
        await _prefs.setQuickOneShotMeta(null);
        await _widgetBridge.endLiveActivity();
        await _widgetBridge.cancelQuickAlarmNotification();
      }
      _syncWidgetSnapshot();
      _setStatus(strings.msgAlarmInOk(hhmm, minutes), StatusKind.ok, celebrate: true);
    } catch (e) {
      _setCaughtError(e);
    }
  }

  Future<void> saveSelectedAlarm({WatchPicker? picker}) async {
    final hhmm = '${_editHour.toString().padLeft(2, '0')}:${_editMinute.toString().padLeft(2, '0')}';
    _setStatus(strings.msgAlarmSaveBusy(_selectedAlarmSlot, hhmm), StatusKind.busy);
    if (_demoMode) {
      await Future<void>.delayed(const Duration(milliseconds: 160));
      final updated = List<AlarmItem>.from(_alarms);
      updated[_selectedAlarmSlot - 1] = updated[_selectedAlarmSlot - 1].copyWith(
        hour: _editHour,
        minute: _editMinute,
        repeatMask: _editMask,
        enabled: _editEnabled,
      );
      _applyAlarms(updated);
      _setStatus(strings.msgAlarmSaveOk(_selectedAlarmSlot, hhmm, _editEnabled), StatusKind.ok, celebrate: true);
      return;
    }
    try {
      if (!await _ensureConnected(picker)) return;
      final alarms = await _ble.writeAlarm(
        slot: _selectedAlarmSlot,
        hour: _editHour,
        minute: _editMinute,
        repeatMask: _editMask,
        enabled: _editEnabled,
      );
      _applyAlarms(alarms);
      if (_selectedAlarmSlot == 2) await _prefs.setQuickOneShotMeta(null);
      _setStatus(strings.msgAlarmSaveOk(_selectedAlarmSlot, hhmm, _editEnabled), StatusKind.ok, celebrate: true);
    } catch (e) {
      _setCaughtError(e);
    }
  }

  Future<void> quickToggleAlarm(int slot, {WatchPicker? picker}) async {
    final cur = _alarms[slot - 1];
    final nextEnabled = !cur.enabled;
    final mask = cur.repeatMask;
    _setStatus(
      nextEnabled ? strings.msgAlarmSaveBusy(slot, cur.formattedTime) : strings.msgAlarmOffBusy(slot),
      StatusKind.busy,
    );
    if (_demoMode) {
      await Future<void>.delayed(const Duration(milliseconds: 140));
      final updated = List<AlarmItem>.from(_alarms);
      updated[slot - 1] = cur.copyWith(enabled: nextEnabled);
      _applyAlarms(updated);
      _setStatus(
        nextEnabled ? strings.msgAlarmSaveOk(slot, cur.formattedTime, true) : strings.msgAlarmOffOk(slot),
        StatusKind.ok,
        celebrate: true,
      );
      return;
    }
    try {
      if (!await _ensureConnected(picker)) return;
      final alarms = await _ble.writeAlarm(
        slot: slot,
        hour: cur.hour,
        minute: cur.minute,
        repeatMask: mask,
        enabled: nextEnabled,
      );
      _applyAlarms(alarms);
      _setStatus(
        nextEnabled ? strings.msgAlarmSaveOk(slot, cur.formattedTime, true) : strings.msgAlarmOffOk(slot),
        StatusKind.ok,
        celebrate: true,
      );
    } catch (e) {
      _setCaughtError(e);
    }
  }

  Future<void> disableAlarm(int slot, {WatchPicker? picker}) async {
    _setStatus(strings.msgAlarmOffBusy(slot), StatusKind.busy);
    if (_demoMode) {
      await Future<void>.delayed(const Duration(milliseconds: 140));
      final updated = List<AlarmItem>.from(_alarms);
      updated[slot - 1] = updated[slot - 1].copyWith(enabled: false);
      _applyAlarms(updated);
      _setStatus(strings.msgAlarmOffOk(slot), StatusKind.ok, celebrate: true);
      return;
    }
    try {
      if (!await _ensureConnected(picker)) return;
      final cur = _alarms[slot - 1];
      final alarms = await _ble.writeAlarm(
        slot: slot,
        hour: cur.hour,
        minute: cur.minute,
        repeatMask: cur.repeatMask,
        enabled: false,
      );
      _applyAlarms(alarms);
      if (slot == 2) await _prefs.setQuickOneShotMeta(null);
      _setStatus(strings.msgAlarmOffOk(slot), StatusKind.ok, celebrate: true);
    } catch (e) {
      _setCaughtError(e);
    }
  }

  Future<void> saveCities({WatchPicker? picker}) async {
    final prevHomeIdx = _watchStatus?.homeCity?.index ?? _watchStatus?.activeCity?.index;
    _setStatus(strings.msgCitiesBusy, StatusKind.busy);
    if (_demoMode) {
      await Future<void>.delayed(const Duration(milliseconds: 160));
      _syncDemoWatchStatus(forceWidgetReload: true);
      _setStatus(strings.msgCitiesOk, StatusKind.ok, celebrate: true);
      return;
    }
    try {
      if (!await _ensureConnected(picker)) return;
      _applyStatus(await _ble.writeCities(_cityIndices), forceWidgetReload: true);
      if (prevHomeIdx != null && _cityIndices.isNotEmpty && prevHomeIdx != _cityIndices.first) {
        unawaited(_recordTravelTransition(prevHomeIdx, _cityIndices.first));
      }
      _setStatus(strings.msgCitiesOk, StatusKind.ok, celebrate: true);
    } catch (e) {
      _setCaughtError(e);
    }
  }

  Future<void> togglePref({
    required bool is24hPref,
    bool? targetValue,
    WatchPicker? picker,
  }) async {
    final prevVal = is24hPref ? _is24h : _isDst;
    final nextVal = targetValue ?? !prevVal;
    if (is24hPref) {
      _is24h = nextVal;
    } else {
      _isDst = nextVal;
    }
    _setStatus(strings.msgPrefsBusy, StatusKind.busy);
    if (_demoMode) {
      await Future<void>.delayed(const Duration(milliseconds: 140));
      _syncDemoWatchStatus(forceWidgetReload: !is24hPref);
      _setStatus(strings.msgPrefsOk, StatusKind.ok, celebrate: true);
      return;
    }
    try {
      if (!await _ensureConnected(picker)) {
        if (is24hPref) {
          _is24h = prevVal;
        } else {
          _isDst = prevVal;
        }
        notifyListeners();
        return;
      }
      final status = await _ble.writePref(is24hPref: is24hPref, enabled: nextVal);
      _applyStatus(status);
      _setStatus(strings.msgPrefsOk, StatusKind.ok, celebrate: true);
    } catch (e) {
      if (is24hPref) {
        _is24h = prevVal;
      } else {
        _isDst = prevVal;
      }
      _setCaughtError(e);
    }
  }

  Future<void> syncRtc({WatchPicker? picker}) async {
    _setStatus(strings.msgRtcBusy, StatusKind.busy);
    if (_demoMode) {
      await Future<void>.delayed(const Duration(milliseconds: 180));
      _syncDemoWatchStatus();
      _setStatus(strings.msgRtcOk, StatusKind.ok, celebrate: true);
      return;
    }
    try {
      if (!await _ensureConnected(picker)) return;
      final synced = await _ble.syncRtc();
      _applyStatus(synced);
      _recordTelemetry(
        rtcDriftSec: synced.rtcDriftSec ?? 0,
        batteryPercent: _battery,
        isSyncEvent: true,
      );
      _setStatus(strings.msgRtcOk, StatusKind.ok, celebrate: true);
    } catch (e) {
      _setCaughtError(e);
    }
  }

  Future<void> clearAiHistory() async {
    _aiHistory = const [];
    await _prefs.setAiHistory(const []);
    notifyListeners();
  }

  Future<void> _recordAiHistory(String query, String result, {bool isError = false}) async {
    _aiHistory = [AiLogEntry(query: query, result: result, isError: isError), ..._aiHistory].take(12).toList();
    await _prefs.setAiHistory(_aiHistory.map((e) => e.toJson()).toList());
    notifyListeners();
  }

  Future<void> toggleVoiceListening({
    WatchPicker? picker,
    void Function(String spoken)? onTranscribed,
    VoidCallback? onExecutedSuccess,
  }) async {
    if (_isListening) {
      await _voice.stop();
      _isListening = false;
      _liveTranscript = '';
      _voiceLevel = 0.0;
      dismissToast();
      notifyListeners();
      return;
    }
    _isListening = true;
    _liveTranscript = '';
    _voiceLevel = 0.0;
    _setStatus(strings.voiceListening, StatusKind.busy);
    try {
      final spoken = await _voice.listenOnce(
        effectiveVoiceLang,
        onPartial: (partial) {
          _liveTranscript = partial;
          onTranscribed?.call(partial);
          notifyListeners();
        },
        onLevel: (level) {
          _voiceLevel = level;
          notifyListeners();
        },
      );
      _isListening = false;
      _liveTranscript = '';
      _voiceLevel = 0.0;
      notifyListeners();
      if (spoken.isEmpty) {
        dismissToast();
        return;
      }
      onTranscribed?.call(spoken);
      final ok = await executeNaturalLanguage(spoken, picker: picker);
      if (ok) onExecutedSuccess?.call();
    } catch (e) {
      _isListening = false;
      _liveTranscript = '';
      _voiceLevel = 0.0;
      _setCaughtError(e);
    }
  }

  Future<bool> executeNaturalLanguage(
    String text, {
    WatchPicker? picker,
  }) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return false;

    if (_aiConfig.isConfigured) {
      _setStatus(
        strings.msgAiParsing(_aiConfig.provider.label, _aiConfig.effectiveModel),
        StatusKind.busy,
      );
      try {
        final liveUtc = _liveWatchUtc;
        final result = await _ai.parse(
          config: _aiConfig,
          text: trimmed,
          lang: _langCode,
          activeCity: activeCity.name,
          nowUtc: liveUtc,
          activeCityLocalTime: activeCity.nowInCity(baseUtc: liveUtc, dstEnabled: _isDst),
        );
        if (result.actions.isEmpty) {
          final msg = result.summary.isNotEmpty ? result.summary : strings.errAiNoAction;
          _setStatus(msg, StatusKind.error);
          await _recordAiHistory(trimmed, msg, isError: true);
          return false;
        }
        for (final act in result.actions) {
          await _executeAiAction(act, picker: picker);
          if (_statusKind == StatusKind.error) {
            await _recordAiHistory(trimmed, _statusMessage, isError: true);
            return false;
          }
        }
        final doneMsg = result.summary.isNotEmpty ? result.summary : _statusMessage;
        if (result.summary.isNotEmpty) {
          _setStatus(result.summary, StatusKind.ok);
        }
        await _recordAiHistory(trimmed, doneMsg, isError: false);
        return true;
      } catch (_) {
        // Automatic fallback to offline local parser when offline or API fails
      }
    }

    final cmd = MoserProtocol.parseNaturalLanguage(trimmed);
    if (cmd == null) {
      final err = strings.errNlParse(trimmed);
      _setStatus(err, StatusKind.error);
      await _recordAiHistory(trimmed, err, isError: true);
      return false;
    }
    switch (cmd.type) {
      case NaturalCommandType.alarmDisable:
        await disableAlarm(cmd.slot, picker: picker);
      case NaturalCommandType.alarmIn:
        await setAlarm2InMinutes(cmd.minutes ?? 10, picker: picker);
      case NaturalCommandType.alarmSet:
        _selectedAlarmSlot = cmd.slot;
        _editHour = cmd.hour ?? 7;
        _editMinute = cmd.minute ?? 0;
        _editMask = cmd.repeatMask ?? MoserProtocol.everydayMask;
        _editEnabled = true;
        await saveSelectedAlarm(picker: picker);
      case NaturalCommandType.setHomeCity:
        final idx = cmd.cityIndex;
        if (idx != null && kCityByIndex.containsKey(idx)) {
          final rest = _cityIndices.where((i) => i != idx).toList();
          _cityIndices = [idx, ...rest].take(6).toList();
          notifyListeners();
          await saveCities(picker: picker);
        }
      case NaturalCommandType.set24h:
        if (cmd.enabled != null) {
          await togglePref(is24hPref: true, targetValue: cmd.enabled, picker: picker);
        }
      case NaturalCommandType.setDst:
        if (cmd.enabled != null) {
          await togglePref(is24hPref: false, targetValue: cmd.enabled, picker: picker);
        }
      case NaturalCommandType.syncTime:
        await syncRtc(picker: picker);
    }
    final isErr = _statusKind == StatusKind.error;
    await _recordAiHistory(trimmed, _statusMessage, isError: isErr);
    return !isErr;
  }

  Future<void> _executeAiAction(
    AiAction act, {
    WatchPicker? picker,
  }) async {
    switch (act.action) {
      case 'alarm_disable':
        await disableAlarm(act.slot == 1 ? 1 : 2, picker: picker);
      case 'alarm_in':
        await setAlarm2InMinutes((act.minutes ?? 10).clamp(1, 1440), picker: picker);
      case 'alarm_set':
        _selectedAlarmSlot = act.slot == 1 ? 1 : 2;
        _editHour = (act.hour ?? 7).clamp(0, 23);
        _editMinute = (act.minute ?? 0).clamp(0, 59);
        _editMask = (act.repeatMask != null && act.repeatMask! >= 0)
            ? (act.repeatMask! & 0x7F)
            : MoserProtocol.everydayMask;
        _editEnabled = act.enabled ?? true;
        await saveSelectedAlarm(picker: picker);
      case 'set_home_city':
        final idx = act.cityIndex;
        if (idx != null && kCityByIndex.containsKey(idx)) {
          final rest = _cityIndices.where((i) => i != idx).toList();
          _cityIndices = [idx, ...rest].take(6).toList();
          notifyListeners();
          await saveCities(picker: picker);
        }
      case 'set_pref':
        if (act.timeFormat24h != null) {
          await togglePref(is24hPref: true, targetValue: act.timeFormat24h, picker: picker);
        }
        if (act.dstEnabled != null) {
          await togglePref(is24hPref: false, targetValue: act.dstEnabled, picker: picker);
        }
      case 'sync_time':
        await syncRtc(picker: picker);
    }
  }
}
