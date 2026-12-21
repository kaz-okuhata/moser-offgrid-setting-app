import 'dart:typed_data';

import 'watch_models.dart';

/// Pure-Dart encoder/decoder for H. Moser & Cie. Off-Grid (Calibre D10 / Sequent) BLE GATT protocol.
class MoserProtocol {
  static const String serviceUuid = '9b898526-b17d-4048-96d8-a84da9733dd1';
  static const String rtcCharUuid = '9b898526-b17d-4048-96d8-a1fd40bcecd5';
  static const String cityCharUuid = '9b898526-b17d-4048-96d8-a1fd40bcecd8';
  static const String alarmCharUuid = '9b898526-b17d-4048-96d8-a1fd40bcecd9';
  static const String handshakeCharUuid = '9b898526-b17d-4048-96d8-a1fd40bcecda';
  static const String infoCharUuid = '9b898526-b17d-4048-96d8-a1fd40bcecdd';
  static const String batteryServiceUuid = '0000180f-0000-1000-8000-00805f9b34fb';
  static const String batteryCharUuid = '00002a19-0000-1000-8000-00805f9b34fb';
  static const String deviceInfoServiceUuid = '0000180a-0000-1000-8000-00805f9b34fb';
  static const String manufacturerCharUuid = '00002a29-0000-1000-8000-00805f9b34fb';
  static const String modelCharUuid = '00002a24-0000-1000-8000-00805f9b34fb';
  static const String serialCharUuid = '00002a25-0000-1000-8000-00805f9b34fb';
  static const String firmwareCharUuid = '00002a26-0000-1000-8000-00805f9b34fb';
  static const String hardwareCharUuid = '00002a27-0000-1000-8000-00805f9b34fb';
  static const String softwareCharUuid = '00002a28-0000-1000-8000-00805f9b34fb';

  static const int everydayMask = 0x7F;
  static const int weekdaysMask = 0x3E;
  static const int weekendsMask = 0x41;

  /// Single-day weekday bitmask (Sun=bit0 .. Sat=bit6) for one-shot quick alarms.
  static int weekdayMaskForDateTime(DateTime localDt) => 1 << (localDt.weekday % 7);

  /// Build 5-byte handshake payload: [0xBD, u32_be(m1_user_id)] (0 => 0xFFFFFFFE guest).
  static Uint8List buildHandshakePayload(int userId) {
    final data = ByteData(5);
    data.setUint8(0, 0xBD);
    if (userId <= 0) {
      data.setUint32(1, 0xFFFFFFFE, Endian.big);
    } else {
      data.setUint32(1, userId, Endian.big);
    }
    return data.buffer.asUint8List();
  }

  /// Parse 12-byte alarm read response (2 x 6 bytes).
  static List<AlarmItem> parseAlarmsResponse(List<int> raw) {
    final alarms = <AlarmItem>[];
    for (var i = 0; i + 5 <= raw.length; i += 6) {
      alarms.add(
        AlarmItem(
          slot: alarms.length + 1,
          indexByte: raw[i],
          hour: raw[i + 1].clamp(0, 23),
          minute: raw[i + 2].clamp(0, 59),
          repeatMask: raw[i + 3] & 0x7F,
          enabled: raw[i + 4] != 0,
        ),
      );
    }
    return alarms;
  }

  /// Build 5-byte alarm write payload: [index, hour, minute, repeat_mask, enabled].
  /// Hardware-verified: mask=0x00 with enabled=1 is accepted (0xAA) and rings as a non-repeating alarm.
  static Uint8List buildAlarmWritePayload({
    required int indexByte,
    required int hour,
    required int minute,
    required int repeatMask,
    required bool enabled,
  }) {
    final mask = repeatMask & 0x7F;
    return Uint8List.fromList([
      indexByte & 0xFF,
      hour.clamp(0, 23),
      minute.clamp(0, 59),
      mask,
      enabled ? 1 : 0,
    ]);
  }

  /// Build 11-byte GMT cities write payload: [0x15, unix_ts(4B BE), c0..c5].
  static Uint8List buildCitiesWritePayload(List<int> cityIndices, {DateTime? nowUtc}) {
    final cleaned = <int>[];
    for (final idx in cityIndices) {
      if (kCityByIndex.containsKey(idx) && !cleaned.contains(idx)) {
        cleaned.add(idx);
      }
      if (cleaned.length == 6) break;
    }
    while (cleaned.length < 6) {
      cleaned.add(0xFF);
    }
    final data = ByteData(11);
    data.setUint8(0, 0x15);
    final ts = ((nowUtc ?? DateTime.now().toUtc()).millisecondsSinceEpoch ~/ 1000);
    data.setUint32(1, ts, Endian.big);
    for (var i = 0; i < 6; i++) {
      data.setUint8(5 + i, cleaned[i]);
    }
    return data.buffer.asUint8List();
  }

  /// Parse GMT cities response: [0x15, ts(4B), c0..c5].
  static List<GmtCity> parseCitiesResponse(List<int> raw) {
    if (raw.length < 6 || raw[0] != 0x15) return const [];
    final cities = <GmtCity>[];
    final end = raw.length < 11 ? raw.length : 11;
    for (var i = 5; i < end; i++) {
      final city = kCityByIndex[raw[i]];
      if (city != null) cities.add(city);
    }
    return cities;
  }

  /// Parse 0x20 Watch Status response: bytes[2..7] = [y-2000, m, d, H, M, S] UTC.
  static DateTime? parseRtcResponse(List<int> raw) {
    if (raw.length < 8 || raw[0] != 0x20) return null;
    try {
      return DateTime.utc(2000 + raw[2], raw[3], raw[4], raw[5], raw[6], raw[7]);
    } catch (_) {
      return null;
    }
  }

  /// Parse 0x21 User Settings response: byte[8]=24H, byte[9]=DST, byte[17]=activeCityIndex.
  static ({bool? timeFormat24h, bool? dstEnabled, GmtCity? activeCity}) parseSettingsResponse(
    List<int> raw,
  ) {
    if (raw.length < 10 || raw[0] != 0x21) {
      return (timeFormat24h: null, dstEnabled: null, activeCity: null);
    }
    final is24h = raw[8] != 0;
    final isDst = raw[9] != 0;
    final activeCity = raw.length >= 18 ? kCityByIndex[raw[17]] : null;
    return (timeFormat24h: is24h, dstEnabled: isDst, activeCity: activeCity);
  }

  /// Build 6-byte RTC sync payload: [y-2000, m, d, utcH, utcM, utcS].
  static Uint8List buildRtcSyncPayload(DateTime utc) {
    final u = utc.toUtc();
    return Uint8List.fromList([
      (u.year - 2000) & 0xFF,
      u.month,
      u.day,
      u.hour,
      u.minute,
      u.second,
    ]);
  }

  /// Build 2-byte preference payload: 24H ([0x24, 0/1]) or Auto DST ([0x25, 0/1]).
  static Uint8List buildPrefPayload({required bool is24hPref, required bool enabled}) {
    return Uint8List.fromList([is24hPref ? 0x24 : 0x25, enabled ? 1 : 0]);
  }

  /// Format bytes to lowercase hex string (e.g. "aa", "e1").
  static String toHex(List<int> bytes) =>
      bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();

  /// Local offline natural language parser supporting JA / EN / FR / DE / IT / ES.
  static NaturalCommand? parseNaturalLanguage(String input) {
    final s = input.trim();
    if (s.isEmpty) return null;
    final slot = RegExp(
      r'(アラーム\s*1|alarm\s*1|alarme\s*1|sveglia\s*1|alarma\s*1)',
      caseSensitive: false,
    ).hasMatch(s)
        ? 1
        : 2;

    if (RegExp(
      r'(オフ|off|消し|止め|解除|disable|aus|spenta|apagar)',
      caseSensitive: false,
    ).hasMatch(s)) {
      return NaturalCommand(type: NaturalCommandType.alarmDisable, slot: slot);
    }

    final hm = RegExp(
      r'(\d+)\s*(?:時間|h|hr|hour|heure|stunde|ora|hora)s?\s*(\d+)\s*(?:分|m|min)',
      caseSensitive: false,
    ).firstMatch(s);
    if (hm != null) {
      final mins = int.parse(hm.group(1)!) * 60 + int.parse(hm.group(2)!);
      return NaturalCommand(
        type: NaturalCommandType.alarmIn,
        slot: slot,
        minutes: mins.clamp(1, 1440),
      );
    }

    final hr = RegExp(
      r'(\d+)\s*(?:時間後|時間|h|hr|hours?|heures?|stunden?|ore|horas?)\b',
      caseSensitive: false,
    ).firstMatch(s);
    if (hr != null) {
      return NaturalCommand(
        type: NaturalCommandType.alarmIn,
        slot: slot,
        minutes: (int.parse(hr.group(1)!) * 60).clamp(1, 1440),
      );
    }

    final mn = RegExp(
      r'\+?(\d+)\s*(?:分後|分|m|min|mins|minutes?|minuten?|minuti|minutos?)',
      caseSensitive: false,
    ).firstMatch(s);
    if (mn != null) {
      return NaturalCommand(
        type: NaturalCommandType.alarmIn,
        slot: slot,
        minutes: int.parse(mn.group(1)!).clamp(1, 1440),
      );
    }

    final tm = RegExp(r'(\d{1,2})\s*[:：時hH]\s*(\d{1,2})?').firstMatch(s);
    if (tm != null) {
      final h = int.parse(tm.group(1)!).clamp(0, 23);
      final m = (tm.group(2) != null ? int.parse(tm.group(2)!) : 0).clamp(0, 59);
      return NaturalCommand(
        type: NaturalCommandType.alarmSet,
        slot: slot,
        hour: h,
        minute: m,
      );
    }

    return null;
  }
}
