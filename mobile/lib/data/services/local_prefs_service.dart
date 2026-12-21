import 'package:shared_preferences/shared_preferences.dart';

class LocalPrefsService {
  static const _kUserId = 'moser_m1_user_id';
  static const _kTheme = 'moser_theme';
  static const _kLang = 'moser_lang';
  static const _kSound = 'moser_sound_enabled';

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
}
