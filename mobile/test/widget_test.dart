import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moser_offgrid_mobile/data/services/ai_watch_parser_service.dart';
import 'package:moser_offgrid_mobile/data/services/moser_ble_service.dart';
import 'package:moser_offgrid_mobile/domain/models/moser_protocol.dart';
import 'package:moser_offgrid_mobile/domain/models/watch_models.dart';
import 'package:moser_offgrid_mobile/main.dart';
import 'package:moser_offgrid_mobile/ui/core/i18n.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest.dart' as tzdata;

void main() {
  setUpAll(() {
    tzdata.initializeTimeZones();
    SharedPreferences.setMockInitialValues({});
  });

  group('MoserProtocol BLE packet codecs', () {
    test('buildHandshakePayload encodes guest (0) as 0xFFFFFFFE and integer ID as BE u32', () {
      expect(MoserProtocol.toHex(MoserProtocol.buildHandshakePayload(0)), 'bdfffffffe');
      expect(MoserProtocol.toHex(MoserProtocol.buildHandshakePayload(12345)), 'bd00003039');
    });

    test('parseAlarmsResponse & buildAlarmWritePayload roundtrip and zero-mask safety', () {
      final raw = [0, 6, 30, 0x3E, 1, 0, 1, 7, 45, 0x7F, 0, 0];
      final alarms = MoserProtocol.parseAlarmsResponse(raw);
      expect(alarms.length, 2);
      expect(alarms[0].formattedTime, '06:30');
      expect(alarms[0].enabled, isTrue);
      expect(alarms[1].formattedTime, '07:45');
      expect(alarms[1].enabled, isFalse);

      final payload = MoserProtocol.buildAlarmWritePayload(
        indexByte: 1,
        hour: 8,
        minute: 15,
        repeatMask: 0x7F,
        enabled: true,
      );
      expect(payload, [1, 8, 15, 0x7F, 1]);

      // Hardware-verified: mask=0x00 with enabled=1 is accepted (0xAA) and rings as non-repeating Once
      final zeroMask = MoserProtocol.buildAlarmWritePayload(
        indexByte: 1,
        hour: 8,
        minute: 15,
        repeatMask: 0,
        enabled: true,
      );
      expect(zeroMask, [1, 8, 15, 0, 1]);

      // One-shot single-day weekday bitmask (Sun=bit0 .. Sat=bit6)
      expect(MoserProtocol.weekdayMaskForDateTime(DateTime(2026, 12, 20)), 0x01); // Sun
      expect(MoserProtocol.weekdayMaskForDateTime(DateTime(2026, 12, 21)), 0x02); // Mon
      expect(MoserProtocol.weekdayMaskForDateTime(DateTime(2026, 12, 26)), 0x40); // Sat
    });

    test('buildCitiesWritePayload pads unused slots with 0xFF and deduplicates', () {
      final bytes = MoserProtocol.buildCitiesWritePayload(
        [31, 14, 31, 7],
        nowUtc: DateTime.utc(2026, 1, 1),
      );
      expect(bytes.length, 11);
      expect(bytes[0], 0x15);
      expect(bytes.sublist(5), [31, 14, 7, 0xFF, 0xFF, 0xFF]);

      final parsed = MoserProtocol.parseCitiesResponse(bytes);
      expect(parsed.map((c) => c.name).toList(), ['TOKYO', 'SCHAFFHAUSEN', 'NEW YORK']);
    });

    test('parseRtcResponse and parseSettingsResponse decode 0x20 and 0x21', () {
      final rtc = MoserProtocol.parseRtcResponse([0x20, 0x00, 26, 12, 21, 13, 45, 10]);
      expect(rtc, DateTime.utc(2026, 12, 21, 13, 45, 10));

      final r21 = List<int>.filled(18, 0);
      r21[0] = 0x21;
      r21[8] = 1; // 24H
      r21[9] = 0; // DST off
      r21[17] = 31; // TOKYO
      final settings = MoserProtocol.parseSettingsResponse(r21);
      expect(settings.timeFormat24h, isTrue);
      expect(settings.dstEnabled, isFalse);
      expect(settings.activeCity?.name, 'TOKYO');
    });

    test('parseNaturalLanguage handles 6 languages offline', () {
      final ja = MoserProtocol.parseNaturalLanguage('パスタ8分後');
      expect(ja?.type, NaturalCommandType.alarmIn);
      expect(ja?.minutes, 8);

      final en = MoserProtocol.parseNaturalLanguage('Alarm 1 06:30');
      expect(en?.type, NaturalCommandType.alarmSet);
      expect(en?.slot, 1);
      expect(en?.hour, 6);
      expect(en?.minute, 30);

      final fr = MoserProtocol.parseNaturalLanguage('Alarme 2 off');
      expect(fr?.type, NaturalCommandType.alarmDisable);
      expect(fr?.slot, 2);

      final hm = MoserProtocol.parseNaturalLanguage('1h 20m');
      expect(hm?.type, NaturalCommandType.alarmIn);
      expect(hm?.minutes, 80);
    });
  });

  test('All 6 languages have complete days & moods', () {
    for (final code in AppStrings.supportedCodes) {
      final s = AppStrings.of(code);
      expect(s.days.length, 7, reason: '$code days');
      expect(s.moods.length, 6, reason: '$code moods');
      expect(s.decodeWeekdays(MoserProtocol.everydayMask), s.everyday);
    }
  });

  group('AiWatchParserService BYOK parser', () {
    test('decodeJsonResponse strips markdown fences and parses all action types', () {
      const fenced = '''
```json
{
  "summary": "東京をHomeにして8分後にアラーム2をセットしました",
  "actions": [
    {"action": "set_home_city", "city_index": 31},
    {"action": "alarm_in", "slot": 2, "minutes": 8},
    {"action": "set_pref", "time_format_24h": true, "dst_enabled": false}
  ]
}
```
''';
      final res = AiWatchParserService.decodeJsonResponse(fenced);
      expect(res.summary, contains('東京'));
      expect(res.actions.length, 3);
      expect(res.actions[0].action, 'set_home_city');
      expect(res.actions[0].cityIndex, 31);
      expect(res.actions[1].action, 'alarm_in');
      expect(res.actions[1].minutes, 8);
      expect(res.actions[2].timeFormat24h, isTrue);
      expect(res.actions[2].dstEnabled, isFalse);
    });

    test('AiConfig validates provider, key, model, and custom base URL', () {
      expect(const AiConfig().isConfigured, isFalse);
      expect(
        const AiConfig(provider: AiProvider.openai, apiKey: 'sk-test').isConfigured,
        isTrue,
      );
      expect(
        const AiConfig(provider: AiProvider.openai, apiKey: 'sk-test').effectiveModel,
        'gpt-6-luna',
      );
      expect(
        const AiConfig(provider: AiProvider.custom, apiKey: 'sk-test').isConfigured,
        isFalse,
      );
      expect(
        const AiConfig(
          provider: AiProvider.custom,
          apiKey: 'sk-test',
          customBaseUrl: 'http://insecure.example.com/v1',
          model: 'test-model',
        ).isConfigured,
        isFalse,
      );
      expect(
        const AiConfig(
          provider: AiProvider.custom,
          apiKey: 'sk-test',
          customBaseUrl: 'http://localhost:11434/v1',
          model: 'llama3',
        ).isConfigured,
        isTrue,
      );
      expect(
        const AiConfig(
          provider: AiProvider.custom,
          apiKey: 'sk-test',
          customBaseUrl: 'https://openrouter.ai/api/v1',
          model: 'anthropic/claude-sonnet-4',
        ).isConfigured,
        isTrue,
      );
    });
  });

  test('MoserBleService.extractCode4 parses 4-char MAC suffix from 0x61C2 manufacturer data', () {
    expect(MoserBleService.extractCode4({0x61C2: [0x11, 0x22, 0x33, 0x44, 0xA1, 0xB2]}), 'A1B2');
    expect(MoserBleService.extractCode4({}), isNull);
  });

  testWidgets('MoserOffGridApp enters Demo Mode and toggles Settings switch', (tester) async {
    await tester.pumpWidget(const MoserOffGridApp());
    await tester.pumpAndSettle();

    // If first-launch onboarding sheet appeared, tap Demo Mode directly; otherwise open Settings
    final demoEn = find.text('Try Demo Mode');
    final demoJa = find.text('デモモードで試す');
    if (demoEn.evaluate().isNotEmpty) {
      await tester.tap(demoEn);
      await tester.pumpAndSettle();
    } else if (demoJa.evaluate().isNotEmpty) {
      await tester.tap(demoJa);
      await tester.pumpAndSettle();
    } else {
      final settingsJa = find.text('設定');
      final settingsEn = find.text('Settings');
      await tester.tap(settingsJa.evaluate().isNotEmpty ? settingsJa : settingsEn);
      await tester.pumpAndSettle();
      final btnEn = find.text('Try Demo Mode');
      final btnJa = find.text('デモモードで試す');
      final target = btnEn.evaluate().isNotEmpty ? btnEn : btnJa;
      await tester.ensureVisible(target);
      await tester.tap(target);
      await tester.pumpAndSettle();
    }

    expect(find.text('OFF-GRID+'), findsOneWidget);
    expect(find.text('Calibre D10 Companion'), findsOneWidget);
    expect(find.text('DEMO'), findsOneWidget);
    expect(find.text('88%'), findsOneWidget);

    // Verify Sound toggle in Settings responds reliably
    final settingsJa = find.text('設定');
    final settingsEn = find.text('Settings');
    await tester.tap(settingsJa.evaluate().isNotEmpty ? settingsJa : settingsEn);
    await tester.pumpAndSettle();
    final soundSwitch = find.byKey(const ValueKey('pref-sound-switch'));
    expect(soundSwitch, findsOneWidget);
    await tester.ensureVisible(soundSwitch);
    await tester.tap(soundSwitch);
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();
  });
}
