import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'ai_watch_parser_service.dart';

class LocalPrefsService {
  LocalPrefsService({FlutterSecureStorage? secureStorage})
      : _secure = secureStorage ??
            const FlutterSecureStorage(
              aOptions: AndroidOptions(encryptedSharedPreferences: true),
            );

  final FlutterSecureStorage _secure;

  static const _kUserId = 'moser_m1_user_id';
  static const _kTheme = 'moser_theme';
  static const _kLang = 'moser_lang';
  static const _kSound = 'moser_sound_enabled';
  static const _kAiProvider = 'moser_ai_provider';
  static const _kAiApiKey = 'moser_ai_api_key';
  static const _kAiModel = 'moser_ai_model';
  static const _kAiBaseUrl = 'moser_ai_base_url';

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

  Future<bool> getSoundEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_kSound) ?? true;
  }

  Future<void> setSoundEnabled(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kSound, enabled);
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
}
