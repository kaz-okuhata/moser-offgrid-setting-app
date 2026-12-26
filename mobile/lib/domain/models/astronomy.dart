import 'dart:math' as math;

enum TideCycleKind {
  spring,
  moderate,
  neap,
}

enum SolarPhaseKind {
  blueMorning,
  goldenMorning,
  day,
  goldenEvening,
  blueEvening,
  night,
}

enum SeasonalConstellation {
  orion('ORION'),
  ursaMajor('URSA MAJOR'),
  cygnus('CYGNUS'),
  cassiopeia('CASSIOPEIA'),
  crux('CRUX'),
  scorpius('SCORPIUS');

  const SeasonalConstellation(this.label);
  final String label;
}

/// Offline horological astronomy engine (NOAA solar equation + synodic lunar cycle)
/// matching the iOS WidgetKit OffGridAstronomyInfo 1:1.
class AstronomyInfo {
  const AstronomyInfo({
    required this.sunriseText,
    required this.sunsetText,
    required this.sunriseMinutes,
    required this.sunsetMinutes,
    required this.currentMinutes,
    required this.moonAgeDays,
    required this.moonPhase,
    required this.constellation,
    required this.solarElevationDeg,
    required this.solarAzimuthDeg,
  });

  final String sunriseText;
  final String sunsetText;
  final double? sunriseMinutes;
  final double? sunsetMinutes;
  final double currentMinutes;
  final double moonAgeDays;
  final double moonPhase; // 0.0 = New, 0.5 = Full, 1.0 = New
  final SeasonalConstellation constellation;
  final double solarElevationDeg; // -90..+90 deg above horizon
  final double solarAzimuthDeg; // 0..360 deg (0=N, 90=E, 180=S, 270=W)

  String get solarCompassText {
    const dirs = [
      'N', 'NNE', 'NE', 'ENE',
      'E', 'ESE', 'SE', 'SSE',
      'S', 'SSW', 'SW', 'WSW',
      'W', 'WNW', 'NW', 'NNW',
    ];
    final norm = ((solarAzimuthDeg % 360.0) + 360.0) % 360.0;
    final idx = ((norm + 11.25) ~/ 22.5) % 16;
    return dirs[idx];
  }

  /// Concise Leica-style solar light coordinate string, e.g. `18° · 246° WSW`.
  String get solarPositionText =>
      '${solarElevationDeg.round()}° · ${solarAzimuthDeg.round()}° $solarCompassText';

  /// Lead minutes for a 15-minute pre-Golden-Hour watch alert (null if already in Golden Hour).
  int? get nextGoldenHourLeadMinutes {
    final wait = minutesUntilNextGoldenHour;
    if (wait == null || wait <= 0) return null;
    if (wait > 15) return wait - 15;
    return wait;
  }

  static const double _synodicMonth = 29.53058867;
  static const double _knownNewMoonEpochSec = 947182440.0; // 2000-01-06 18:14:00 UTC

  static const Map<String, ({double lat, double lon})> _cityCoords = {
    'HAWAII': (lat: 21.3069, lon: -157.8583),
    'ANCHORAGE': (lat: 61.2181, lon: -149.9003),
    'LOS ANGELES': (lat: 34.0522, lon: -118.2437),
    'DENVER': (lat: 39.7392, lon: -104.9903),
    'MEXICO CITY': (lat: 19.4326, lon: -99.1332),
    'CHICAGO': (lat: 41.8781, lon: -87.6298),
    'BOGOTA': (lat: 4.7110, lon: -74.0721),
    'NEW YORK': (lat: 40.7128, lon: -74.0060),
    'TORONTO': (lat: 43.6532, lon: -79.3832),
    'LA PAZ': (lat: -16.4897, lon: -68.1193),
    'SAO PAULO': (lat: -23.5505, lon: -46.6333),
    'S. GEORGIA': (lat: -54.2833, lon: -36.5000),
    'AZORES': (lat: 37.7412, lon: -25.6756),
    'LONDON': (lat: 51.5074, lon: -0.1278),
    'SCHAFFHAUSEN': (lat: 47.6959, lon: 8.6380),
    'PARIS': (lat: 48.8566, lon: 2.3522),
    'BERLIN': (lat: 52.5200, lon: 13.4050),
    'MILAN': (lat: 45.4642, lon: 9.1900),
    'MADRID': (lat: 40.4168, lon: -3.7038),
    'CAIRO': (lat: 30.0444, lon: 31.2357),
    'ISTANBUL': (lat: 41.0082, lon: 28.9784),
    'MOSCOW': (lat: 55.7558, lon: 37.6173),
    'DUBAI': (lat: 25.2048, lon: 55.2708),
    'KARACHI': (lat: 24.8607, lon: 67.0011),
    'DELHI': (lat: 28.6139, lon: 77.2090),
    'DHAKA': (lat: 23.8103, lon: 90.4125),
    'BANGKOK': (lat: 13.7563, lon: 100.5018),
    'SINGAPORE': (lat: 1.3521, lon: 103.8198),
    'HONG KONG': (lat: 22.3193, lon: 114.1694),
    'TAIPEI': (lat: 25.0330, lon: 121.5654),
    'BEIJING': (lat: 39.9042, lon: 116.4074),
    'TOKYO': (lat: 35.6762, lon: 139.6503),
    'SEOUL': (lat: 37.5665, lon: 126.9780),
    'SYDNEY': (lat: -33.8688, lon: 151.2093),
    'NOUMEA': (lat: -22.2758, lon: 166.4580),
    'AUCKLAND': (lat: -36.8485, lon: 174.7633),
    'APIA': (lat: -13.8333, lon: -171.7667),
  };

  bool get isDaytime {
    final rise = sunriseMinutes;
    final set = sunsetMinutes;
    if (rise == null || set == null) return true;
    return currentMinutes >= rise && currentMinutes <= set;
  }

  static const double goldenHourDurationMin = 45.0;
  static const double blueHourDurationMin = 25.0;

  SolarPhaseKind get solarPhase {
    final rise = sunriseMinutes;
    final set = sunsetMinutes;
    if (rise == null || set == null || set <= rise) {
      return SolarPhaseKind.day;
    }
    if (currentMinutes >= rise - blueHourDurationMin && currentMinutes < rise) {
      return SolarPhaseKind.blueMorning;
    }
    if (currentMinutes > set && currentMinutes <= set + blueHourDurationMin) {
      return SolarPhaseKind.blueEvening;
    }
    if (currentMinutes < rise || currentMinutes > set) {
      return SolarPhaseKind.night;
    }
    if (currentMinutes <= rise + goldenHourDurationMin) {
      return SolarPhaseKind.goldenMorning;
    }
    if (currentMinutes >= set - goldenHourDurationMin) {
      return SolarPhaseKind.goldenEvening;
    }
    return SolarPhaseKind.day;
  }

  /// Minutes until the next Golden Hour starts (returns 0 if currently in Golden Hour).
  int? get minutesUntilNextGoldenHour {
    final rise = sunriseMinutes;
    final set = sunsetMinutes;
    if (rise == null || set == null || set <= rise) return null;
    final phase = solarPhase;
    if (phase == SolarPhaseKind.goldenMorning || phase == SolarPhaseKind.goldenEvening) {
      return 0;
    }
    final eveningStart = set - goldenHourDurationMin;
    if (currentMinutes < rise) {
      return (rise - currentMinutes).round();
    }
    if (currentMinutes < eveningStart) {
      return (eveningStart - currentMinutes).round();
    }
    // After sunset: next golden hour is tomorrow's sunrise.
    return ((1440.0 - currentMinutes) + rise).round();
  }

  String? get blueMorningRangeText {
    final rise = sunriseMinutes;
    if (rise == null) return null;
    return '${_formatMinutes(rise - blueHourDurationMin)}–${_formatMinutes(rise)}';
  }

  String? get blueEveningRangeText {
    final set = sunsetMinutes;
    if (set == null) return null;
    return '${_formatMinutes(set)}–${_formatMinutes(set + blueHourDurationMin)}';
  }

  /// Fraction of the solar arc [0..1] occupied by morning golden hour.
  double get goldenMorningProgressEnd {
    final rise = sunriseMinutes;
    final set = sunsetMinutes;
    if (rise == null || set == null || set <= rise) return 0.0;
    return (goldenHourDurationMin / (set - rise)).clamp(0.0, 0.25);
  }

  /// Start fraction [0..1] of evening golden hour on the solar arc.
  double get goldenEveningProgressStart {
    final rise = sunriseMinutes;
    final set = sunsetMinutes;
    if (rise == null || set == null || set <= rise) return 1.0;
    return (1.0 - (goldenHourDurationMin / (set - rise))).clamp(0.75, 1.0);
  }

  String? get goldenMorningRangeText {
    final rise = sunriseMinutes;
    if (rise == null) return null;
    return '${_formatMinutes(rise)}–${_formatMinutes(rise + goldenHourDurationMin)}';
  }

  String? get goldenEveningRangeText {
    final set = sunsetMinutes;
    if (set == null) return null;
    return '${_formatMinutes(set - goldenHourDurationMin)}–${_formatMinutes(set)}';
  }

  double get solarProgress {
    final rise = sunriseMinutes;
    final set = sunsetMinutes;
    if (rise == null || set == null || set <= rise) return 0.5;
    return ((currentMinutes - rise) / (set - rise)).clamp(0.0, 1.0);
  }

  double get lunarNightProgress {
    final rise = sunriseMinutes;
    final set = sunsetMinutes;
    if (rise == null || set == null || set <= rise) return 0.5;
    final nightLen = (1440.0 - set) + rise;
    if (nightLen <= 0) return 0.5;
    final elapsed = currentMinutes >= set ? (currentMinutes - set) : ((1440.0 - set) + currentMinutes);
    return (elapsed / nightLen).clamp(0.0, 1.0);
  }

  String get moonLabel {
    var n = moonPhase % 1.0;
    if (n < 0) n += 1.0;
    if (n < 0.017 || n >= 0.983) return 'NEW MOON';
    if (n >= 0.483 && n <= 0.517) return 'FULL MOON';
    return 'MOON ${moonAgeDays.toStringAsFixed(1)}';
  }

  static AstronomyInfo compute({
    required String cityName,
    required DateTime cityLocalTime,
  }) {
    final coords = _cityCoords[cityName.toUpperCase()] ?? (lat: 35.6762, lon: 139.6503);

    // Moon age & phase (0..1)
    final epochSec = cityLocalTime.toUtc().millisecondsSinceEpoch / 1000.0;
    var age = ((epochSec - _knownNewMoonEpochSec) / 86400.0) % _synodicMonth;
    if (age < 0) age += _synodicMonth;
    final phase = age / _synodicMonth;

    // Day of year in active city
    final startOfYear = DateTime(cityLocalTime.year, 1, 1);
    final dayOfYear = DateTime(cityLocalTime.year, cityLocalTime.month, cityLocalTime.day)
            .difference(startOfYear)
            .inDays +
        1;
    final gamma = (2.0 * math.pi / 365.0) * (dayOfYear - 1.0);

    final eqtime = 229.18 *
        (0.000075 +
            0.001868 * math.cos(gamma) -
            0.032077 * math.sin(gamma) -
            0.014615 * math.cos(2 * gamma) -
            0.040849 * math.sin(2 * gamma));

    final decl = 0.006918 -
        0.399912 * math.cos(gamma) +
        0.070257 * math.sin(gamma) -
        0.006758 * math.cos(2 * gamma) +
        0.000907 * math.sin(2 * gamma) -
        0.002697 * math.cos(3 * gamma) +
        0.001480 * math.sin(3 * gamma);

    final latRad = coords.lat * math.pi / 180.0;
    const zenithRad = 90.833 * math.pi / 180.0;
    final cosHA = (math.cos(zenithRad) / (math.cos(latRad) * math.cos(decl))) -
        (math.tan(latRad) * math.tan(decl));

    final curMin = cityLocalTime.hour * 60.0 + cityLocalTime.minute;
    final tzOffsetMin = cityLocalTime.timeZoneOffset.inMinutes.toDouble();

    String sunriseStr = '--:--';
    String sunsetStr = '--:--';
    double? riseMin;
    double? setMin;

    if (cosHA >= -1.0 && cosHA <= 1.0) {
      final haDeg = math.acos(cosHA) * 180.0 / math.pi;
      var riseLocal = (720.0 - 4.0 * (coords.lon + haDeg) - eqtime + tzOffsetMin) % 1440.0;
      if (riseLocal < 0) riseLocal += 1440.0;
      var setLocal = (720.0 - 4.0 * (coords.lon - haDeg) - eqtime + tzOffsetMin) % 1440.0;
      if (setLocal < 0) setLocal += 1440.0;
      riseMin = riseLocal;
      setMin = setLocal;
      sunriseStr = _formatMinutes(riseLocal);
      sunsetStr = _formatMinutes(setLocal);
    }

    final constellation = _selectConstellation(
      lat: coords.lat,
      month: cityLocalTime.month,
    );

    // NOAA solar elevation & azimuth (0=N, 90=E, 180=S, 270=W) — 100% offline, zero GPS.
    var tstMin = (curMin + eqtime + 4.0 * coords.lon - tzOffsetMin) % 1440.0;
    if (tstMin < 0) tstMin += 1440.0;
    final haDegNow = (tstMin / 4.0) - 180.0;
    final haRadNow = haDegNow * math.pi / 180.0;
    final sinElev = (math.sin(latRad) * math.sin(decl) +
            math.cos(latRad) * math.cos(decl) * math.cos(haRadNow))
        .clamp(-1.0, 1.0);
    final elevRad = math.asin(sinElev);
    final elevDeg = elevRad * 180.0 / math.pi;

    double azDeg = 180.0;
    final cosDenom = math.cos(latRad) * math.cos(elevRad);
    if (cosDenom.abs() > 1e-6) {
      final cosAz = ((math.sin(decl) - math.sin(latRad) * sinElev) / cosDenom).clamp(-1.0, 1.0);
      final rawAz = math.acos(cosAz) * 180.0 / math.pi;
      azDeg = haDegNow > 0 ? (360.0 - rawAz) % 360.0 : rawAz % 360.0;
    }

    return AstronomyInfo(
      sunriseText: sunriseStr,
      sunsetText: sunsetStr,
      sunriseMinutes: riseMin,
      sunsetMinutes: setMin,
      currentMinutes: curMin,
      moonAgeDays: age,
      moonPhase: phase,
      constellation: constellation,
      solarElevationDeg: elevDeg,
      solarAzimuthDeg: azDeg,
    );
  }

  static SeasonalConstellation _selectConstellation({
    required double lat,
    required int month,
  }) {
    if (lat < 0) {
      return (month >= 6 && month <= 11)
          ? SeasonalConstellation.scorpius
          : SeasonalConstellation.crux;
    }
    if (month == 12 || month <= 2) return SeasonalConstellation.orion;
    if (month <= 5) return SeasonalConstellation.ursaMajor;
    if (month <= 8) return SeasonalConstellation.cygnus;
    return SeasonalConstellation.cassiopeia;
  }

  static String _formatMinutes(double rawMinutes) {
    var total = rawMinutes.round() % 1440;
    if (total < 0) total += 1440;
    final h = total ~/ 60;
    final m = total % 60;
    return '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}';
  }

  static ({double lat, double lon})? coordinatesForCity(String cityName) =>
      _cityCoords[cityName.toUpperCase()];

  /// Great-circle (Haversine) distance in kilometers between two Moser cities.
  static int distanceKmBetweenCities(String fromCityName, String toCityName) {
    final a = coordinatesForCity(fromCityName);
    final b = coordinatesForCity(toCityName);
    if (a == null || b == null) return 0;
    if (a.lat == b.lat && a.lon == b.lon) return 0;
    const earthRadiusKm = 6371.0;
    final dLat = (b.lat - a.lat) * math.pi / 180.0;
    final dLon = (b.lon - a.lon) * math.pi / 180.0;
    final lat1 = a.lat * math.pi / 180.0;
    final lat2 = b.lat * math.pi / 180.0;
    final h = math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(lat1) * math.cos(lat2) * math.sin(dLon / 2) * math.sin(dLon / 2);
    final c = 2 * math.atan2(math.sqrt(h), math.sqrt((1.0 - h).clamp(0.0, 1.0)));
    return (earthRadiusKm * c).round();
  }

  /// Formats a kilometer distance into `5,310 km` or `3,300 mi`.
  static String formatDistance(int km, {required bool useMiles}) {
    final value = useMiles ? (km * 0.621371).round() : km;
    final digits = value.toString();
    final buf = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) buf.write(',');
      buf.write(digits[i]);
    }
    return useMiles ? '${buf.toString()} mi' : '${buf.toString()} km';
  }
}

/// Offline 24-hour multi-city business-hours overlap ("Sweet Spot") analyzer.
/// Evaluates 96 slots (15-minute steps from 0 to +24h) across all registered cities.
class WorldTimeSweetSpot {
  const WorldTimeSweetSpot({
    required this.slotMatches,
    required this.totalCities,
    required this.maxMatches,
    required this.bestStartOffsetMin,
    required this.bestEndOffsetMin,
  });

  static const int slotMinutes = 15;
  static const int totalSlots = 96; // 24 hours * 4 slots/hour

  /// Number of cities in business hours (09:00–18:00) for each 15-min slot [0..95].
  final List<int> slotMatches;
  final int totalCities;
  final int maxMatches;
  final int? bestStartOffsetMin;
  final int? bestEndOffsetMin;

  bool get hasOverlap => maxMatches >= 2 && bestStartOffsetMin != null && bestEndOffsetMin != null;
  bool get isAllCitiesOverlap => totalCities >= 2 && maxMatches == totalCities;

  /// Pure computation from each city's current local [DateTime].
  static WorldTimeSweetSpot compute(List<DateTime> cityLocalTimesNow) {
    final total = cityLocalTimesNow.length;
    if (total == 0) {
      return const WorldTimeSweetSpot(
        slotMatches: [],
        totalCities: 0,
        maxMatches: 0,
        bestStartOffsetMin: null,
        bestEndOffsetMin: null,
      );
    }

    final baseMinutes = cityLocalTimesNow.map((dt) => dt.hour * 60 + dt.minute).toList();
    final counts = List<int>.filled(totalSlots, 0);
    var maxCount = 0;

    for (var i = 0; i < totalSlots; i++) {
      final addMin = i * slotMinutes;
      var inBiz = 0;
      for (final m0 in baseMinutes) {
        final m = (m0 + addMin) % 1440;
        if (m >= 9 * 60 && m < 18 * 60) {
          inBiz++;
        }
      }
      counts[i] = inBiz;
      if (inBiz > maxCount) maxCount = inBiz;
    }

    if (maxCount < 2) {
      return WorldTimeSweetSpot(
        slotMatches: counts,
        totalCities: total,
        maxMatches: maxCount,
        bestStartOffsetMin: null,
        bestEndOffsetMin: null,
      );
    }

    // Find the earliest longest contiguous run achieving `maxCount`.
    int? bestStart;
    var bestLen = 0;
    int? curStart;
    var curLen = 0;
    for (var i = 0; i < totalSlots; i++) {
      if (counts[i] == maxCount) {
        curStart ??= i;
        curLen++;
        if (curLen > bestLen) {
          bestLen = curLen;
          bestStart = curStart;
        }
      } else {
        curStart = null;
        curLen = 0;
      }
    }

    return WorldTimeSweetSpot(
      slotMatches: counts,
      totalCities: total,
      maxMatches: maxCount,
      bestStartOffsetMin: bestStart == null ? null : bestStart * slotMinutes,
      bestEndOffsetMin: bestStart == null ? null : (bestStart + bestLen) * slotMinutes,
    );
  }
}

/// Offline astronomical lunar tide model (M2 principal lunar + S2 principal solar harmonics)
/// using each coastal city's reference lunitidal interval. Zero GPS, zero network.
class TideInfo {
  const TideInfo({
    required this.isCoastal,
    required this.cycleKind,
    required this.normalizedLevel,
    required this.isRising,
    required this.nextHighText,
    required this.nextLowText,
    required this.curve24h,
    required this.currentDayProgress,
    required this.moonPhase,
    required this.tidalForcePercent,
  });

  final bool isCoastal;
  final TideCycleKind cycleKind;
  final double normalizedLevel; // 0.0 (low) .. 1.0 (high)
  final bool isRising;
  final String nextHighText;
  final String nextLowText;
  final List<double> curve24h; // 49 samples across 00:00..24:00 local time (0..1)
  final double currentDayProgress; // 0.0..1.0 within local day
  final double moonPhase;
  final int tidalForcePercent; // 45..100% relative lunar-solar gravitational pull

  // Reference lunitidal interval (hours after lunar transit) for coastal Moser cities.
  // Cities absent from this map are treated as inland (displaying lunar tidal force only).
  static const Map<String, double> _coastalLunitidalHours = {
    'HAWAII': 3.7,
    'ANCHORAGE': 5.8,
    'LOS ANGELES': 9.4,
    'NEW YORK': 8.2,
    'SAO PAULO': 2.9, // Santos coast
    'S. GEORGIA': 7.5,
    'AZORES': 1.2,
    'LONDON': 1.9, // Thames estuary
    'CAIRO': 9.6, // Mediterranean coast
    'ISTANBUL': 3.2,
    'DUBAI': 11.4,
    'KARACHI': 10.6,
    'DHAKA': 4.8,
    'BANGKOK': 5.1,
    'SINGAPORE': 10.4,
    'HONG KONG': 9.2,
    'TAIPEI': 10.8,
    'TOKYO': 5.3, // Tokyo Bay
    'SEOUL': 4.6, // Incheon
    'SYDNEY': 8.5,
    'NOUMEA': 8.2,
    'AUCKLAND': 7.1,
    'APIA': 6.4,
  };

  static const double _m2PeriodHours = 12.4206012;
  static const double _s2PeriodHours = 12.0;
  static const double _refEpochSec = 947182440.0; // 2000-01-06 18:14:00 UTC (New Moon)

  static TideInfo compute({
    required String cityName,
    required DateTime cityLocalTime,
    required double moonPhase,
  }) {
    final key = cityName.toUpperCase();
    final lunitidal = _coastalLunitidalHours[key];
    final isCoastal = lunitidal != null;
    final phaseShiftHr = lunitidal ?? 0.0;

    // Spring / Moderate / Neap classification from lunar phase (0=New, 0.5=Full)
    final p = ((moonPhase % 1.0) + 1.0) % 1.0;
    final distSyzygy = math.min(
      math.min(p, 1.0 - p),
      (p - 0.5).abs(),
    ); // 0.0 at New/Full, 0.25 at Quarters
    final TideCycleKind cycle;
    if (distSyzygy <= 0.085) {
      cycle = TideCycleKind.spring;
    } else if (distSyzygy >= 0.165) {
      cycle = TideCycleKind.neap;
    } else {
      cycle = TideCycleKind.moderate;
    }

    // Relative gravitational pull index: 100% at syzygy (Spring), ~48% at quadrature (Neap)
    final forceNorm = (math.cos(distSyzygy * 4.0 * math.pi) + 1.0) * 0.5;
    final forcePct = (48 + forceNorm * 52).round().clamp(45, 100);

    // Dual harmonic tide height evaluator (M2 weight 0.72 + S2 weight 0.28)
    double evalRaw(double epochSec) {
      final hrs = (epochSec - _refEpochSec) / 3600.0 - phaseShiftHr;
      final m2 = math.cos(2.0 * math.pi * hrs / _m2PeriodHours);
      final s2 = math.cos(2.0 * math.pi * hrs / _s2PeriodHours);
      return 0.72 * m2 + 0.28 * s2;
    }

    final nowEpoch = cityLocalTime.toUtc().millisecondsSinceEpoch / 1000.0;
    final curMin = cityLocalTime.hour * 60.0 + cityLocalTime.minute;
    final midnightEpoch = nowEpoch - curMin * 60.0;

    // 49 samples across local day 00:00..24:00 (every 30 min)
    const sampleCount = 49;
    final rawSamples = List<double>.generate(
      sampleCount,
      (i) => evalRaw(midnightEpoch + i * 1800.0),
    );
    final curve = rawSamples.map((v) => ((v + 1.0) * 0.5).clamp(0.0, 1.0)).toList();

    final nowRaw = evalRaw(nowEpoch);
    final soonRaw = evalRaw(nowEpoch + 600.0);
    final isRising = soonRaw >= nowRaw;
    final normLevel = ((nowRaw + 1.0) * 0.5).clamp(0.0, 1.0);

    // Find next local maximum (High Tide) and local minimum (Low Tide) over next 14h (5-min steps)
    String nextHigh = '--:--';
    String nextLow = '--:--';
    if (isCoastal) {
      double prev = evalRaw(nowEpoch - 300.0);
      double curr = nowRaw;
      for (var step = 1; step <= 168; step++) {
        final tSec = nowEpoch + step * 300.0;
        final next = evalRaw(tSec);
        if (nextHigh == '--:--' && curr >= prev && curr > next) {
          final dt = cityLocalTime.add(Duration(minutes: (step - 1) * 5));
          nextHigh = '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
        }
        if (nextLow == '--:--' && curr <= prev && curr < next) {
          final dt = cityLocalTime.add(Duration(minutes: (step - 1) * 5));
          nextLow = '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
        }
        if (nextHigh != '--:--' && nextLow != '--:--') break;
        prev = curr;
        curr = next;
      }
    }

    return TideInfo(
      isCoastal: isCoastal,
      cycleKind: cycle,
      normalizedLevel: normLevel,
      isRising: isRising,
      nextHighText: nextHigh,
      nextLowText: nextLow,
      curve24h: curve,
      currentDayProgress: (curMin / 1440.0).clamp(0.0, 1.0),
      moonPhase: moonPhase,
      tidalForcePercent: forcePct,
    );
  }
}
