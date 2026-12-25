import 'package:timezone/timezone.dart' as tz;

enum MoserFumeTheme {
  blue('blue', 'Funky Blue'),
  green('green', 'Cosmic Green'),
  red('red', 'Fiery Red');

  const MoserFumeTheme(this.id, this.label);
  final String id;
  final String label;

  static MoserFumeTheme fromId(String? id) {
    return MoserFumeTheme.values.firstWhere(
      (t) => t.id == id,
      orElse: () => MoserFumeTheme.blue,
    );
  }

  MoserFumeTheme next() {
    final idx = (index + 1) % MoserFumeTheme.values.length;
    return MoserFumeTheme.values[idx];
  }
}

String formatClockTime(int hour, int minute, {required bool is24h}) {
  final mm = minute.toString().padLeft(2, '0');
  if (is24h) {
    return '${hour.toString().padLeft(2, '0')}:$mm';
  }
  final period = hour < 12 ? 'AM' : 'PM';
  final h12 = hour % 12 == 0 ? 12 : hour % 12;
  return '$h12:$mm $period';
}

class GmtCity {
  const GmtCity({required this.index, required this.name, required this.tzName});

  final int index;
  final String name;
  final String tzName;

  DateTime nowInCity({DateTime? baseUtc, int addMinutes = 0, bool dstEnabled = true}) {
    final utc = (baseUtc ?? DateTime.now().toUtc()).add(Duration(minutes: addMinutes));
    try {
      final loc = tz.getLocation(tzName);
      final dt = tz.TZDateTime.from(utc, loc);
      if (!dstEnabled && dt.timeZone.isDst) {
        return dt.subtract(const Duration(hours: 1));
      }
      return dt;
    } catch (_) {
      return utc.toLocal();
    }
  }

  /// Computes the minute-resolution watch alarm target for `+addMinutes` using
  /// nearest-minute rounding (rounds up +1 min when current seconds >= 30) so
  /// the actual `:00`-second ring time stays within ±30 seconds of `addMinutes`.
  DateTime quickTargetInCity({DateTime? baseUtc, required int addMinutes, bool dstEnabled = true}) {
    final base = nowInCity(baseUtc: baseUtc, dstEnabled: dstEnabled);
    final roundBump = base.second >= 30 ? 1 : 0;
    return nowInCity(baseUtc: baseUtc, addMinutes: addMinutes + roundBump, dstEnabled: dstEnabled);
  }

  String utcOffsetLabel({bool dstEnabled = true}) {
    try {
      final loc = tz.getLocation(tzName);
      final dt = tz.TZDateTime.now(loc);
      var off = dt.timeZoneOffset;
      if (!dstEnabled && dt.timeZone.isDst) {
        off -= const Duration(hours: 1);
      }
      final sign = off.isNegative ? '-' : '+';
      final abs = off.abs();
      final h = abs.inHours;
      final m = abs.inMinutes % 60;
      return m == 0 ? 'UTC$sign$h' : 'UTC$sign$h:${m.toString().padLeft(2, '0')}';
    } catch (_) {
      return 'UTC';
    }
  }
}

const List<GmtCity> kGmtCities = [
  GmtCity(index: 0, name: 'HAWAII', tzName: 'Pacific/Honolulu'),
  GmtCity(index: 1, name: 'ANCHORAGE', tzName: 'America/Anchorage'),
  GmtCity(index: 2, name: 'LOS ANGELES', tzName: 'America/Los_Angeles'),
  GmtCity(index: 3, name: 'DENVER', tzName: 'America/Denver'),
  GmtCity(index: 4, name: 'MEXICO CITY', tzName: 'America/Mexico_City'),
  GmtCity(index: 5, name: 'CHICAGO', tzName: 'America/Chicago'),
  GmtCity(index: 6, name: 'BOGOTA', tzName: 'America/Bogota'),
  GmtCity(index: 7, name: 'NEW YORK', tzName: 'America/New_York'),
  GmtCity(index: 8, name: 'TORONTO', tzName: 'America/Toronto'),
  GmtCity(index: 9, name: 'LA PAZ', tzName: 'America/La_Paz'),
  GmtCity(index: 10, name: 'SAO PAULO', tzName: 'America/Sao_Paulo'),
  GmtCity(index: 11, name: 'S. GEORGIA', tzName: 'Atlantic/South_Georgia'),
  GmtCity(index: 12, name: 'AZORES', tzName: 'Atlantic/Azores'),
  GmtCity(index: 13, name: 'LONDON', tzName: 'Europe/London'),
  GmtCity(index: 14, name: 'SCHAFFHAUSEN', tzName: 'Europe/Zurich'),
  GmtCity(index: 15, name: 'PARIS', tzName: 'Europe/Paris'),
  GmtCity(index: 16, name: 'BERLIN', tzName: 'Europe/Berlin'),
  GmtCity(index: 17, name: 'MILAN', tzName: 'Europe/Rome'),
  GmtCity(index: 18, name: 'MADRID', tzName: 'Europe/Madrid'),
  GmtCity(index: 19, name: 'CAIRO', tzName: 'Africa/Cairo'),
  GmtCity(index: 20, name: 'ISTANBUL', tzName: 'Europe/Istanbul'),
  GmtCity(index: 21, name: 'MOSCOW', tzName: 'Europe/Moscow'),
  GmtCity(index: 22, name: 'DUBAI', tzName: 'Asia/Dubai'),
  GmtCity(index: 23, name: 'KARACHI', tzName: 'Asia/Karachi'),
  GmtCity(index: 24, name: 'DELHI', tzName: 'Asia/Kolkata'),
  GmtCity(index: 25, name: 'DHAKA', tzName: 'Asia/Dhaka'),
  GmtCity(index: 26, name: 'BANGKOK', tzName: 'Asia/Bangkok'),
  GmtCity(index: 27, name: 'SINGAPORE', tzName: 'Asia/Singapore'),
  GmtCity(index: 28, name: 'HONG KONG', tzName: 'Asia/Hong_Kong'),
  GmtCity(index: 29, name: 'TAIPEI', tzName: 'Asia/Taipei'),
  GmtCity(index: 30, name: 'BEIJING', tzName: 'Asia/Shanghai'),
  GmtCity(index: 31, name: 'TOKYO', tzName: 'Asia/Tokyo'),
  GmtCity(index: 32, name: 'SEOUL', tzName: 'Asia/Seoul'),
  GmtCity(index: 33, name: 'SYDNEY', tzName: 'Australia/Sydney'),
  GmtCity(index: 34, name: 'NOUMEA', tzName: 'Pacific/Noumea'),
  GmtCity(index: 35, name: 'AUCKLAND', tzName: 'Pacific/Auckland'),
  GmtCity(index: 36, name: 'APIA', tzName: 'Pacific/Apia'),
];

final Map<int, GmtCity> kCityByIndex = {
  for (final c in kGmtCities) c.index: c,
};

/// Finds the Moser GMT city closest to the device's current timezone offset
/// (breaking ties with common timezone abbreviations when available).
GmtCity findClosestCityToDevice({
  Duration? offset,
  String? timeZoneName,
  DateTime? referenceUtc,
}) {
  final nowLocal = DateTime.now();
  final targetOffset = offset ?? nowLocal.timeZoneOffset;
  final tzHint = (timeZoneName ?? nowLocal.timeZoneName).toUpperCase();
  final utc = referenceUtc ?? nowLocal.toUtc();

  final exactMatches = <GmtCity>[];
  GmtCity closest = kGmtCities[31]; // fallback TOKYO
  var bestDiff = 1 << 30;

  for (final city in kGmtCities) {
    final cityOffset = city.nowInCity(baseUtc: utc).timeZoneOffset;
    final diff = (cityOffset.inMinutes - targetOffset.inMinutes).abs();
    if (diff == 0) {
      exactMatches.add(city);
    }
    if (diff < bestDiff) {
      bestDiff = diff;
      closest = city;
    }
  }

  if (exactMatches.isEmpty) return closest;
  if (exactMatches.length == 1) return exactMatches.first;

  // Prefer matching city when timezone abbreviation disambiguates same-offset cities
  const hintMap = <String, int>{
    'SGT': 27, // SINGAPORE
    'HKT': 28, // HONG KONG
    'JST': 31, // TOKYO
    'KST': 32, // SEOUL
    'GMT': 13, // LONDON
    'BST': 13, // LONDON
    'CET': 14, // SCHAFFHAUSEN
    'CEST': 14, // SCHAFFHAUSEN
    'EST': 7, // NEW YORK
    'EDT': 7, // NEW YORK
    'PST': 2, // LOS ANGELES
    'PDT': 2, // LOS ANGELES
    'AEST': 33, // SYDNEY
    'AEDT': 33, // SYDNEY
  };
  final preferredIdx = hintMap[tzHint];
  if (preferredIdx != null) {
    for (final city in exactMatches) {
      if (city.index == preferredIdx) return city;
    }
  }
  return exactMatches.first;
}

class AlarmItem {
  const AlarmItem({
    required this.slot,
    required this.indexByte,
    required this.hour,
    required this.minute,
    required this.repeatMask,
    required this.enabled,
  });

  final int slot; // 1 or 2
  final int indexByte; // raw watch index byte
  final int hour;
  final int minute;
  final int repeatMask; // Sun=bit0 .. Sat=bit6
  final bool enabled;

  String get formattedTime => formatClockTime(hour, minute, is24h: true);

  String formatTime({required bool is24h}) => formatClockTime(hour, minute, is24h: is24h);

  AlarmItem copyWith({
    int? hour,
    int? minute,
    int? repeatMask,
    bool? enabled,
  }) {
    return AlarmItem(
      slot: slot,
      indexByte: indexByte,
      hour: hour ?? this.hour,
      minute: minute ?? this.minute,
      repeatMask: repeatMask ?? this.repeatMask,
      enabled: enabled ?? this.enabled,
    );
  }
}

class WatchStatus {
  const WatchStatus({
    this.watchUtc,
    this.activeCity,
    this.homeCity,
    this.cities = const [],
    this.timeFormat24h,
    this.dstEnabled,
    this.rtcDriftSec,
  });

  final DateTime? watchUtc;
  final GmtCity? activeCity;
  final GmtCity? homeCity;
  final List<GmtCity> cities;
  final bool? timeFormat24h;
  final bool? dstEnabled;
  final int? rtcDriftSec;

  GmtCity? get effectiveCity => activeCity ?? homeCity;
}

class WatchDeviceInfo {
  const WatchDeviceInfo({
    this.manufacturer,
    this.model,
    this.serial,
    this.firmware,
    this.hardware,
    this.software,
  });

  final String? manufacturer;
  final String? model;
  final String? serial;
  final String? firmware;
  final String? hardware;
  final String? software;

  bool get isEmpty =>
      (manufacturer == null || manufacturer!.isEmpty) &&
      (model == null || model!.isEmpty) &&
      (serial == null || serial!.isEmpty) &&
      (firmware == null || firmware!.isEmpty) &&
      (hardware == null || hardware!.isEmpty) &&
      (software == null || software!.isEmpty);
}

class WatchTelemetrySample {
  const WatchTelemetrySample({
    required this.epochSec,
    this.rtcDriftSec,
    this.batteryPercent,
    this.isSyncEvent = false,
  });

  final int epochSec;
  final int? rtcDriftSec;
  final int? batteryPercent;
  final bool isSyncEvent;

  Map<String, dynamic> toJson() => {
        't': epochSec,
        if (rtcDriftSec != null) 'd': rtcDriftSec,
        if (batteryPercent != null) 'b': batteryPercent,
        if (isSyncEvent) 's': true,
      };

  static WatchTelemetrySample? fromJson(Map<String, dynamic> j) {
    final t = (j['t'] as num?)?.toInt();
    if (t == null || t <= 0) return null;
    return WatchTelemetrySample(
      epochSec: t,
      rtcDriftSec: (j['d'] as num?)?.toInt(),
      batteryPercent: (j['b'] as num?)?.toInt(),
      isSyncEvent: j['s'] == true,
    );
  }
}

class WatchTelemetrySummary {
  const WatchTelemetrySummary({
    required this.sampleCount,
    this.latestDriftSec,
    this.meanAbsDriftSec,
    this.dailyRateSecPerDay,
    this.latestBatteryPercent,
    this.estimatedDaysRemaining,
    required this.driftSeries,
    required this.batterySeries,
  });

  final int sampleCount;
  final int? latestDriftSec;
  final double? meanAbsDriftSec;
  final double? dailyRateSecPerDay;
  final int? latestBatteryPercent;
  final int? estimatedDaysRemaining;
  final List<int> driftSeries;
  final List<int> batterySeries;

  static WatchTelemetrySummary compute(List<WatchTelemetrySample> samples) {
    if (samples.isEmpty) {
      return const WatchTelemetrySummary(
        sampleCount: 0,
        driftSeries: [],
        batterySeries: [],
      );
    }
    final sorted = List<WatchTelemetrySample>.from(samples)
      ..sort((a, b) => a.epochSec.compareTo(b.epochSec));

    final driftSamples = sorted.where((s) => s.rtcDriftSec != null).toList();
    final naturalDrifts = driftSamples.where((s) => !s.isSyncEvent).toList();
    final batterySamples = sorted.where((s) => s.batteryPercent != null).toList();

    final latestDrift = driftSamples.isNotEmpty ? driftSamples.last.rtcDriftSec : null;
    final meanSource = naturalDrifts.isNotEmpty ? naturalDrifts : driftSamples;
    double? meanAbs;
    if (meanSource.isNotEmpty) {
      final sum = meanSource.fold<int>(0, (acc, s) => acc + s.rtcDriftSec!.abs());
      meanAbs = sum / meanSource.length;
    }

    // Daily rate (s/day) from natural consecutive drift samples separated by >= 6h
    // with no intervening syncRtc event.
    double? dailyRate;
    final rates = <double>[];
    for (var i = 1; i < sorted.length; i++) {
      final prev = sorted[i - 1];
      final cur = sorted[i];
      if (cur.isSyncEvent || prev.rtcDriftSec == null || cur.rtcDriftSec == null) continue;
      final dtSec = cur.epochSec - prev.epochSec;
      if (dtSec < 6 * 3600) continue;
      final deltaSec = cur.rtcDriftSec! - prev.rtcDriftSec!;
      rates.add(deltaSec / (dtSec / 86400.0));
    }
    if (rates.isNotEmpty) {
      dailyRate = rates.reduce((a, b) => a + b) / rates.length;
    }

    final latestBat = batterySamples.isNotEmpty ? batterySamples.last.batteryPercent : null;
    int? estDays;
    if (batterySamples.length >= 2 && latestBat != null && latestBat > 0) {
      final oldest = batterySamples.first;
      final newest = batterySamples.last;
      final spanDays = (newest.epochSec - oldest.epochSec) / 86400.0;
      final dropPct = oldest.batteryPercent! - newest.batteryPercent!;
      if (spanDays >= 1.0 && dropPct >= 1) {
        final pctPerDay = dropPct / spanDays;
        if (pctPerDay > 0) {
          estDays = (latestBat / pctPerDay).round().clamp(1, 999);
        }
      }
    }

    return WatchTelemetrySummary(
      sampleCount: sorted.length,
      latestDriftSec: latestDrift,
      meanAbsDriftSec: meanAbs,
      dailyRateSecPerDay: dailyRate,
      latestBatteryPercent: latestBat,
      estimatedDaysRemaining: estDays,
      driftSeries: driftSamples.map((s) => s.rtcDriftSec!).toList(),
      batterySeries: batterySamples.map((s) => s.batteryPercent!).toList(),
    );
  }
}

class TravelJournalEntry {
  const TravelJournalEntry({
    required this.id,
    required this.epochSec,
    required this.fromCityIndex,
    required this.toCityIndex,
    required this.distanceKm,
    this.note = '',
  });

  final String id;
  final int epochSec;
  final int fromCityIndex;
  final int toCityIndex;
  final int distanceKm;
  final String note;

  DateTime get dateTime => DateTime.fromMillisecondsSinceEpoch(epochSec * 1000);
  int get year => dateTime.year;

  TravelJournalEntry copyWith({String? note}) => TravelJournalEntry(
        id: id,
        epochSec: epochSec,
        fromCityIndex: fromCityIndex,
        toCityIndex: toCityIndex,
        distanceKm: distanceKm,
        note: note ?? this.note,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        't': epochSec,
        'from': fromCityIndex,
        'to': toCityIndex,
        'km': distanceKm,
        if (note.isNotEmpty) 'n': note,
      };

  static TravelJournalEntry? fromJson(Map<String, dynamic> j) {
    final id = j['id']?.toString();
    final t = (j['t'] as num?)?.toInt();
    final from = (j['from'] as num?)?.toInt();
    final to = (j['to'] as num?)?.toInt();
    final km = (j['km'] as num?)?.toInt() ?? 0;
    if (id == null || id.isEmpty || t == null || t <= 0 || from == null || to == null) {
      return null;
    }
    return TravelJournalEntry(
      id: id,
      epochSec: t,
      fromCityIndex: from,
      toCityIndex: to,
      distanceKm: km,
      note: (j['n']?.toString() ?? '').trim(),
    );
  }
}

class TravelJournalSummary {
  const TravelJournalSummary({
    required this.year,
    required this.entries,
    required this.uniqueCityIndices,
    required this.totalDistanceKm,
    this.mostVisitedCityIndex,
  });

  /// Null means "All Years".
  final int? year;
  final List<TravelJournalEntry> entries;
  final List<int> uniqueCityIndices;
  final int totalDistanceKm;
  final int? mostVisitedCityIndex;

  int get tripCount => entries.length;
  int get cityCount => uniqueCityIndices.length;

  static TravelJournalSummary compute(List<TravelJournalEntry> all, {int? year}) {
    final filtered = (year == null
            ? List<TravelJournalEntry>.from(all)
            : all.where((e) => e.year == year).toList())
      ..sort((a, b) => a.epochSec.compareTo(b.epochSec));

    final unique = <int>[];
    final counts = <int, int>{};
    var totalKm = 0;

    for (final e in filtered) {
      totalKm += e.distanceKm;
      if (!unique.contains(e.fromCityIndex)) unique.add(e.fromCityIndex);
      if (!unique.contains(e.toCityIndex)) unique.add(e.toCityIndex);
      counts[e.toCityIndex] = (counts[e.toCityIndex] ?? 0) + 1;
    }

    int? topCity;
    var topCount = 0;
    counts.forEach((cityIdx, c) {
      if (c > topCount) {
        topCount = c;
        topCity = cityIdx;
      }
    });

    return TravelJournalSummary(
      year: year,
      entries: filtered,
      uniqueCityIndices: unique,
      totalDistanceKm: totalKm,
      mostVisitedCityIndex: topCity,
    );
  }
}

enum NaturalCommandType {
  alarmIn,
  alarmSet,
  alarmDisable,
  setHomeCity,
  set24h,
  setDst,
  syncTime,
}

class NaturalCommand {
  const NaturalCommand({
    required this.type,
    this.slot = 2,
    this.minutes,
    this.hour,
    this.minute,
    this.repeatMask,
    this.cityIndex,
    this.enabled,
  });

  final NaturalCommandType type;
  final int slot;
  final int? minutes;
  final int? hour;
  final int? minute;
  final int? repeatMask;
  final int? cityIndex;
  final bool? enabled;
}
