import 'dart:math' as math;
import 'dart:typed_data';

import 'package:audioplayers/audioplayers.dart';

/// Synthesizes and plays the signature two-tone Moser confirmation chime (C6 -> G6) 100% offline.
class MoserChimePlayer {
  MoserChimePlayer._();

  static final AudioPlayer _player = AudioPlayer();
  static Uint8List? _cachedWav;
  static bool _configured = false;

  static Future<void> playSuccessChime() async {
    try {
      if (!_configured) {
        await _player.setAudioContext(
          AudioContext(
            iOS: AudioContextIOS(
              category: AVAudioSessionCategory.playback,
              options: const {AVAudioSessionOptions.mixWithOthers},
            ),
            android: const AudioContextAndroid(
              isSpeakerphoneOn: false,
              stayAwake: false,
              contentType: AndroidContentType.sonification,
              usageType: AndroidUsageType.assistanceSonification,
              audioFocus: AndroidAudioFocus.none,
            ),
          ),
        );
        await _player.setReleaseMode(ReleaseMode.stop);
        _configured = true;
      }
      _cachedWav ??= buildChimeWavBytes();
      await _player.stop();
      await _player.play(BytesSource(_cachedWav!, mimeType: 'audio/wav'));
    } catch (_) {
      // Ignore in headless unit tests or if audio device unavailable
    }
  }

  /// Generates a 16-bit mono 44.1kHz PCM WAV of the two-tone chime (1046.5Hz + 1568.0Hz).
  static Uint8List buildChimeWavBytes() {
    const sampleRate = 44100;
    const totalMs = 260;
    final numSamples = (sampleRate * totalMs) ~/ 1000;
    final dataSize = numSamples * 2;
    final buf = ByteData(44 + dataSize);

    // RIFF WAV header
    void writeAscii(int offset, String s) {
      for (var i = 0; i < s.length; i++) {
        buf.setUint8(offset + i, s.codeUnitAt(i));
      }
    }

    writeAscii(0, 'RIFF');
    buf.setUint32(4, 36 + dataSize, Endian.little);
    writeAscii(8, 'WAVE');
    writeAscii(12, 'fmt ');
    buf.setUint32(16, 16, Endian.little); // PCM chunk size
    buf.setUint16(20, 1, Endian.little); // PCM format
    buf.setUint16(22, 1, Endian.little); // Mono
    buf.setUint32(24, sampleRate, Endian.little);
    buf.setUint32(28, sampleRate * 2, Endian.little); // Byte rate
    buf.setUint16(32, 2, Endian.little); // Block align
    buf.setUint16(34, 16, Endian.little); // Bits per sample
    writeAscii(36, 'data');
    buf.setUint32(40, dataSize, Endian.little);

    // Note 1: 1046.5 Hz (C6) from 0ms..95ms, Note 2: 1568.0 Hz (G6) from 90ms..250ms
    for (var i = 0; i < numSamples; i++) {
      final t = i / sampleRate;
      double sample = 0;

      if (t >= 0.0 && t < 0.095) {
        final lt = t;
        final attack = (lt / 0.012).clamp(0.0, 1.0);
        final decay = math.exp(-lt * 28.0);
        sample += math.sin(2 * math.pi * 1046.5 * lt) * attack * decay * 0.48;
      }
      if (t >= 0.088 && t < 0.255) {
        final lt = t - 0.088;
        final attack = (lt / 0.012).clamp(0.0, 1.0);
        final decay = math.exp(-lt * 18.0);
        sample += math.sin(2 * math.pi * 1568.0 * lt) * attack * decay * 0.55;
      }

      final pcm = (sample.clamp(-1.0, 1.0) * 32767).round();
      buf.setInt16(44 + i * 2, pcm, Endian.little);
    }

    return buf.buffer.asUint8List();
  }
}
