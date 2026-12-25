import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'ai_watch_parser_service.dart';

class LocalPrefsService {
  LocalPrefsService({FlutterSecureStorage? secureStorage})
      : _secure = secureStorage ??
            const FlutterSecureStorage(
              iOptions: IOSOptions(
                accessibility: KeychainAccessibility.first_unlock_this_device,
              ),
            );

  final FlutterSecureStorage _secure;

  static const _kUserId = 'moser_m1_user_id';
  static const _kTheme = 'moser_theme';
  static const _kLang = 'moser_lang';
  static const _kVoiceLang = 'moser_voice_lang';
  static const _kSound = 'moser_sound_enabled';
  static const _kPhoneAlarmNotify = 'moser_phone_alarm_notify';
  static const _kAutoRtcSync = 'moser_auto_rtc_sync';
  static const _kAutoConnect = 'moser_auto_connect';
  static const _kTravelNotify = 'moser_travel_notify';
  static const _kAiProvider = 'moser_ai_provider';
  static const _kAiApiKey = 'moser_ai_api_key';
  static const _kAiModel = 'moser_ai_model';
  static const _kAiBaseUrl = 'moser_ai_base_url';
  static const _kQuickOneShot = 'moser_quick_a2_oneshot';
  static const _kAiHistory = 'moser_ai_history';
  static const _kLastWatchId = 'moser_last_watch_id';
  static const _kOnboardingDone = 'moser_onboarding_done';
  static const _kTravelJournal = 'moser_travel_journal_v1';
  static const _kUseMiles = 'moser_distance_miles';
  static const _kLastActiveCityIndex = 'moser_last_active_city_index';
  static const _kIs24h = 'moser_is_24h';
  static const _kIsDst = 'moser_is_dst';
  static const _kWatchTelemetry = 'moser_watch_telemetry_v1';

  Future<int> getUserId() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_kUserId) ?? 0;
  }

  Future<void> setUserId(int id) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_kUserId, id);
  }

  Future<String> getThemeId() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_kTheme) ?? 'blue';
  }

  Future<void> setThemeId(String id) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kTheme, id);
  }

  Future<String?> getLang() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_kLang);
  }

  Future<void> setLang(String code) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kLang, code);
  }

  Future<String?> getVoiceLang() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_kVoiceLang);
  }

  Future<void> setVoiceLang(String? code) async {
    final prefs = await SharedPreferences.getInstance();
    if (code == null || code.isEmpty) {
      await prefs.remove(_kVoiceLang);
    } else {
      await prefs.setString(_kVoiceLang, code);
    }
  }

  Future<bool> getSoundEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_kSound) ?? true;
  }

  Future<void> setSoundEnabled(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kSound, enabled);
  }

  Future<bool> getPhoneAlarmNotify() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_kPhoneAlarmNotify) ?? false;
  }

  Future<void> setPhoneAlarmNotify(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kPhoneAlarmNotify, enabled);
  }

  Future<bool> getAutoRtcSync() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_kAutoRtcSync) ?? false;
  }

  Future<void> setAutoRtcSync(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kAutoRtcSync, enabled);
  }

  Future<bool> getAutoConnect() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_kAutoConnect) ?? true;
  }

  Future<void> setAutoConnect(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kAutoConnect, enabled);
  }

  Future<bool> getTravelNotify() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_kTravelNotify) ?? false;
  }

  Future<void> setTravelNotify(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kTravelNotify, enabled);
  }

  Future<AiConfig> getAiConfig() async {
    final prefs = await SharedPreferences.getInstance();
    final provider = AiProvider.fromId(prefs.getString(_kAiProvider));
    final model = prefs.getString(_kAiModel) ?? '';
    final baseUrl = prefs.getString(_kAiBaseUrl) ?? '';
    String apiKey = '';
    try {
      apiKey = (await _secure.read(key: _kAiApiKey)) ?? '';
    } catch (_) {
      apiKey = '';
    }
    return AiConfig(
      provider: provider,
      apiKey: apiKey,
      model: model,
      customBaseUrl: baseUrl,
    );
  }

  Future<void> setAiConfig(AiConfig config) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kAiProvider, config.provider.id);
    await prefs.setString(_kAiModel, config.model.trim());
    await prefs.setString(_kAiBaseUrl, config.customBaseUrl.trim());
    try {
      if (config.apiKey.trim().isEmpty) {
        await _secure.delete(key: _kAiApiKey);
      } else {
        await _secure.write(key: _kAiApiKey, value: config.apiKey.trim());
      }
    } catch (_) {}
  }

  Future<Map<String, int>?> getQuickOneShotMeta() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_kQuickOneShot);
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return decoded.map((k, v) => MapEntry(k, (v as num).toInt()));
      }
    } catch (_) {}
    return null;
  }

  Future<void> setQuickOneShotMeta(Map<String, int>? meta) async {
    final prefs = await SharedPreferences.getInstance();
    if (meta == null) {
      await prefs.remove(_kQuickOneShot);
    } else {
      await prefs.setString(_kQuickOneShot, jsonEncode(meta));
    }
  }

  Future<List<Map<String, dynamic>>> getAiHistory() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_kAiHistory);
    if (raw == null || raw.isEmpty) return const [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        return decoded.whereType<Map>().map((m) => Map<String, dynamic>.from(m)).toList();
      }
    } catch (_) {}
    return const [];
  }

  Future<void> setAiHistory(List<Map<String, dynamic>> items) async {
    final prefs = await SharedPreferences.getInstance();
    if (items.isEmpty) {
      await prefs.remove(_kAiHistory);
    } else {
      await prefs.setString(_kAiHistory, jsonEncode(items));
    }
  }

  Future<String?> getLastWatchId() async {
    final prefs = await SharedPreferences.getInstance();
    final id = prefs.getString(_kLastWatchId);
    return (id != null && id.isNotEmpty) ? id : null;
  }

  Future<void> setLastWatchId(String? id) async {
    final prefs = await SharedPreferences.getInstance();
    if (id == null || id.isEmpty) {
      await prefs.remove(_kLastWatchId);
    } else {
      await prefs.setString(_kLastWatchId, id);
    }
  }

  Future<bool> getOnboardingDone() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_kOnboardingDone) ?? false;
  }

  Future<void> setOnboardingDone(bool done) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kOnboardingDone, done);
  }

  Future<int?> getLastActiveCityIndex() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_kLastActiveCityIndex);
  }

  Future<void> setLastActiveCityIndex(int index) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_kLastActiveCityIndex, index);
  }

  Future<bool> getIs24h() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_kIs24h) ?? true;
  }

  Future<void> setIs24h(bool is24h) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kIs24h, is24h);
  }

  Future<bool> getIsDst() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_kIsDst) ?? false;
  }

  Future<void> setIsDst(bool isDst) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kIsDst, isDst);
  }

  Future<List<Map<String, dynamic>>> getWatchTelemetry() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_kWatchTelemetry);
    if (raw == null || raw.isEmpty) return const [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        return decoded.whereType<Map>().map((m) => Map<String, dynamic>.from(m)).toList();
      }
    } catch (_) {}
    return const [];
  }

  Future<void> setWatchTelemetry(List<Map<String, dynamic>> items) async {
    final prefs = await SharedPreferences.getInstance();
    if (items.isEmpty) {
      await prefs.remove(_kWatchTelemetry);
    } else {
      await prefs.setString(_kWatchTelemetry, jsonEncode(items));
    }
  }

  Future<List<Map<String, dynamic>>> getTravelJournal() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_kTravelJournal);
    if (raw == null || raw.isEmpty) return const [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        return decoded.whereType<Map>().map((m) => Map<String, dynamic>.from(m)).toList();
      }
    } catch (_) {}
    return const [];
  }

  Future<void> setTravelJournal(List<Map<String, dynamic>> items) async {
    final prefs = await SharedPreferences.getInstance();
    if (items.isEmpty) {
      await prefs.remove(_kTravelJournal);
    } else {
      await prefs.setString(_kTravelJournal, jsonEncode(items));
    }
  }

  Future<bool> getUseMiles() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_kUseMiles) ?? false;
  }

  Future<void> setUseMiles(bool useMiles) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kUseMiles, useMiles);
  }
}
