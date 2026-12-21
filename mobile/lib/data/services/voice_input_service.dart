import 'package:flutter/services.dart';

/// Zero-dependency native voice recognition bridge (iOS SFSpeechRecognizer / Android RecognizerIntent).
class VoiceInputService {
  static const MethodChannel _channel = MethodChannel('moser/voice');

  static String localeForLang(String langCode) => switch (langCode) {
        'ja' => 'ja-JP',
        'fr' => 'fr-FR',
        'de' => 'de-DE',
        'it' => 'it-IT',
        'es' => 'es-ES',
        _ => 'en-US',
      };

  Future<String> listenOnce(String langCode) async {
    final res = await _channel.invokeMethod<String>('startListening', {
      'locale': localeForLang(langCode),
    });
    return (res ?? '').trim();
  }

  Future<void> stop() async {
    try {
      await _channel.invokeMethod<void>('stopListening');
    } catch (_) {}
  }
}
