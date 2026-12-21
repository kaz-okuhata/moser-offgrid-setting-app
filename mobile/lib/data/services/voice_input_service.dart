import 'package:flutter/services.dart';

/// Zero-dependency native voice recognition bridge (iOS SFSpeechRecognizer / Android RecognizerIntent).
class VoiceInputService {
  static const MethodChannel _channel = MethodChannel('moser/voice');
  void Function(String partial)? _onPartial;

  VoiceInputService() {
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'onPartial' && call.arguments is String) {
        _onPartial?.call(call.arguments as String);
      }
    });
  }

  static String localeForLang(String langCode) => switch (langCode) {
        'ja' => 'ja-JP',
        'fr' => 'fr-FR',
        'de' => 'de-DE',
        'it' => 'it-IT',
        'es' => 'es-ES',
        _ => 'en-US',
      };

  Future<String> listenOnce(
    String langCode, {
    void Function(String partial)? onPartial,
  }) async {
    _onPartial = onPartial;
    try {
      final res = await _channel.invokeMethod<String>('startListening', {
        'locale': localeForLang(langCode),
      });
      return (res ?? '').trim();
    } finally {
      _onPartial = null;
    }
  }

  Future<void> stop() async {
    try {
      await _channel.invokeMethod<void>('stopListening');
    } catch (_) {}
  }
}
