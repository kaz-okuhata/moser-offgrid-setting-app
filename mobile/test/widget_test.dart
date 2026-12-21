import 'package:flutter_test/flutter_test.dart';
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

      // repeatMask == 0 must force enabled = 0 per Moser firmware rule
      final zeroMask = MoserProtocol.buildAlarmWritePayload(
        indexByte: 1,
        hour: 8,
        minute: 15,
        repeatMask: 0,
        enabled: true,
      );
      expect(zeroMask[4], 0);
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

  testWidgets('MoserOffGridApp renders minimalist Fumé UI cleanly', (tester) async {
    await tester.pumpWidget(const MoserOffGridApp());
    await tester.pumpAndSettle();

    expect(find.text('H. MOSER & CIE.'), findsOneWidget);
    expect(find.text('Streamliner Off-Grid'), findsOneWidget);
  });
}
