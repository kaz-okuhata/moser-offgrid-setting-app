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

  /// Parse 0x21 User Settings response (hardware-verified via live Calibre D10 dump):
  /// byte[8]=DST (0=OFF, 1=ON), byte[9]=24H (0=12H, 1=24H), byte[17]=activeCityIndex.
  static ({bool? timeFormat24h, bool? dstEnabled, GmtCity? activeCity}) parseSettingsResponse(
    List<int> raw,
  ) {
    if (raw.length < 10 || raw[0] != 0x21) {
      return (timeFormat24h: null, dstEnabled: null, activeCity: null);
    }
    final isDst = raw[8] != 0;
    final is24h = raw[9] != 0;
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

  /// Handshake notify status is the first byte (`aa` / `e1` / `f0`).
  static String handshakeStatusHex(List<int> bytes) =>
      bytes.isEmpty ? '' : toHex([bytes.first]);

  static const Map<String, int> _cityAliases = {
    'ハワイ': 0, 'ホノルル': 0, 'honolulu': 0,
    'アンカレッジ': 1,
    'ロサンゼルス': 2, 'ロス': 2, 'la': 2,
    'デンバー': 3,
    'メキシコシティ': 4, 'メキシコ': 4,
    'シカゴ': 5,
    'ボゴタ': 6,
    'ニューヨーク': 7, 'ny': 7, 'nyc': 7,
    'トロント': 8,
    'ラパス': 9,
    'サンパウロ': 10,
    'サウスジョージア': 11,
    'アゾレス': 12,
    'ロンドン': 13,
    'シャフハウゼン': 14, 'チューリッヒ': 14, 'チューリヒ': 14, 'スイス': 14, 'zurich': 14,
    'パリ': 15,
    'ベルリン': 16,
    'ミラノ': 17, 'ローマ': 17,
    'マドリード': 18, 'マドリッド': 18,
    'カイロ': 19,
    'イスタンブール': 20,
    'モスクワ': 21,
    'ドバイ': 22,
    'カラチ': 23,
    'デリー': 24, 'ニューデリー': 24,
    'ダッカ': 25,
    'バンコク': 26,
    'シンガポール': 27,
    '香港': 28, 'ホンコン': 28,
    '台北': 29, 'タイペイ': 29, '台湾': 29,
    '北京': 30, 'ペキン': 30, '上海': 30, 'shanghai': 30,
    '東京': 31, 'トウキョウ': 31, '日本': 31,
    'ソウル': 32, '韓国': 32,
    'シドニー': 33,
    'ヌメア': 34,
    'オークランド': 35,
    'アピア': 36,
  };

  static String _normalizeDigits(String input) {
    final buf = StringBuffer();
    for (final code in input.codeUnits) {
      if (code >= 0xFF10 && code <= 0xFF19) {
        buf.writeCharCode(code - 0xFF10 + 0x30);
      } else {
        buf.writeCharCode(code);
      }
    }
    return buf.toString();
  }

  static int? _matchCityIndex(String s) {
    final lower = s.toLowerCase();
    for (final c in kGmtCities) {
      if (lower.contains(c.name.toLowerCase())) return c.index;
    }
    for (final entry in _cityAliases.entries) {
      if (lower.contains(entry.key)) return entry.value;
    }
    return null;
  }

  /// Local offline natural language parser supporting JA / EN / FR / DE / IT / ES.
  /// Handles alarms (relative/absolute/disable/repeat), GMT home city, 24H/12H, Auto DST, and RTC sync.
  static NaturalCommand? parseNaturalLanguage(String input) {
    final s = _normalizeDigits(input.trim());
    if (s.isEmpty) return null;

    // 1. RTC Time Sync
    if (RegExp(
      r'(時刻同期|時刻を?合わせ|時間を?合わせ|時計を?合わせ|rtc\s*同期|sync\s*(?:the\s*)?(?:time|clock|rtc)|time\s*sync|synchronis|sincroniz)',
      caseSensitive: false,
    ).hasMatch(s)) {
      return const NaturalCommand(type: NaturalCommandType.syncTime);
    }

    // 2. 24H / 12H time format preference
    if (RegExp(r'(12\s*(?:時間|h|hr|hour))', caseSensitive: false).hasMatch(s)) {
      return const NaturalCommand(type: NaturalCommandType.set24h, enabled: false);
    }
    if (RegExp(r'(24\s*(?:時間|h|hr|hour))', caseSensitive: false).hasMatch(s)) {
      final turnOff = RegExp(
        r'(オフ|off|無効|disable|aus|spenta|apagar|解除)',
        caseSensitive: false,
      ).hasMatch(s);
      return NaturalCommand(type: NaturalCommandType.set24h, enabled: !turnOff);
    }

    // 3. Auto DST preference
    if (RegExp(r'(サマータイム|夏時間|\bdst\b|daylight\s*saving)', caseSensitive: false).hasMatch(s)) {
      final turnOff = RegExp(
        r'(オフ|off|無効|disable|aus|spenta|apagar|解除)',
        caseSensitive: false,
      ).hasMatch(s);
      return NaturalCommand(type: NaturalCommandType.setDst, enabled: !turnOff);
    }

    // 4. GMT Home City switch (only when city is mentioned and no alarm keyword)
    final hasAlarmWord = RegExp(
      r'(アラーム|alarm|alarme|sveglia|alarma|鳴ら|タイマー|timer|後|分|時間)',
      caseSensitive: false,
    ).hasMatch(s);
    final hasHomeIntent = RegExp(
      r'(ホーム|home|基準都市|都市|gmt|にして|に変更|へ変更|切替|切り替|set\s+.*(?:home|city)|switch\s+to)',
      caseSensitive: false,
    ).hasMatch(s);
    if (!hasAlarmWord && hasHomeIntent) {
      final cityIdx = _matchCityIndex(s);
      if (cityIdx != null) {
        return NaturalCommand(type: NaturalCommandType.setHomeCity, cityIndex: cityIdx);
      }
    }

    final slot = RegExp(
      r'(アラーム\s*1|alarm\s*1|alarme\s*1|sveglia\s*1|alarma\s*1)',
      caseSensitive: false,
    ).hasMatch(s)
        ? 1
        : 2;

    // 5. Alarm disable
    if (RegExp(
      r'(オフ|off|消し|止め|解除|disable|aus|spenta|apagar)',
      caseSensitive: false,
    ).hasMatch(s)) {
      return NaturalCommand(type: NaturalCommandType.alarmDisable, slot: slot);
    }

    // 6. Relative: "X時間半" / "X.5 hours"
    final hHalf = RegExp(
      r'(\d+)\s*時間\s*半',
      caseSensitive: false,
    ).firstMatch(s);
    if (hHalf != null) {
      final mins = int.parse(hHalf.group(1)!) * 60 + 30;
      return NaturalCommand(
        type: NaturalCommandType.alarmIn,
        slot: slot,
        minutes: mins.clamp(1, 1440),
      );
    }

    // 7. Relative: "X時間Y分" / "Xh Ym"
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

    // 8. Relative: "X時間" / "X hours"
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

    // 9. Absolute time: "7:30", "7時半", "20時35分", "午後7時", "7pm", "18h15"
    // Checked before bare "X分" so "20時35分" is never misread as "+35 minutes".
    final tm = RegExp(
      r'(\d{1,2})\s*(?:[:：時hH]\s*(\d{1,2}|半)?|\s*(am|pm)\b)',
      caseSensitive: false,
    ).firstMatch(s);
    if (tm != null) {
      var h = int.parse(tm.group(1)!);
      final minToken = tm.group(2);
      final m = minToken == '半'
          ? 30
          : (minToken != null ? int.parse(minToken) : 0).clamp(0, 59);
      final ampmToken = tm.group(3)?.toLowerCase();
      final isPm = ampmToken == 'pm' ||
          RegExp(r'(午後|夕方|夜|\bpm\b)', caseSensitive: false).hasMatch(s);
      final isAm = ampmToken == 'am' ||
          RegExp(r'(午前|朝|\bam\b)', caseSensitive: false).hasMatch(s);
      if (isPm && h >= 1 && h <= 11) {
        h += 12;
      } else if (isAm && h == 12) {
        h = 0;
      }
      int mask = everydayMask;
      if (RegExp(r'(1回だけ|一回だけ|1回のみ|ワンタイム|ワンターム|one[\s-]?time|\bonce\b)', caseSensitive: false)
          .hasMatch(s)) {
        mask = 0x00;
      } else if (RegExp(r'(平日|weekdays?|月[〜~\-]金)', caseSensitive: false).hasMatch(s)) {
        mask = weekdaysMask;
      } else if (RegExp(r'(週末|土日|weekends?)', caseSensitive: false).hasMatch(s)) {
        mask = weekendsMask;
      }
      return NaturalCommand(
        type: NaturalCommandType.alarmSet,
        slot: slot,
        hour: h.clamp(0, 23),
        minute: m,
        repeatMask: mask,
      );
    }

    // 10. Relative: "X分後" / "+Xm" / "in X min"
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

    // 11. Fallback: bare city name with no alarm context -> switch Home city
    if (!hasAlarmWord) {
      final cityIdx = _matchCityIndex(s);
      if (cityIdx != null) {
        return NaturalCommand(type: NaturalCommandType.setHomeCity, cityIndex: cityIdx);
      }
    }

    return null;
  }
}
