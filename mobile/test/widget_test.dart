import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moser_offgrid_mobile/data/services/ai_watch_parser_service.dart';
import 'package:moser_offgrid_mobile/data/services/local_prefs_service.dart';
import 'package:moser_offgrid_mobile/data/services/moser_ble_service.dart';
import 'package:moser_offgrid_mobile/data/services/tip_jar_service.dart';
import 'package:moser_offgrid_mobile/data/services/widget_bridge_service.dart';
import 'package:moser_offgrid_mobile/domain/models/astronomy.dart';
import 'package:moser_offgrid_mobile/ui/features/home/view_models/watch_view_model.dart';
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

    test('handshakeStatusHex uses the first notify byte', () {
      expect(MoserProtocol.handshakeStatusHex([0xAA]), 'aa');
      expect(MoserProtocol.handshakeStatusHex([0xAA, 0x00]), 'aa');
      expect(MoserProtocol.handshakeStatusHex([0xE1]), 'e1');
      expect(MoserProtocol.handshakeStatusHex(const []), '');
    });

    test('isBluetoothOffError recognizes adapter-off failures on Android and iPhone', () {
      expect(MoserBleService.isBluetoothOffError(const MoserBluetoothOffException()), isTrue);
      expect(
        MoserBleService.isBluetoothOffError(
          Exception('PlatformException(startScan, Bluetooth must be turned on, null, null)'),
        ),
        isTrue,
      );
      expect(
        MoserBleService.isBluetoothOffError(
          Exception('bluetooth must be turned on. (CBManagerStatePoweredOff)'),
        ),
        isTrue,
      );
      expect(MoserBleService.isBluetoothOffError(Exception('Handshake timed out')), isFalse);
      expect(AppStrings.of('ja').errBluetoothOff, 'Bluetooth をオンにしてください');
    });

    test('TipJarService is enabled on iPhone only (Android stays non-monetized)', () {
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      final tipJar = TipJarService();
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      expect(tipJar.isSupportedPlatform, isFalse);
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      expect(tipJar.isSupportedPlatform, isTrue);
      debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
      expect(tipJar.isSupportedPlatform, isFalse);
    });

    test('androidReconnectSettleRemaining waits out the post-disconnect gap', () {
      final closed = DateTime.utc(2026, 12, 25, 22, 43, 19);
      expect(
        MoserBleService.androidReconnectSettleRemaining(
          lastClosedAt: closed,
          now: closed.add(const Duration(milliseconds: 1710)),
        ),
        const Duration(milliseconds: 4290),
      );
      expect(
        MoserBleService.androidReconnectSettleRemaining(
          lastClosedAt: closed,
          now: closed.add(const Duration(seconds: 6)),
        ),
        Duration.zero,
      );
      expect(
        MoserBleService.androidReconnectSettleRemaining(
          lastClosedAt: null,
          now: closed,
        ),
        Duration.zero,
      );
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
      r21[8] = 0; // DST off (hardware-verified: byte[8] = DST)
      r21[9] = 1; // 24H on (hardware-verified: byte[9] = 24H)
      r21[17] = 31; // TOKYO
      final settings = MoserProtocol.parseSettingsResponse(r21);
      expect(settings.timeFormat24h, isTrue);
      expect(settings.dstEnabled, isFalse);
      expect(settings.activeCity?.name, 'TOKYO');

      // Live Calibre D10 hardware capture: 24H=ON (byte[9]=0x01), DST=OFF (byte[8]=0x00), SINGAPORE (0x1b=27)
      final live21 = [0x21, 0x04, 0x04, 0x00, 0x00, 0x00, 0x00, 0x01, 0x00, 0x01, 0x00, 0x08, 0x01, 0x09, 0x35, 0x20, 0x01, 0x1b, 0x00, 0x0e];
      final liveSettings = MoserProtocol.parseSettingsResponse(live21);
      expect(liveSettings.dstEnabled, isFalse);
      expect(liveSettings.timeFormat24h, isTrue);
      expect(liveSettings.activeCity?.name, 'SINGAPORE');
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

      final half = MoserProtocol.parseNaturalLanguage('1時間半後に鳴らして');
      expect(half?.type, NaturalCommandType.alarmIn);
      expect(half?.minutes, 90);

      final pmWeekdays = MoserProtocol.parseNaturalLanguage('平日の午後7時半にアラーム1');
      expect(pmWeekdays?.type, NaturalCommandType.alarmSet);
      expect(pmWeekdays?.slot, 1);
      expect(pmWeekdays?.hour, 19);
      expect(pmWeekdays?.minute, 30);
      expect(pmWeekdays?.repeatMask, MoserProtocol.weekdaysMask);

      final oncePm = MoserProtocol.parseNaturalLanguage('Set alarm 2 to 8pm once');
      expect(oncePm?.type, NaturalCommandType.alarmSet);
      expect(oncePm?.hour, 20);
      expect(oncePm?.minute, 0);
      expect(oncePm?.repeatMask, 0x00);

      final onceJaExact = MoserProtocol.parseNaturalLanguage('20時35分にワンタイムのアラーム設定');
      expect(onceJaExact?.type, NaturalCommandType.alarmSet);
      expect(onceJaExact?.hour, 20);
      expect(onceJaExact?.minute, 35);
      expect(onceJaExact?.repeatMask, 0x00);

      final cityJa = MoserProtocol.parseNaturalLanguage('ロンドンをホームにして');
      expect(cityJa?.type, NaturalCommandType.setHomeCity);
      expect(cityJa?.cityIndex, 13);

      final cityEn = MoserProtocol.parseNaturalLanguage('Set New York as home');
      expect(cityEn?.type, NaturalCommandType.setHomeCity);
      expect(cityEn?.cityIndex, 7);

      final pref12h = MoserProtocol.parseNaturalLanguage('12時間表示にして');
      expect(pref12h?.type, NaturalCommandType.set24h);
      expect(pref12h?.enabled, isFalse);

      final prefDst = MoserProtocol.parseNaturalLanguage('Auto DST off');
      expect(prefDst?.type, NaturalCommandType.setDst);
      expect(prefDst?.enabled, isFalse);

      final sync = MoserProtocol.parseNaturalLanguage('時刻同期して');
      expect(sync?.type, NaturalCommandType.syncTime);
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

      const onceJson = '''
{"summary":"20:35にワンタイムのアラームを設定しました","actions":[{"action":"alarm_set","slot":2,"hour":20,"minute":35,"repeat_mask":0,"enabled":true}]}
''';
      final onceRes = AiWatchParserService.decodeJsonResponse(onceJson);
      expect(onceRes.actions.length, 1);
      expect(onceRes.actions.first.action, 'alarm_set');
      expect(onceRes.actions.first.hour, 20);
      expect(onceRes.actions.first.minute, 35);
      expect(onceRes.actions.first.repeatMask, 0);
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

  test('WidgetDeepLinkAction.parse handles voice and quick timer URLs', () {
    final voice = WidgetDeepLinkAction.parse('offgridplus://voice');
    expect(voice?.kind, WidgetDeepLinkKind.voice);
    expect(voice?.quickMinutes, isNull);

    final quick15 = WidgetDeepLinkAction.parse('offgridplus://quick?minutes=15&label=MEET');
    expect(quick15?.kind, WidgetDeepLinkKind.quick);
    expect(quick15?.quickMinutes, 15);
    expect(quick15?.presetLabel, 'MEET');

    final gmt = WidgetDeepLinkAction.parse('offgridplus://gmt');
    expect(gmt?.kind, WidgetDeepLinkKind.gmt);

    final connect = WidgetDeepLinkAction.parse('offgridplus://connect');
    expect(connect?.kind, WidgetDeepLinkKind.connect);

    final quickPlain = WidgetDeepLinkAction.parse('offgridplus://quick');
    expect(quickPlain?.kind, WidgetDeepLinkKind.quick);
    expect(quickPlain?.quickMinutes, isNull);

    expect(WidgetDeepLinkAction.parse('https://example.com/voice'), isNull);
    expect(WidgetDeepLinkAction.parse('offgridplus://quick?minutes=999')?.quickMinutes, isNull);
  });

  test('WatchViewModel.computeWatchAlarmRingDate aligns to :00 second and compensates RTC drift', () {
    final target = DateTime.utc(2026, 12, 23, 2, 8, 44, 500);
    // No drift: alarm rings at exact 02:08:00Z
    expect(
      WatchViewModel.computeWatchAlarmRingDate(targetInCity: target),
      DateTime.utc(2026, 12, 23, 2, 8, 0),
    );
    // Watch is +5s ahead of phone: watch hits 02:08:00 when phone is at 02:07:55Z
    expect(
      WatchViewModel.computeWatchAlarmRingDate(targetInCity: target, rtcDriftSec: 5),
      DateTime.utc(2026, 12, 23, 2, 7, 55),
    );
  });

  test('GmtCity.quickTargetInCity rounds to nearest minute within ±30 seconds', () {
    final tokyo = kCityByIndex[31]!;
    // 11:15:29 JST + 3 min -> 11:18 (no bump, rings in 2m31s)
    final tLow = tokyo.quickTargetInCity(
      baseUtc: DateTime.utc(2026, 12, 23, 2, 15, 29),
      addMinutes: 3,
    );
    expect(tLow.hour, 11);
    expect(tLow.minute, 18);

    // 11:15:30 JST + 3 min -> 11:19 (+1 min bump, rings in 3m30s)
    final tHigh = tokyo.quickTargetInCity(
      baseUtc: DateTime.utc(2026, 12, 23, 2, 15, 30),
      addMinutes: 3,
    );
    expect(tHigh.hour, 11);
    expect(tHigh.minute, 19);
  });

  test('AstronomyInfo.compute calculates Tokyo sunrise/sunset and moon age offline', () {
    final tokyo = kCityByIndex[31]!;
    final dt = tokyo.nowInCity(baseUtc: DateTime.utc(2026, 12, 23, 5, 0, 0)); // 14:00 JST
    final info = AstronomyInfo.compute(cityName: tokyo.name, cityLocalTime: dt);
    expect(info.sunriseText.startsWith('06:'), isTrue);
    expect(info.sunsetText.startsWith('16:'), isTrue);
    expect(info.isDaytime, isTrue);
    expect(info.moonAgeDays, inInclusiveRange(0.0, 29.54));
    expect(info.moonLabel, isNotEmpty);
    expect(info.constellation, SeasonalConstellation.orion);

    final sydney = kCityByIndex[33]!;
    final sydneyDt = sydney.nowInCity(baseUtc: DateTime.utc(2026, 12, 23, 12, 0, 0));
    final sydneyInfo = AstronomyInfo.compute(cityName: sydney.name, cityLocalTime: sydneyDt);
    expect(sydneyInfo.constellation, SeasonalConstellation.crux);
  });

  test('findClosestCityToDevice matches device timezone offset and abbreviation', () {
    final ref = DateTime.utc(2026, 12, 23, 12, 0, 0);
    expect(
      findClosestCityToDevice(offset: const Duration(hours: 8), timeZoneName: 'SGT', referenceUtc: ref).name,
      'SINGAPORE',
    );
    expect(
      findClosestCityToDevice(offset: const Duration(hours: 8), timeZoneName: 'HKT', referenceUtc: ref).name,
      'HONG KONG',
    );
    expect(
      findClosestCityToDevice(offset: const Duration(hours: 9), timeZoneName: 'JST', referenceUtc: ref).name,
      'TOKYO',
    );
    expect(
      findClosestCityToDevice(offset: const Duration(hours: 1), timeZoneName: 'CET', referenceUtc: ref).name,
      'SCHAFFHAUSEN',
    );
    // Non-exact offset falls back to nearest city (UTC+9:30 -> TOKYO/SEOUL or SYDNEY/ADELAIDE nearest)
    final nearest = findClosestCityToDevice(offset: const Duration(hours: 5, minutes: 45), timeZoneName: 'NPT', referenceUtc: ref);
    expect(nearest.name, 'DELHI');
  });

  test('WatchViewModel.shouldAutoSyncRtc triggers only when enabled and |drift| >= 2s', () {
    expect(WatchViewModel.shouldAutoSyncRtc(enabled: false, driftSec: 5), isFalse);
    expect(WatchViewModel.shouldAutoSyncRtc(enabled: true, driftSec: null), isFalse);
    expect(WatchViewModel.shouldAutoSyncRtc(enabled: true, driftSec: 0), isFalse);
    expect(WatchViewModel.shouldAutoSyncRtc(enabled: true, driftSec: 1), isFalse);
    expect(WatchViewModel.shouldAutoSyncRtc(enabled: true, driftSec: -1), isFalse);
    expect(WatchViewModel.shouldAutoSyncRtc(enabled: true, driftSec: 2), isTrue);
    expect(WatchViewModel.shouldAutoSyncRtc(enabled: true, driftSec: -2), isTrue);
    expect(WatchViewModel.shouldAutoSyncRtc(enabled: true, driftSec: -7), isTrue);
  });

  test('WatchTelemetrySummary.compute calculates drift rate, sync exclusion, and battery days', () {
    final empty = WatchTelemetrySummary.compute(const []);
    expect(empty.sampleCount, 0);
    expect(empty.latestDriftSec, isNull);
    expect(empty.dailyRateSecPerDay, isNull);
    expect(empty.estimatedDaysRemaining, isNull);

    const daySec = 86400;
    final base = 1798000000;
    final summary = WatchTelemetrySummary.compute([
      WatchTelemetrySample(epochSec: base, rtcDriftSec: 0, batteryPercent: 100),
      WatchTelemetrySample(epochSec: base + daySec, rtcDriftSec: 1, batteryPercent: 99),
      // Sync event resets drift to 0 — should NOT skew daily rate calculation
      WatchTelemetrySample(epochSec: base + daySec + 60, rtcDriftSec: 0, batteryPercent: 99, isSyncEvent: true),
      WatchTelemetrySample(epochSec: base + 10 * daySec, rtcDriftSec: 9, batteryPercent: 95),
    ]);
    expect(summary.sampleCount, 4);
    expect(summary.latestDriftSec, 9);
    expect(summary.latestBatteryPercent, 95);
    expect(summary.dailyRateSecPerDay, closeTo(1.0, 0.05));
    // 5% drop over 10 days = 0.5%/day -> 95% / 0.5 = 190 days
    expect(summary.estimatedDaysRemaining, 190);
    expect(summary.driftSeries, [0, 1, 0, 9]);
    expect(summary.batterySeries, [100, 99, 99, 95]);
  });

  test('Watch Passport calculates great-circle distance, km/mi formatting, undo-dedupe, and yearly summary', () {
    final km = AstronomyInfo.distanceKmBetweenCities('SINGAPORE', 'TOKYO');
    expect(km, inInclusiveRange(5250, 5360));
    expect(AstronomyInfo.formatDistance(5310, useMiles: false), '5,310 km');
    expect(AstronomyInfo.formatDistance(5310, useMiles: true), '3,299 mi');

    // Singapore (27) -> Tokyo (31) at t0
    final t0 = DateTime.utc(2026, 6, 15, 10, 0).millisecondsSinceEpoch ~/ 1000;
    final afterFirst = WatchViewModel.applyTravelTransition(
      existing: const [],
      fromCityIndex: 27,
      toCityIndex: 31,
      nowEpochSec: t0,
    );
    expect(afterFirst.length, 1);
    expect(afterFirst.first.distanceKm, km);

    // Accidental switch back within 10 minutes undoes the entry cleanly
    final undone = WatchViewModel.applyTravelTransition(
      existing: afterFirst,
      fromCityIndex: 31,
      toCityIndex: 27,
      nowEpochSec: t0 + 180,
    );
    expect(undone, isEmpty);

    // Genuine return flight 2 days later is recorded
    final afterReturn = WatchViewModel.applyTravelTransition(
      existing: afterFirst,
      fromCityIndex: 31,
      toCityIndex: 27,
      nowEpochSec: t0 + 172800,
    );
    expect(afterReturn.length, 2);

    final summary2026 = TravelJournalSummary.compute(afterReturn, year: 2026);
    expect(summary2026.tripCount, 2);
    expect(summary2026.cityCount, 2);
    expect(summary2026.totalDistanceKm, km * 2);
    expect(TravelJournalSummary.compute(afterReturn, year: 2025).tripCount, 0);
  });

  test('WatchViewModel.computeTravelSuggestion detects timezone offset drift without false positives', () {
    final decUtc = DateTime.utc(2026, 12, 25, 8, 0);
    final tokyo = kCityByIndex[31]!; // UTC+9
    final singapore = kCityByIndex[27]!; // UTC+8

    // Disconnected -> never suggest
    expect(
      WatchViewModel.computeTravelSuggestion(
        isConnectedOrDemo: false,
        activeCity: tokyo,
        isDst: true,
        deviceOffset: const Duration(hours: 0),
        deviceTzName: 'GMT',
        referenceUtc: decUtc,
      ),
      isNull,
    );

    // Same UTC offset (Singapore UTC+8 vs Hong Kong HKT UTC+8) -> no false positive
    expect(
      WatchViewModel.computeTravelSuggestion(
        isConnectedOrDemo: true,
        activeCity: singapore,
        isDst: true,
        deviceOffset: const Duration(hours: 8),
        deviceTzName: 'HKT',
        referenceUtc: decUtc,
      ),
      isNull,
    );

    // Different UTC offset (Watch TOKYO UTC+9 -> Device GMT UTC+0) -> suggests LONDON
    final london = WatchViewModel.computeTravelSuggestion(
      isConnectedOrDemo: true,
      activeCity: tokyo,
      isDst: true,
      deviceOffset: const Duration(hours: 0),
      deviceTzName: 'GMT',
      referenceUtc: decUtc,
    );
    expect(london?.name, 'LONDON');

    // Dismissed for GMT (0 min) -> suppressed
    expect(
      WatchViewModel.computeTravelSuggestion(
        isConnectedOrDemo: true,
        activeCity: tokyo,
        isDst: true,
        deviceOffset: const Duration(hours: 0),
        deviceTzName: 'GMT',
        referenceUtc: decUtc,
        dismissedOffsetMin: 0,
      ),
      isNull,
    );

    // Moved to a new timezone (EST UTC-5 = -300 min) -> re-appears with NEW YORK
    final ny = WatchViewModel.computeTravelSuggestion(
      isConnectedOrDemo: true,
      activeCity: tokyo,
      isDst: true,
      deviceOffset: const Duration(hours: -5),
      deviceTzName: 'EST',
      referenceUtc: decUtc,
      dismissedOffsetMin: 0,
    );
    expect(ny?.name, 'NEW YORK');
  });

  test('WatchViewModel.shouldAutoConnect requires enabled, disconnected, non-demo, and saved watch ID', () {
    expect(
      WatchViewModel.shouldAutoConnect(
        enabled: true,
        isConnected: false,
        demoMode: false,
        lastWatchId: 'AA:BB:CC:DD:EE:FF',
      ),
      isTrue,
    );
    expect(
      WatchViewModel.shouldAutoConnect(
        enabled: false,
        isConnected: false,
        demoMode: false,
        lastWatchId: 'AA:BB:CC:DD:EE:FF',
      ),
      isFalse,
    );
    expect(
      WatchViewModel.shouldAutoConnect(
        enabled: true,
        isConnected: true,
        demoMode: false,
        lastWatchId: 'AA:BB:CC:DD:EE:FF',
      ),
      isFalse,
    );
    expect(
      WatchViewModel.shouldAutoConnect(
        enabled: true,
        isConnected: false,
        demoMode: true,
        lastWatchId: 'AA:BB:CC:DD:EE:FF',
      ),
      isFalse,
    );
    expect(
      WatchViewModel.shouldAutoConnect(
        enabled: true,
        isConnected: false,
        demoMode: false,
        lastWatchId: null,
      ),
      isFalse,
    );
  });

  test('formatClockTime and GmtCity.nowInCity respect 12h/24h and DST flags', () {
    expect(formatClockTime(0, 5, is24h: true), '00:05');
    expect(formatClockTime(0, 5, is24h: false), '12:05 AM');
    expect(formatClockTime(12, 30, is24h: false), '12:30 PM');
    expect(formatClockTime(14, 9, is24h: false), '2:09 PM');
    expect(formatClockTime(23, 59, is24h: true), '23:59');

    // Sydney in December (Southern Hemisphere summer / AEDT = UTC+11)
    final sydney = kCityByIndex[33]!;
    final decUtc = DateTime.utc(2026, 12, 24, 12, 0);
    final withDst = sydney.nowInCity(baseUtc: decUtc, dstEnabled: true);
    final withoutDst = sydney.nowInCity(baseUtc: decUtc, dstEnabled: false);
    expect(withDst.hour, 23); // UTC+11
    expect(withoutDst.hour, 22); // UTC+10 standard time when DST OFF

    // Tokyo has no DST -> unchanged
    final tokyo = kCityByIndex[31]!;
    expect(
      tokyo.nowInCity(baseUtc: decUtc, dstEnabled: true).hour,
      tokyo.nowInCity(baseUtc: decUtc, dstEnabled: false).hour,
    );
  });

  testWidgets('WatchViewModel.setTheme syncs theme with forceReload=true to iOS widget channel', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    final calls = <MethodCall>[];
    const channel = MethodChannel('offgrid/widget');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      channel,
      (call) async {
        calls.add(call);
        if (call.method == 'syncSnapshot') return true;
        if (call.method == 'startLiveActivity') return true;
        if (call.method == 'endLiveActivity') return true;
        if (call.method == 'requestNotificationPermission') return true;
        if (call.method == 'scheduleQuickAlarmNotification') return true;
        if (call.method == 'cancelQuickAlarmNotification') return true;
        return null;
      },
    );

    final vm = WatchViewModel(
      bleService: MoserBleService(),
      prefsService: LocalPrefsService(),
    );
    try {
      vm.setSoundEnabled(false);
      vm.setTheme(MoserFumeTheme.green);
      vm.setTheme(MoserFumeTheme.red);
      vm.setTheme(MoserFumeTheme.blue);
      await tester.pump();

      final syncCalls = calls.where((c) => c.method == 'syncSnapshot').toList();
      expect(syncCalls.length, 3);
      expect((syncCalls[0].arguments as Map)['theme'], 'green');
      expect((syncCalls[0].arguments as Map)['forceReload'], isTrue);
      expect((syncCalls[1].arguments as Map)['theme'], 'red');
      expect((syncCalls[1].arguments as Map)['forceReload'], isTrue);
      expect((syncCalls[2].arguments as Map)['theme'], 'blue');
      expect((syncCalls[2].arguments as Map)['forceReload'], isTrue);

      // Verify live countdown & optional iPhone notification lifecycle in Demo Mode
      expect(vm.phoneAlarmNotify, isFalse);
      await tester.runAsync(() async {
        await vm.setPhoneAlarmNotify(true);
        await vm.startDemoMode();
        await vm.setAlarm2InMinutes(15, presetLabel: 'MEET');
      });
      expect(vm.phoneAlarmNotify, isTrue);
      expect(vm.activeQuickCountdownRemaining, isNotNull);
      expect(vm.activeQuickCountdownProgress, greaterThan(0.0));
      expect(vm.activeQuickCountdownLabel, 'MEET');
      expect(calls.any((c) => c.method == 'startLiveActivity'), isTrue);
      expect(calls.any((c) => c.method == 'scheduleQuickAlarmNotification'), isTrue);

      await tester.runAsync(() async {
        await vm.cancelQuickOnceAlarm();
      });
      expect(vm.activeQuickCountdownRemaining, isNull);
      expect(calls.any((c) => c.method == 'endLiveActivity'), isTrue);
      expect(calls.any((c) => c.method == 'cancelQuickAlarmNotification'), isTrue);
    } finally {
      vm.dispose();
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null);
      debugDefaultTargetPlatformOverride = null;
    }
  });

  testWidgets('Android Timezone Change Alert stays on only when notification permission is granted', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    final calls = <MethodCall>[];
    const channel = MethodChannel('offgrid/widget');
    var granted = false;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      channel,
      (call) async {
        calls.add(call);
        if (call.method == 'requestNotificationPermission') return granted;
        return true;
      },
    );

    final vm = WatchViewModel(
      bleService: MoserBleService(),
      prefsService: LocalPrefsService(),
    );
    try {
      await tester.runAsync(() async {
        await vm.setTravelNotify(true);
      });
      expect(vm.travelNotify, isFalse);
      expect(
        calls.where((c) => c.method == 'setTravelNotifyConfig').last.arguments,
        {'enabled': false, 'lang': 'ja'},
      );

      granted = true;
      calls.clear();
      await tester.runAsync(() async {
        await vm.setTravelNotify(true);
      });
      expect(vm.travelNotify, isTrue);
      expect(
        calls.where((c) => c.method == 'setTravelNotifyConfig').last.arguments,
        {'enabled': true, 'lang': 'ja'},
      );
    } finally {
      vm.dispose();
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null);
      debugDefaultTargetPlatformOverride = null;
    }
  });

  testWidgets('Android quick alarm phone notify stays off until permission is granted', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    final calls = <MethodCall>[];
    const channel = MethodChannel('offgrid/widget');
    var granted = false;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      channel,
      (call) async {
        calls.add(call);
        if (call.method == 'requestNotificationPermission') return granted;
        if (call.method == 'scheduleQuickAlarmNotification') return true;
        if (call.method == 'cancelQuickAlarmNotification') return true;
        return true;
      },
    );

    final vm = WatchViewModel(
      bleService: MoserBleService(),
      prefsService: LocalPrefsService(),
    );
    try {
      vm.setSoundEnabled(false);
      expect(vm.phoneAlarmNotify, isFalse);
      await tester.runAsync(() async {
        await vm.setPhoneAlarmNotify(true);
      });
      expect(vm.phoneAlarmNotify, isFalse);

      granted = true;
      await tester.runAsync(() async {
        await vm.setPhoneAlarmNotify(true);
        await vm.startDemoMode();
        await vm.setAlarm2InMinutes(8, presetLabel: 'TEA');
      });
      expect(vm.phoneAlarmNotify, isTrue);
      expect(calls.any((c) => c.method == 'scheduleQuickAlarmNotification'), isTrue);
      final scheduled = calls.lastWhere((c) => c.method == 'scheduleQuickAlarmNotification');
      expect((scheduled.arguments as Map)['title'], 'Off-Grid+ Alarm 2 · TEA');

      await tester.runAsync(() async {
        await vm.cancelQuickOnceAlarm();
      });
      expect(calls.any((c) => c.method == 'cancelQuickAlarmNotification'), isTrue);
    } finally {
      vm.dispose();
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null);
      debugDefaultTargetPlatformOverride = null;
    }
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

  testWidgets('Settings footer shows the pubspec app version', (tester) async {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    final version = RegExp(r'^version:\s*([0-9]+\.[0-9]+\.[0-9]+)', multiLine: true)
        .firstMatch(pubspec)!
        .group(1)!;

    await tester.pumpWidget(const MoserOffGridApp());
    await tester.pumpAndSettle();

    final demoEn = find.text('Try Demo Mode');
    final demoJa = find.text('デモモードで試す');
    if (demoEn.evaluate().isNotEmpty) {
      await tester.tap(demoEn);
      await tester.pumpAndSettle();
    } else if (demoJa.evaluate().isNotEmpty) {
      await tester.tap(demoJa);
      await tester.pumpAndSettle();
    }

    final settingsJa = find.text('設定');
    final settingsEn = find.text('Settings');
    await tester.tap(settingsJa.evaluate().isNotEmpty ? settingsJa : settingsEn);
    await tester.pumpAndSettle();

    final footer = find.text('Off-Grid+ (Mobile) · v$version');
    await tester.scrollUntilVisible(
      footer,
      300,
      scrollable: find.byType(Scrollable).last,
    );
    expect(footer, findsOneWidget);
    expect(find.text('Off-Grid+ (Mobile) · v1.1.0'), findsNothing);
    expect(find.text('開発者を応援する（Tip Jar）'), findsNothing);
    expect(find.text('Support Off-Grid+ (Tip Jar)'), findsNothing);
  });

  testWidgets('Settings shows Tip Jar after store prices load', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    const channel = MethodChannel('offgrid/tipjar');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'fetchProducts') {
        return [
          {'id': TipJarService.coffeeId, 'displayPrice': r'$2.99'},
          {'id': TipJarService.lunchId, 'displayPrice': r'$7.99'},
          {'id': TipJarService.patronId, 'displayPrice': r'$14.99'},
        ];
      }
      if (call.method == 'purchase') return 'purchased';
      return null;
    });
    addTearDown(() {
      debugDefaultTargetPlatformOverride = null;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null);
    });

    await tester.pumpWidget(const MoserOffGridApp());
    await tester.pumpAndSettle();

    final demoEn = find.text('Try Demo Mode');
    final demoJa = find.text('デモモードで試す');
    if (demoEn.evaluate().isNotEmpty) {
      await tester.tap(demoEn);
      await tester.pumpAndSettle();
    } else if (demoJa.evaluate().isNotEmpty) {
      await tester.tap(demoJa);
      await tester.pumpAndSettle();
    }

    final settingsJa = find.text('設定');
    final settingsEn = find.text('Settings');
    await tester.tap(settingsJa.evaluate().isNotEmpty ? settingsJa : settingsEn);
    await tester.pumpAndSettle();

    final tipJa = find.text('開発者を応援する（Tip Jar）');
    final tipEn = find.text('Support Off-Grid+ (Tip Jar)');
    final tipTitle = tipJa.evaluate().isNotEmpty ? tipJa : tipEn;
    await tester.scrollUntilVisible(
      tipTitle,
      300,
      scrollable: find.byType(Scrollable).last,
    );
    expect(tipTitle, findsOneWidget);
    expect(find.text(r'$2.99'), findsOneWidget);
    expect(find.text(r'$7.99'), findsOneWidget);
    expect(find.text(r'$14.99'), findsOneWidget);

    await tester.tap(find.text(r'$2.99'));
    await tester.pumpAndSettle();
    final thanksJa = find.text('温かいご支援ありがとうございます！今後の開発の励みにします。');
    final thanksEn = find.text('Thank you so much for supporting Off-Grid+!');
    expect(
      thanksJa.evaluate().isNotEmpty || thanksEn.evaluate().isNotEmpty,
      isTrue,
    );
  });

  testWidgets('Watch Passport manual Add Trip saves and shows the journey', (tester) async {
    await tester.pumpWidget(const MoserOffGridApp());
    await tester.pumpAndSettle();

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

    final gmtJa = find.text('GMT都市');
    final gmtEn = find.text('GMT');
    await tester.tap(gmtJa.evaluate().isNotEmpty ? gmtJa : gmtEn);
    await tester.pumpAndSettle();

    final passportBtn = find.byKey(const Key('watch-passport-open-btn'));
    await tester.ensureVisible(passportBtn);
    await tester.tap(passportBtn);
    await tester.pumpAndSettle();

    final addTrip = find.byKey(const Key('watch-passport-add-trip'));
    await tester.dragUntilVisible(
      addTrip,
      find.byKey(const Key('watch-passport-scroll')),
      const Offset(0, -240),
    );
    await tester.tap(addTrip);
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('watch-passport-save-trip')));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.textContaining('TOKYO'), findsWidgets);
    expect(find.textContaining('SCHAFFHAUSEN'), findsWidgets);
  });

  testWidgets('Android Watch Passport share sends the PNG to the system share sheet', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    final calls = <MethodCall>[];
    const channel = MethodChannel('offgrid/widget');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      channel,
      (call) async {
        calls.add(call);
        if (call.method == 'shareImage') return true;
        if (call.method == 'syncSnapshot') return true;
        if (call.method == 'setTravelNotifyConfig') return true;
        return null;
      },
    );

    try {
      await tester.pumpWidget(const MoserOffGridApp());
      await tester.pumpAndSettle();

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

      final gmtJa = find.text('GMT都市');
      final gmtEn = find.text('GMT');
      await tester.tap(gmtJa.evaluate().isNotEmpty ? gmtJa : gmtEn);
      await tester.pumpAndSettle();

      final passportBtn = find.byKey(const Key('watch-passport-open-btn'));
      await tester.ensureVisible(passportBtn);
      await tester.tap(passportBtn);
      await tester.pumpAndSettle();

      final shareBtn = find.byKey(const Key('watch-passport-share'));
      await tester.dragUntilVisible(
        shareBtn,
        find.byKey(const Key('watch-passport-scroll')),
        const Offset(0, -240),
      );
      await tester.runAsync(() async {
        await tester.tap(shareBtn);
        await tester.pump();
        await Future<void>.delayed(const Duration(milliseconds: 400));
      });
      await tester.pumpAndSettle();

      final shareCalls = calls.where((c) => c.method == 'shareImage').toList();
      expect(shareCalls, isNotEmpty);
      final args = shareCalls.first.arguments as Map;
      expect(args['filename'], startsWith('offgrid-passport-'));
      expect((args['bytes'] as Uint8List).length, greaterThan(100));
    } finally {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null);
      debugDefaultTargetPlatformOverride = null;
    }
  });

  test('AstronomyInfo computes morning/evening Golden Hour windows and solar phases', () {
    final base = AstronomyInfo.compute(
      cityName: 'TOKYO',
      cityLocalTime: DateTime(2026, 12, 26, 12, 0),
    );
    expect(base.solarPhase, SolarPhaseKind.day);
    expect(base.sunriseMinutes, isNotNull);
    expect(base.sunsetMinutes, isNotNull);
    expect(base.goldenMorningRangeText, isNotNull);
    expect(base.goldenEveningRangeText, isNotNull);
    expect(base.goldenMorningProgressEnd, greaterThan(0.0));
    expect(base.goldenEveningProgressStart, lessThan(1.0));

    final riseMin = base.sunriseMinutes!.round() + 15;
    final morning = AstronomyInfo.compute(
      cityName: 'TOKYO',
      cityLocalTime: DateTime(2026, 12, 26, riseMin ~/ 60, riseMin % 60),
    );
    expect(morning.solarPhase, SolarPhaseKind.goldenMorning);

    final setMin = base.sunsetMinutes!.round() - 15;
    final evening = AstronomyInfo.compute(
      cityName: 'TOKYO',
      cityLocalTime: DateTime(2026, 12, 26, setMin ~/ 60, setMin % 60),
    );
    expect(evening.solarPhase, SolarPhaseKind.goldenEvening);
    expect(evening.minutesUntilNextGoldenHour, 0);

    final blueEveMin = base.sunsetMinutes!.round() + 10;
    final blueEve = AstronomyInfo.compute(
      cityName: 'TOKYO',
      cityLocalTime: DateTime(2026, 12, 26, blueEveMin ~/ 60, blueEveMin % 60),
    );
    expect(blueEve.solarPhase, SolarPhaseKind.blueEvening);
    expect(blueEve.blueEveningRangeText, isNotNull);

    final night = AstronomyInfo.compute(
      cityName: 'TOKYO',
      cityLocalTime: DateTime(2026, 12, 26, 22, 0),
    );
    expect(night.solarPhase, SolarPhaseKind.night);
    expect(base.minutesUntilNextGoldenHour, greaterThan(0));
    expect(base.nextGoldenHourLeadMinutes, greaterThan(0));
    expect(base.solarElevationDeg, greaterThan(10.0));
    expect(base.solarAzimuthDeg, inInclusiveRange(0.0, 360.0));
    expect(base.solarPositionText, contains('°'));
    expect(night.solarElevationDeg, lessThan(0.0));
  });

  test('WorldTimeSweetSpot finds optimal business-hours overlap across multiple cities', () {
    // Base times: Singapore 09:00, Tokyo 10:00, Schaffhausen 02:00, London 01:00
    // In +8h: SG 17:00, TY 18:00 (out), ZRH 10:00, LON 09:00 -> 3/4 match (SG, ZRH, LON)
    // In +7h: SG 16:00, TY 17:00, ZRH 09:00, LON 08:00 -> 3/4 match (SG, TY, ZRH)
    final spot = WorldTimeSweetSpot.compute([
      DateTime(2026, 12, 26, 9, 0),
      DateTime(2026, 12, 26, 10, 0),
      DateTime(2026, 12, 26, 2, 0),
      DateTime(2026, 12, 26, 1, 0),
    ]);
    expect(spot.totalCities, 4);
    expect(spot.hasOverlap, isTrue);
    expect(spot.maxMatches, 3);
    expect(spot.bestStartOffsetMin, isNotNull);
    expect(spot.bestEndOffsetMin, greaterThan(spot.bestStartOffsetMin!));

    // Two cities in close timezones (SG 09:00, Tokyo 10:00) overlap 100% (2/2) immediately.
    final full = WorldTimeSweetSpot.compute([
      DateTime(2026, 12, 26, 9, 0),
      DateTime(2026, 12, 26, 10, 0),
    ]);
    expect(full.isAllCitiesOverlap, isTrue);
    expect(full.maxMatches, 2);
  });

  testWidgets('GMT tab shows WorldTimeScrubber and expands Destination Sky on city tap', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const MoserOffGridApp());
    await tester.pumpAndSettle();

    final demoEn = find.text('Try Demo Mode');
    final demoJa = find.text('デモモードで試す');
    if (demoEn.evaluate().isNotEmpty) {
      await tester.tap(demoEn);
      await tester.pumpAndSettle();
    } else if (demoJa.evaluate().isNotEmpty) {
      await tester.tap(demoJa);
      await tester.pumpAndSettle();
    }

    final gmtJa = find.text('GMT都市');
    final gmtEn = find.text('GMT');
    await tester.tap(gmtJa.evaluate().isNotEmpty ? gmtJa : gmtEn);
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('world-time-scrubber-track')), findsOneWidget);
    expect(find.byKey(const Key('gmt-city-sky-0')), findsNothing);

    await tester.tap(find.byKey(const Key('gmt-city-row-0')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('gmt-city-sky-0')), findsOneWidget);

    // Tap again collapses cleanly
    await tester.tap(find.byKey(const Key('gmt-city-row-0')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('gmt-city-sky-0')), findsNothing);
  });

  test('TideInfo computes coastal high/low tides, spring/neap cycles, and inland fallback', () {
    final fullMoonCoastal = TideInfo.compute(
      cityName: 'SINGAPORE',
      cityLocalTime: DateTime(2026, 12, 26, 14, 0),
      moonPhase: 0.50,
    );
    expect(fullMoonCoastal.isCoastal, isTrue);
    expect(fullMoonCoastal.cycleKind, TideCycleKind.spring);
    expect(fullMoonCoastal.tidalForcePercent, greaterThanOrEqualTo(95));
    expect(fullMoonCoastal.curve24h.length, 49);
    expect(fullMoonCoastal.nextHighText, matches(RegExp(r'^\d{2}:\d{2}$')));
    expect(fullMoonCoastal.nextLowText, matches(RegExp(r'^\d{2}:\d{2}$')));

    final quarterInland = TideInfo.compute(
      cityName: 'SCHAFFHAUSEN',
      cityLocalTime: DateTime(2026, 12, 26, 14, 0),
      moonPhase: 0.25,
    );
    expect(quarterInland.isCoastal, isFalse);
    expect(quarterInland.cycleKind, TideCycleKind.neap);
    expect(quarterInland.nextHighText, '--:--');
    expect(quarterInland.nextLowText, '--:--');
  });

  testWidgets('Quick Hero card flips between Solar and Lunar Tide faces', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const MoserOffGridApp());
    await tester.pumpAndSettle();

    final demoEn = find.text('Try Demo Mode');
    final demoJa = find.text('デモモードで試す');
    if (demoEn.evaluate().isNotEmpty) {
      await tester.tap(demoEn);
      await tester.pumpAndSettle();
    } else if (demoJa.evaluate().isNotEmpty) {
      await tester.tap(demoJa);
      await tester.pumpAndSettle();
    }

    expect(find.byKey(const ValueKey('hero-solar-face')), findsOneWidget);
    expect(find.byKey(const ValueKey('hero-tide-face')), findsNothing);

    await tester.tap(find.byKey(const Key('hero-solar-tide-flip-btn')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('hero-tide-face')), findsOneWidget);
    expect(find.byKey(const ValueKey('hero-solar-face')), findsNothing);
  });
}
