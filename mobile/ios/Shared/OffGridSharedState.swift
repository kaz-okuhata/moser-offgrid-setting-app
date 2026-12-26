import Foundation
import SwiftUI

public enum OffGridAppGroup {
  public static var suiteName: String {
    if let configured = Bundle.main.object(forInfoDictionaryKey: "OffGridAppGroupID") as? String,
       !configured.isEmpty,
       !configured.contains("$(") {
      return configured
    }
    return "group.com.offgridplus.app"
  }

  public static var userDefaults: UserDefaults? {
    UserDefaults(suiteName: suiteName)
  }

  public static var sharedSnapshotFileURL: URL? {
    FileManager.default
      .containerURL(forSecurityApplicationGroupIdentifier: suiteName)?
      .appendingPathComponent("Library/Application Support/offgrid_widget_snapshot_v1.json")
  }

  public static var legacyCachedSnapshotFileURL: URL? {
    FileManager.default
      .containerURL(forSecurityApplicationGroupIdentifier: suiteName)?
      .appendingPathComponent("Library/Caches/offgrid_widget_snapshot_v1.json")
  }

  public static let snapshotKey = "offgrid_widget_snapshot_v1"
}

public struct OffGridFumePalette {
  public let id: String
  public let accent: Color
  public let accent2: Color
  public let dial0: Color
  public let dial1: Color
  public let dial2: Color

  public static let bg = Color(hex: 0x07090F)
  public static let card = Color(hex: 0x101623)
  public static let card2 = Color(hex: 0x172033)
  public static let text = Color(hex: 0xF3F6FB)
  public static let muted = Color(hex: 0x9AA7BD)

  public static func forTheme(_ id: String) -> OffGridFumePalette {
    switch id.lowercased() {
    case "green":
      return OffGridFumePalette(
        id: "green",
        accent: Color(hex: 0x34D399),
        accent2: Color(hex: 0x10B981),
        dial0: Color(hex: 0x46E6AE),
        dial1: Color(hex: 0x0E5A43),
        dial2: Color(hex: 0x06251C)
      )
    case "red", "burgundy":
      return OffGridFumePalette(
        id: "red",
        accent: Color(hex: 0xFB7185),
        accent2: Color(hex: 0xE11D48),
        dial0: Color(hex: 0xFF7A90),
        dial1: Color(hex: 0x83182B),
        dial2: Color(hex: 0x2D0711)
      )
    default:
      return OffGridFumePalette(
        id: "blue",
        accent: Color(hex: 0x38BDF8),
        accent2: Color(hex: 0x3B82F6),
        dial0: Color(hex: 0x42C8FF),
        dial1: Color(hex: 0x0D4D70),
        dial2: Color(hex: 0x061E2F)
      )
    }
  }
}

public extension Color {
  init(hex: UInt32, alpha: Double = 1.0) {
    let r = Double((hex >> 16) & 0xFF) / 255.0
    let g = Double((hex >> 8) & 0xFF) / 255.0
    let b = Double(hex & 0xFF) / 255.0
    self.init(.sRGB, red: r, green: g, blue: b, opacity: alpha)
  }
}

public struct OffGridCityItem: Codable, Equatable, Hashable {
  public var name: String
  public var tzName: String
  public var offsetLabel: String

  public init(name: String, tzName: String, offsetLabel: String) {
    self.name = name
    self.tzName = tzName
    self.offsetLabel = offsetLabel
  }

  public var timeZone: TimeZone {
    TimeZone(identifier: tzName) ?? .current
  }

  public func formattedTime(at date: Date) -> String {
    let fmt = DateFormatter()
    fmt.calendar = Calendar(identifier: .gregorian)
    fmt.timeZone = timeZone
    fmt.dateFormat = "HH:mm"
    return fmt.string(from: date)
  }

  public func isDaytime(at date: Date) -> Bool {
    var cal = Calendar(identifier: .gregorian)
    cal.timeZone = timeZone
    let hour = cal.component(.hour, from: date)
    return hour >= 6 && hour < 18
  }
}

public struct OffGridSharedSnapshot: Codable, Equatable {
  public var theme: String
  public var activeCityName: String
  public var activeCityTz: String
  public var activeCityOffset: String
  public var nextAlarmLabel: String
  public var nextAlarmTime: String
  public var nextAlarmEnabled: Bool
  public var quickOnceTargetEpoch: Double?
  public var quickOnceLabel: String?
  public var batteryPercent: Int?
  public var isConnected: Bool
  public var isDemoMode: Bool
  public var aiConfigured: Bool
  public var updatedAt: Double

  public static let placeholder = OffGridSharedSnapshot(
    theme: "blue",
    activeCityName: "TOKYO",
    activeCityTz: "Asia/Tokyo",
    activeCityOffset: "UTC+9",
    nextAlarmLabel: "QUICK ALARM 2",
    nextAlarmTime: "--:--",
    nextAlarmEnabled: false,
    quickOnceTargetEpoch: nil,
    quickOnceLabel: nil,
    batteryPercent: 88,
    isConnected: true,
    isDemoMode: false,
    aiConfigured: false,
    updatedAt: Date().timeIntervalSince1970
  )

  public var palette: OffGridFumePalette {
    OffGridFumePalette.forTheme(theme)
  }

  public var timeZone: TimeZone {
    TimeZone(identifier: activeCityTz) ?? .current
  }

  public var activeQuickOnceTargetDate: Date? {
    guard let epoch = quickOnceTargetEpoch else { return nil }
    let target = Date(timeIntervalSince1970: epoch)
    return target > Date() ? target : nil
  }

  /// Compares only fields visually rendered by OffGridHomeWidget so hidden alarm
  /// updates never trigger redundant WidgetKit timeline reloads.
  public func widgetVisibleEquals(_ other: OffGridSharedSnapshot) -> Bool {
    theme == other.theme
      && activeCityName == other.activeCityName
      && activeCityTz == other.activeCityTz
      && activeCityOffset == other.activeCityOffset
      && batteryPercent == other.batteryPercent
      && isConnected == other.isConnected
      && isDemoMode == other.isDemoMode
      && aiConfigured == other.aiConfigured
  }

  public static func nextThemeId(after current: String) -> String {
    switch current.lowercased() {
    case "blue":
      return "green"
    case "green":
      return "red"
    default:
      return "blue"
    }
  }

  public static func loadIfPresent() -> OffGridSharedSnapshot? {
    var candidates: [OffGridSharedSnapshot] = []
    if let fileURL = OffGridAppGroup.sharedSnapshotFileURL,
       let data = try? Data(contentsOf: fileURL),
       let decoded = try? JSONDecoder().decode(OffGridSharedSnapshot.self, from: data) {
      candidates.append(decoded)
    }
    if let defaults = OffGridAppGroup.userDefaults,
       let data = defaults.data(forKey: OffGridAppGroup.snapshotKey),
       let decoded = try? JSONDecoder().decode(OffGridSharedSnapshot.self, from: data) {
      candidates.append(decoded)
    }
    if let legacyURL = OffGridAppGroup.legacyCachedSnapshotFileURL,
       let data = try? Data(contentsOf: legacyURL),
       let decoded = try? JSONDecoder().decode(OffGridSharedSnapshot.self, from: data) {
      candidates.append(decoded)
    }
    return candidates.max(by: { $0.updatedAt < $1.updatedAt })
  }

  public static func load() -> OffGridSharedSnapshot {
    loadIfPresent() ?? .placeholder
  }

  public func save() {
    guard let data = try? JSONEncoder().encode(self) else {
      return
    }
    if let fileURL = OffGridAppGroup.sharedSnapshotFileURL {
      try? FileManager.default.createDirectory(
        at: fileURL.deletingLastPathComponent(),
        withIntermediateDirectories: true
      )
      try? data.write(to: fileURL, options: .atomic)
    }
    if let defaults = OffGridAppGroup.userDefaults {
      defaults.set(data, forKey: OffGridAppGroup.snapshotKey)
      defaults.synchronize()
    }
  }

  enum CodingKeys: String, CodingKey {
    case theme, activeCityName, activeCityTz, activeCityOffset
    case nextAlarmLabel, nextAlarmTime, nextAlarmEnabled
    case quickOnceTargetEpoch, quickOnceLabel, batteryPercent, isConnected, isDemoMode, aiConfigured, updatedAt
  }

  public init(
    theme: String,
    activeCityName: String,
    activeCityTz: String,
    activeCityOffset: String,
    nextAlarmLabel: String,
    nextAlarmTime: String,
    nextAlarmEnabled: Bool,
    quickOnceTargetEpoch: Double?,
    quickOnceLabel: String?,
    batteryPercent: Int?,
    isConnected: Bool,
    isDemoMode: Bool,
    aiConfigured: Bool = false,
    updatedAt: Double
  ) {
    self.theme = theme
    self.activeCityName = activeCityName
    self.activeCityTz = activeCityTz
    self.activeCityOffset = activeCityOffset
    self.nextAlarmLabel = nextAlarmLabel
    self.nextAlarmTime = nextAlarmTime
    self.nextAlarmEnabled = nextAlarmEnabled
    self.quickOnceTargetEpoch = quickOnceTargetEpoch
    self.quickOnceLabel = quickOnceLabel
    self.batteryPercent = batteryPercent
    self.isConnected = isConnected
    self.isDemoMode = isDemoMode
    self.aiConfigured = aiConfigured
    self.updatedAt = updatedAt
  }

  public init(from decoder: Decoder) throws {
    let c = try decoder.container(keyedBy: CodingKeys.self)
    theme = try c.decodeIfPresent(String.self, forKey: .theme) ?? "blue"
    activeCityName = try c.decodeIfPresent(String.self, forKey: .activeCityName) ?? "TOKYO"
    activeCityTz = try c.decodeIfPresent(String.self, forKey: .activeCityTz) ?? "Asia/Tokyo"
    activeCityOffset = try c.decodeIfPresent(String.self, forKey: .activeCityOffset) ?? "UTC+9"
    nextAlarmLabel = try c.decodeIfPresent(String.self, forKey: .nextAlarmLabel) ?? "QUICK ALARM 2"
    nextAlarmTime = try c.decodeIfPresent(String.self, forKey: .nextAlarmTime) ?? "--:--"
    nextAlarmEnabled = try c.decodeIfPresent(Bool.self, forKey: .nextAlarmEnabled) ?? false
    quickOnceTargetEpoch = try c.decodeIfPresent(Double.self, forKey: .quickOnceTargetEpoch)
    quickOnceLabel = try c.decodeIfPresent(String.self, forKey: .quickOnceLabel)
    batteryPercent = try c.decodeIfPresent(Int.self, forKey: .batteryPercent)
    isConnected = try c.decodeIfPresent(Bool.self, forKey: .isConnected) ?? false
    isDemoMode = try c.decodeIfPresent(Bool.self, forKey: .isDemoMode) ?? false
    aiConfigured = try c.decodeIfPresent(Bool.self, forKey: .aiConfigured) ?? false
    updatedAt = try c.decodeIfPresent(Double.self, forKey: .updatedAt) ?? Date().timeIntervalSince1970
  }
}

/// Compact horological Off-Grid circular Fumé dial with optional Power Reserve battery arc.
public struct OffGridMiniDialView: View {
  public let palette: OffGridFumePalette
  public let date: Date
  public let timeZone: TimeZone
  public let size: CGFloat
  public var monochrome: Bool = false
  public var batteryPercent: Int? = nil

  public init(
    palette: OffGridFumePalette,
    date: Date = Date(),
    timeZone: TimeZone = .current,
    size: CGFloat = 48,
    monochrome: Bool = false,
    batteryPercent: Int? = nil
  ) {
    self.palette = palette
    self.date = date
    self.timeZone = timeZone
    self.size = size
    self.monochrome = monochrome
    self.batteryPercent = batteryPercent
  }

  public var body: some View {
    Canvas { context, canvasSize in
      let center = CGPoint(x: canvasSize.width / 2, y: canvasSize.height / 2)
      let outerR = min(canvasSize.width, canvasSize.height) / 2
      let hasBatteryArc = batteryPercent != nil && size >= 30
      let arcStroke = hasBatteryArc ? max(2.2, outerR * 0.11) : 0
      let r = hasBatteryArc ? (outerR - arcStroke - max(1.0, outerR * 0.04)) : outerR
      let dialRect = CGRect(x: center.x - r, y: center.y - r, width: r * 2, height: r * 2)

      // Optional Power Reserve outer battery arc
      if let pct = batteryPercent, hasBatteryArc {
        let clamped = max(0.0, min(1.0, Double(pct) / 100.0))
        let arcR = outerR - arcStroke / 2
        var track = Path()
        track.addArc(
          center: center,
          radius: arcR,
          startAngle: .degrees(-90),
          endAngle: .degrees(270),
          clockwise: false
        )
        context.stroke(
          track,
          with: .color(monochrome ? .white.opacity(0.22) : .white.opacity(0.12)),
          style: StrokeStyle(lineWidth: arcStroke, lineCap: .round)
        )

        var fillArc = Path()
        fillArc.addArc(
          center: center,
          radius: arcR,
          startAngle: .degrees(-90),
          endAngle: .degrees(-90 + 360 * clamped),
          clockwise: false
        )
        let arcColor: Color = monochrome
          ? .white.opacity(0.95)
          : (pct <= 20 ? Color(hex: 0xF87171) : palette.accent)
        context.stroke(
          fillArc,
          with: .color(arcColor),
          style: StrokeStyle(lineWidth: arcStroke, lineCap: .round)
        )
      }

      // Fumé radial dial background
      if monochrome {
        context.fill(Path(ellipseIn: dialRect), with: .color(.white.opacity(0.12)))
      } else {
        let gradient = Gradient(stops: [
          .init(color: palette.dial0, location: 0.0),
          .init(color: palette.dial1, location: 0.56),
          .init(color: palette.dial2, location: 1.0),
        ])
        context.fill(
          Path(ellipseIn: dialRect),
          with: .radialGradient(
            gradient,
            center: center,
            startRadius: 0,
            endRadius: r
          )
        )
      }

      // Crisp white bezel rim matching the app's FumeDial tone & manner
      let rimPath = Path(ellipseIn: dialRect.insetBy(dx: max(0.7, r * 0.032), dy: max(0.7, r * 0.032)))
      context.stroke(
        rimPath,
        with: .color(Color.white.opacity(monochrome ? 0.78 : 0.90)),
        lineWidth: max(0.9, r * 0.042)
      )

      // 12 hour batons matching FumeDial (double vertical baton at 12 o'clock + bold uniform rounded batons)
      let batonColor = Color.white.opacity(monochrome ? 0.94 : 0.95)
      let twelveGap = max(1.1, r * 0.088)
      let twelveW = max(0.9, r * 0.072)
      for offset in [-twelveGap, twelveGap] {
        var p = Path()
        p.move(to: CGPoint(x: center.x + offset, y: center.y - r * 0.62))
        p.addLine(to: CGPoint(x: center.x + offset, y: center.y - r * 0.84))
        context.stroke(
          p,
          with: .color(batonColor),
          style: StrokeStyle(lineWidth: twelveW, lineCap: .round)
        )
      }
      let batonW = max(0.9, r * 0.078)
      for i in 1..<12 {
        let angle = (Double(i) / 12.0) * 2.0 * .pi - .pi / 2.0
        var p = Path()
        p.move(to: CGPoint(
          x: center.x + cos(angle) * (r * 0.66),
          y: center.y + sin(angle) * (r * 0.66)
        ))
        p.addLine(to: CGPoint(
          x: center.x + cos(angle) * (r * 0.83),
          y: center.y + sin(angle) * (r * 0.83)
        ))
        context.stroke(
          p,
          with: .color(batonColor),
          style: StrokeStyle(lineWidth: batonW, lineCap: .round)
        )
      }

      // Calligraphic "Off-Grid+" script signature on larger widget dials (matching Hero FumeDial)
      if r >= 24 && !monochrome {
        let sigText = Text("Off-Grid+")
          .font(.custom("Snell Roundhand", size: r * 0.24))
          .foregroundColor(Color.white.opacity(0.90))
        context.draw(
          sigText,
          at: CGPoint(x: center.x, y: center.y - r * 0.30),
          anchor: .center
        )
      }

      // Iconic Off-Grid stepped syringe white hands (1:1 parity with Flutter FumeDial)
      var cal = Calendar(identifier: .gregorian)
      cal.timeZone = timeZone
      let comps = cal.dateComponents([.hour, .minute], from: date)
      let hourVal = Double((comps.hour ?? 10) % 12) + Double(comps.minute ?? 10) / 60.0
      let minVal = Double(comps.minute ?? 10)

      let hourAngle = (hourVal / 12.0) * 2.0 * .pi - .pi / 2.0
      let minAngle = (minVal / 60.0) * 2.0 * .pi - .pi / 2.0

      func drawSteppedHand(
        angle: Double,
        bodyLen: CGFloat,
        totalLen: CGFloat,
        bodyWidth: CGFloat,
        tipWidth: CGFloat
      ) {
        let dx = cos(angle)
        let dy = sin(angle)
        var bodyPath = Path()
        bodyPath.move(to: center)
        bodyPath.addLine(to: CGPoint(x: center.x + dx * bodyLen, y: center.y + dy * bodyLen))
        context.stroke(
          bodyPath,
          with: .color(.white),
          style: StrokeStyle(lineWidth: bodyWidth, lineCap: .round)
        )
        let tipStart = max(0, bodyLen - bodyWidth * 0.25)
        var tipPath = Path()
        tipPath.move(to: CGPoint(x: center.x + dx * tipStart, y: center.y + dy * tipStart))
        tipPath.addLine(to: CGPoint(x: center.x + dx * totalLen, y: center.y + dy * totalLen))
        context.stroke(
          tipPath,
          with: .color(.white),
          style: StrokeStyle(lineWidth: tipWidth, lineCap: .round)
        )
      }

      drawSteppedHand(
        angle: hourAngle,
        bodyLen: r * 0.36,
        totalLen: r * 0.54,
        bodyWidth: max(1.4, r * 0.115),
        tipWidth: max(0.9, r * 0.062)
      )
      drawSteppedHand(
        angle: minAngle,
        bodyLen: r * 0.54,
        totalLen: r * 0.77,
        bodyWidth: max(1.3, r * 0.105),
        tipWidth: max(0.85, r * 0.056)
      )

      // Concentric 3-layer center pinion hub (white collar -> dark ring -> white center dot)
      let outerHubR = max(1.6, r * 0.135)
      context.fill(
        Path(ellipseIn: CGRect(x: center.x - outerHubR, y: center.y - outerHubR, width: outerHubR * 2, height: outerHubR * 2)),
        with: .color(.white)
      )
      let midHubR = max(0.8, r * 0.072)
      context.fill(
        Path(ellipseIn: CGRect(x: center.x - midHubR, y: center.y - midHubR, width: midHubR * 2, height: midHubR * 2)),
        with: .color(Color(hex: 0x070A0F))
      )
      if r >= 16 {
        let dotR = max(0.6, r * 0.036)
        context.fill(
          Path(ellipseIn: CGRect(x: center.x - dotR, y: center.y - dotR, width: dotR * 2, height: dotR * 2)),
          with: .color(.white)
        )
      }
    }
    .frame(width: size, height: size)
  }
}

// MARK: - Offline Horological Astronomy (Sunrise / Sunset / Moon Phase)

public enum OffGridConstellation: String {
  case orion = "ORION"
  case ursaMajor = "URSA MAJOR"
  case cygnus = "CYGNUS"
  case cassiopeia = "CASSIOPEIA"
  case crux = "CRUX"
  case scorpius = "SCORPIUS"
}

public struct OffGridAstronomyInfo {
  public let sunriseText: String
  public let sunsetText: String
  public let sunriseMinutes: Double?
  public let sunsetMinutes: Double?
  public let currentMinutes: Double
  public let moonAgeDays: Double
  public let moonPhase: Double // 0.0 = New, 0.5 = Full, 1.0 = New
  public let constellation: OffGridConstellation

  /// Astronomically honest horological moon label:
  /// Shows "FULL MOON" / "NEW MOON" only within ±12h of exact syzygy,
  /// and exact lunar age ("MOON 14.1") on all other days so slightly shadowed moons are never mislabeled Full.
  public var moonPhaseShortName: String {
    let p = moonPhase.truncatingRemainder(dividingBy: 1.0)
    let n = p < 0 ? p + 1.0 : p
    if n < 0.017 || n >= 0.983 {
      return "NEW MOON"
    }
    if n >= 0.483 && n <= 0.517 {
      return "FULL MOON"
    }
    return String(format: "MOON %.1f", moonAgeDays)
  }

  public var isDaytime: Bool {
    guard let rise = sunriseMinutes, let set = sunsetMinutes else { return true }
    return currentMinutes >= rise && currentMinutes <= set
  }

  /// 0.0 at sunrise, 0.5 at solar noon, 1.0 at sunset (clamped).
  public var solarProgress: Double {
    guard let rise = sunriseMinutes, let set = sunsetMinutes, set > rise else { return 0.5 }
    return max(0.0, min(1.0, (currentMinutes - rise) / (set - rise)))
  }

  public static let goldenHourMinutes: Double = 45.0
  public static let blueHourMinutes: Double = 25.0

  public var isGoldenHour: Bool {
    guard let rise = sunriseMinutes, let set = sunsetMinutes, set > rise else { return false }
    return (currentMinutes >= rise && currentMinutes <= rise + Self.goldenHourMinutes)
      || (currentMinutes >= set - Self.goldenHourMinutes && currentMinutes <= set)
  }

  public var isBlueHour: Bool {
    guard let rise = sunriseMinutes, let set = sunsetMinutes, set > rise else { return false }
    return (currentMinutes >= rise - Self.blueHourMinutes && currentMinutes < rise)
      || (currentMinutes > set && currentMinutes <= set + Self.blueHourMinutes)
  }

  public var goldenMorningProgressEnd: Double {
    guard let rise = sunriseMinutes, let set = sunsetMinutes, set > rise else { return 0.12 }
    return max(0.06, min(0.22, Self.goldenHourMinutes / (set - rise)))
  }

  public var goldenEveningProgressStart: Double {
    guard let rise = sunriseMinutes, let set = sunsetMinutes, set > rise else { return 0.88 }
    return max(0.78, min(0.94, 1.0 - Self.goldenHourMinutes / (set - rise)))
  }

  public var goldenEveningRangeText: String? {
    guard let set = sunsetMinutes else { return nil }
    return "\(Self.formatMinutes(set - Self.goldenHourMinutes))–\(Self.formatMinutes(set))"
  }

  public var blueEveningRangeText: String? {
    guard let set = sunsetMinutes else { return nil }
    return "\(Self.formatMinutes(set))–\(Self.formatMinutes(set + Self.blueHourMinutes))"
  }

  /// 0.0 at sunset, 0.5 at solar midnight, 1.0 at next sunrise.
  public var lunarNightProgress: Double {
    guard let rise = sunriseMinutes, let set = sunsetMinutes, set > rise else { return 0.5 }
    let nightLen = (1440.0 - set) + rise
    guard nightLen > 0 else { return 0.5 }
    let elapsed = currentMinutes >= set ? (currentMinutes - set) : ((1440.0 - set) + currentMinutes)
    return max(0.0, min(1.0, elapsed / nightLen))
  }

  private static let synodicMonth: Double = 29.53058867
  private static let knownNewMoonEpoch: Double = 947182440.0 // 2000-01-06 18:14:00 UTC

  private static let cityCoords: [String: (lat: Double, lon: Double)] = [
    "HAWAII": (21.3069, -157.8583),
    "ANCHORAGE": (61.2181, -149.9003),
    "LOS ANGELES": (34.0522, -118.2437),
    "DENVER": (39.7392, -104.9903),
    "MEXICO CITY": (19.4326, -99.1332),
    "CHICAGO": (41.8781, -87.6298),
    "BOGOTA": (4.7110, -74.0721),
    "NEW YORK": (40.7128, -74.0060),
    "TORONTO": (43.6532, -79.3832),
    "LA PAZ": (-16.4897, -68.1193),
    "SAO PAULO": (-23.5505, -46.6333),
    "S. GEORGIA": (-54.2833, -36.5000),
    "AZORES": (37.7412, -25.6756),
    "LONDON": (51.5074, -0.1278),
    "SCHAFFHAUSEN": (47.6959, 8.6380),
    "PARIS": (48.8566, 2.3522),
    "BERLIN": (52.5200, 13.4050),
    "MILAN": (45.4642, 9.1900),
    "MADRID": (40.4168, -3.7038),
    "CAIRO": (30.0444, 31.2357),
    "ISTANBUL": (41.0082, 28.9784),
    "MOSCOW": (55.7558, 37.6173),
    "DUBAI": (25.2048, 55.2708),
    "KARACHI": (24.8607, 67.0011),
    "DELHI": (28.6139, 77.2090),
    "DHAKA": (23.8103, 90.4125),
    "BANGKOK": (13.7563, 100.5018),
    "SINGAPORE": (1.3521, 103.8198),
    "HONG KONG": (22.3193, 114.1694),
    "TAIPEI": (25.0330, 121.5654),
    "BEIJING": (39.9042, 116.4074),
    "TOKYO": (35.6762, 139.6503),
    "SEOUL": (37.5665, 126.9780),
    "SYDNEY": (-33.8688, 151.2093),
    "NOUMEA": (-22.2758, 166.4580),
    "AUCKLAND": (-36.8485, 174.7633),
    "APIA": (-13.8333, -171.7667),
  ]

  public static func compute(cityName: String, timeZone: TimeZone, date: Date) -> OffGridAstronomyInfo {
    let coords = cityCoords[cityName.uppercased()] ?? (35.6762, 139.6503)

    // Moon age & phase (0..1)
    let daysSinceRef = (date.timeIntervalSince1970 - knownNewMoonEpoch) / 86400.0
    var age = daysSinceRef.truncatingRemainder(dividingBy: synodicMonth)
    if age < 0 { age += synodicMonth }
    let phase = age / synodicMonth

    // NOAA solar equation for sunrise & sunset
    var cal = Calendar(identifier: .gregorian)
    cal.timeZone = timeZone
    let dayOfYear = Double(cal.ordinality(of: .day, in: .year, for: date) ?? 1)
    let gamma = (2.0 * .pi / 365.0) * (dayOfYear - 1.0)

    let eqtime = 229.18 * (
      0.000075
      + 0.001868 * cos(gamma)
      - 0.032077 * sin(gamma)
      - 0.014615 * cos(2 * gamma)
      - 0.040849 * sin(2 * gamma)
    )

    let decl = 0.006918
      - 0.399912 * cos(gamma)
      + 0.070257 * sin(gamma)
      - 0.006758 * cos(2 * gamma)
      + 0.000907 * sin(2 * gamma)
      - 0.002697 * cos(3 * gamma)
      + 0.001480 * sin(3 * gamma)

    let latRad = coords.lat * .pi / 180.0
    let zenithRad = 90.833 * .pi / 180.0
    let cosHA = (cos(zenithRad) / (cos(latRad) * cos(decl))) - (tan(latRad) * tan(decl))

    let comps = cal.dateComponents([.hour, .minute], from: date)
    let curMin = Double((comps.hour ?? 12) * 60 + (comps.minute ?? 0))

    let sunriseStr: String
    let sunsetStr: String
    let riseMinOpt: Double?
    let setMinOpt: Double?
    if cosHA < -1.0 || cosHA > 1.0 {
      sunriseStr = "--:--"
      sunsetStr = "--:--"
      riseMinOpt = nil
      setMinOpt = nil
    } else {
      let haDeg = acos(cosHA) * 180.0 / .pi
      let tzOffsetMin = Double(timeZone.secondsFromGMT(for: date)) / 60.0
      var riseLocal = (720.0 - 4.0 * (coords.lon + haDeg) - eqtime + tzOffsetMin).truncatingRemainder(dividingBy: 1440.0)
      if riseLocal < 0 { riseLocal += 1440.0 }
      var setLocal = (720.0 - 4.0 * (coords.lon - haDeg) - eqtime + tzOffsetMin).truncatingRemainder(dividingBy: 1440.0)
      if setLocal < 0 { setLocal += 1440.0 }
      sunriseStr = formatMinutes(riseLocal)
      sunsetStr = formatMinutes(setLocal)
      riseMinOpt = riseLocal
      setMinOpt = setLocal
    }

    let month = cal.component(.month, from: date)
    let constellation: OffGridConstellation
    if coords.lat < 0 {
      constellation = (month >= 6 && month <= 11) ? .scorpius : .crux
    } else if month == 12 || month <= 2 {
      constellation = .orion
    } else if month <= 5 {
      constellation = .ursaMajor
    } else if month <= 8 {
      constellation = .cygnus
    } else {
      constellation = .cassiopeia
    }

    return OffGridAstronomyInfo(
      sunriseText: sunriseStr,
      sunsetText: sunsetStr,
      sunriseMinutes: riseMinOpt,
      sunsetMinutes: setMinOpt,
      currentMinutes: curMin,
      moonAgeDays: age,
      moonPhase: phase,
      constellation: constellation
    )
  }

  private static func formatMinutes(_ rawMinutes: Double) -> String {
    var total = Int(rawMinutes.rounded()) % 1440
    if total < 0 { total += 1440 }
    let h = total / 60
    let m = total % 60
    return String(format: "%02d:%02d", h, m)
  }
}

/// Crisp horological Moon Phase disc rendered in SwiftUI Canvas (lit side bright, shadow dark).
public struct OffGridMoonPhaseView: View {
  public let phase: Double // 0 = New, 0.5 = Full, 1 = New
  public let size: CGFloat
  public let tint: Color

  public init(phase: Double, size: CGFloat = 14, tint: Color = Color(hex: 0xF3F6FB)) {
    self.phase = phase
    self.size = size
    self.tint = tint
  }

  public var body: some View {
    Canvas { context, canvasSize in
      let center = CGPoint(x: canvasSize.width / 2, y: canvasSize.height / 2)
      let r = min(canvasSize.width, canvasSize.height) / 2 - 0.8
      let rect = CGRect(x: center.x - r, y: center.y - r, width: r * 2, height: r * 2)

      // Pitch-obsidian lunar shadow side so the dark portion clearly contrasts against the widget background
      context.fill(Path(ellipseIn: rect), with: .color(Color(hex: 0x03050A)))

      // Compute illuminated limb using phase angle (0..2pi)
      let p = phase.truncatingRemainder(dividingBy: 1.0)
      let normalized = p < 0 ? p + 1.0 : p
      let waxing = normalized <= 0.5
      let k = cos(normalized * 2.0 * .pi) // +1 at new, 0 at quarter, -1 at full

      var litPath = Path()
      let steps = 48
      for i in 0...steps {
        let t = Double(i) / Double(steps)
        let theta = -.pi / 2.0 + t * .pi
        let xEdge = waxing ? cos(theta) * r : -cos(theta) * r
        let y = sin(theta) * r
        let pt = CGPoint(x: center.x + xEdge, y: center.y + y)
        if i == 0 { litPath.move(to: pt) } else { litPath.addLine(to: pt) }
      }
      for i in stride(from: steps, through: 0, by: -1) {
        let t = Double(i) / Double(steps)
        let theta = -.pi / 2.0 + t * .pi
        let terminatorX = (waxing ? k : -k) * cos(theta) * r
        let y = sin(theta) * r
        litPath.addLine(to: CGPoint(x: center.x + terminatorX, y: center.y + y))
      }
      litPath.closeSubpath()

      context.fill(litPath, with: .color(tint))

      // Antique horological Moon Face engraving clipped to the lit portion:
      // Full/Waxing = poised serene eyes & warm smile; Waning/New = peaceful sleeping eyelids.
      context.drawLayer { layer in
        layer.clip(to: litPath)
        let ink = Color(hex: 0x0F172A).opacity(0.72)
        let isFullWindow = normalized >= 0.42 && normalized <= 0.58
        let isWaxingWindow = normalized > 0.06 && normalized < 0.42
        let strokeW = max(0.75, r * 0.11)

        // Eyes (generously spaced for classic antique proportions)
        for side in [-1.0, 1.0] {
          let ex = center.x + CGFloat(side) * r * 0.37
          let ey = center.y - r * 0.16
          if isFullWindow || isWaxingWindow {
            let dotR = r * (isFullWindow ? 0.11 : 0.09)
            layer.fill(
              Path(ellipseIn: CGRect(x: ex - dotR, y: ey - dotR, width: dotR * 2, height: dotR * 2)),
              with: .color(ink)
            )
          } else {
            // Peaceful closed / sleeping eyelid arc
            var lid = Path()
            lid.move(to: CGPoint(x: ex - r * 0.19, y: ey - r * 0.02))
            lid.addQuadCurve(
              to: CGPoint(x: ex + r * 0.19, y: ey - r * 0.02),
              control: CGPoint(x: ex, y: ey + r * 0.14)
            )
            layer.stroke(lid, with: .color(ink), style: StrokeStyle(lineWidth: strokeW, lineCap: .round))
          }
        }

        // Delicate serene smile
        let mouthY = center.y + r * 0.36
        let mouthW = r * (isFullWindow ? 0.31 : 0.24)
        let smileDepth = r * (isFullWindow ? 0.20 : (isWaxingWindow ? 0.14 : 0.09))
        var mouth = Path()
        mouth.move(to: CGPoint(x: center.x - mouthW, y: mouthY - r * 0.03))
        mouth.addQuadCurve(
          to: CGPoint(x: center.x + mouthW, y: mouthY - r * 0.03),
          control: CGPoint(x: center.x, y: mouthY + smileDepth)
        )
        layer.stroke(mouth, with: .color(ink), style: StrokeStyle(lineWidth: strokeW, lineCap: .round))
      }

      // Crisp horological outer rim so the dark shadowed portion is unmistakable
      context.stroke(
        Path(ellipseIn: rect),
        with: .color(tint.opacity(0.68)),
        lineWidth: 1.1
      )
    }
    .frame(width: size, height: size)
  }
}

/// Sculptural Off-Grid Solar Horizon & Moon Phase complication:
/// Traces the sun's live arc from sunrise to sunset (or moon across the night arc).
public struct OffGridSolarHorizonView: View {
  public let astro: OffGridAstronomyInfo
  public let palette: OffGridFumePalette
  public let isActive: Bool

  public init(astro: OffGridAstronomyInfo, palette: OffGridFumePalette, isActive: Bool) {
    self.astro = astro
    self.palette = palette
    self.isActive = isActive
  }

  public var body: some View {
    VStack(spacing: 4) {
      Canvas { context, size in
          let w = size.width
          let h = size.height
          let padX: CGFloat = 10
          let horizonY = h - 4
          let peakY: CGFloat = 7
          let spanW = max(1, w - padX * 2)
          let arcH = max(1, horizonY - peakY)

          func arcPoint(_ t: Double) -> CGPoint {
            let clamped = max(0.0, min(1.0, t))
            let x = padX + spanW * CGFloat(clamped)
            let y = horizonY - sin(clamped * .pi) * arcH
            return CGPoint(x: x, y: y)
          }

          // Horizon hairline
          var horizon = Path()
          horizon.move(to: CGPoint(x: 2, y: horizonY))
          horizon.addLine(to: CGPoint(x: w - 2, y: horizonY))
          context.stroke(
            horizon,
            with: .color(Color.white.opacity(0.16)),
            style: StrokeStyle(lineWidth: 0.8, dash: [2.5, 2.5])
          )

          // Full trajectory track (seamless color-temperature gradient during daytime, matching Flutter app)
          var fullArc = Path()
          let steps = 48
          for i in 0...steps {
            let pt = arcPoint(Double(i) / Double(steps))
            if i == 0 { fullArc.move(to: pt) } else { fullArc.addLine(to: pt) }
          }

          let activeColor = isActive ? palette.accent : OffGridFumePalette.muted
          let gEnd = astro.goldenMorningProgressEnd
          let gStart = astro.goldenEveningProgressStart
          func tempGradient(opacity: Double) -> Gradient {
            Gradient(stops: [
              .init(color: Color(hex: 0xEA580C).opacity(opacity), location: 0.0),
              .init(color: Color(hex: 0xF59E0B).opacity(opacity), location: gEnd * 0.65),
              .init(color: Color(hex: 0xFDE68A).opacity(opacity), location: min(0.42, gEnd + 0.06)),
              .init(color: activeColor.opacity(opacity), location: 0.5),
              .init(color: Color(hex: 0xFDE68A).opacity(opacity), location: max(0.58, gStart - 0.06)),
              .init(color: Color(hex: 0xF59E0B).opacity(opacity), location: 1.0 - (1.0 - gStart) * 0.65),
              .init(color: Color(hex: 0xEA580C).opacity(opacity), location: 1.0),
            ])
          }
          let gradStart = CGPoint(x: padX, y: horizonY)
          let gradEnd = CGPoint(x: w - padX, y: horizonY)

          if astro.isDaytime {
            // Subtle Blue Hour royal twilight edges outside sunrise/sunset
            var leftBlue = Path()
            leftBlue.move(to: CGPoint(x: max(1.5, padX - 7), y: horizonY + 1.5))
            leftBlue.addLine(to: CGPoint(x: padX, y: horizonY))
            context.stroke(leftBlue, with: .color(Color(hex: 0x3B82F6).opacity(0.60)), style: StrokeStyle(lineWidth: 2.0, lineCap: .round))
            var rightBlue = Path()
            rightBlue.move(to: CGPoint(x: w - padX, y: horizonY))
            rightBlue.addLine(to: CGPoint(x: min(w - 1.5, w - padX + 7), y: horizonY + 1.5))
            context.stroke(rightBlue, with: .color(Color(hex: 0x3B82F6).opacity(0.60)), style: StrokeStyle(lineWidth: 2.0, lineCap: .round))

            context.stroke(
              fullArc,
              with: .linearGradient(tempGradient(opacity: 0.52), startPoint: gradStart, endPoint: gradEnd),
              style: StrokeStyle(lineWidth: 2.0, lineCap: .round)
            )
          } else {
            context.stroke(
              fullArc,
              with: .color((astro.isBlueHour ? Color(hex: 0x60A5FA) : Color.white).opacity(astro.isBlueHour ? 0.36 : 0.14)),
              style: StrokeStyle(lineWidth: astro.isBlueHour ? 2.1 : 1.8, lineCap: .round)
            )
          }

          // Sunrise & sunset horizon anchor dots
          for endT in [0.0, 1.0] {
            let pt = arcPoint(endT)
            let dotR: CGFloat = 2.2
            context.fill(
              Path(ellipseIn: CGRect(x: pt.x - dotR, y: pt.y - dotR, width: dotR * 2, height: dotR * 2)),
              with: .color(Color.white.opacity(0.55))
            )
          }

          if astro.isDaytime {
            let prog = astro.solarProgress
            // Vivid traveled color-temperature solar path
            var traveled = Path()
            let progSteps = max(2, Int(Double(steps) * prog))
            for i in 0...progSteps {
              let t = (Double(i) / Double(progSteps)) * prog
              let pt = arcPoint(t)
              if i == 0 { traveled.move(to: pt) } else { traveled.addLine(to: pt) }
            }
            context.stroke(
              traveled,
              with: .linearGradient(tempGradient(opacity: 1.0), startPoint: gradStart, endPoint: gradEnd),
              style: StrokeStyle(lineWidth: 2.5, lineCap: .round)
            )

            // Moving luminous Sun orb with subtle watchmaker rays (warms to amber during Golden Hour)
            let orbColor = astro.isGoldenHour ? Color(hex: 0xF59E0B) : activeColor
            let sunPt = arcPoint(prog)
            let haloR: CGFloat = 11.5
            let haloGrad = Gradient(colors: [orbColor.opacity(0.58), orbColor.opacity(0.0)])
            context.fill(
              Path(ellipseIn: CGRect(x: sunPt.x - haloR, y: sunPt.y - haloR, width: haloR * 2, height: haloR * 2)),
              with: .radialGradient(haloGrad, center: sunPt, startRadius: 1, endRadius: haloR)
            )

            for ray in 0..<8 {
              let angle = Double(ray) * (.pi / 4.0)
              var rayPath = Path()
              rayPath.move(to: CGPoint(x: sunPt.x + cos(angle) * 5.6, y: sunPt.y + sin(angle) * 5.6))
              rayPath.addLine(to: CGPoint(x: sunPt.x + cos(angle) * 8.0, y: sunPt.y + sin(angle) * 8.0))
              context.stroke(
                rayPath,
                with: .color(orbColor.opacity(0.92)),
                style: StrokeStyle(lineWidth: 1.1, lineCap: .round)
              )
            }

            let coreR: CGFloat = 4.2
            context.fill(
              Path(ellipseIn: CGRect(x: sunPt.x - coreR, y: sunPt.y - coreR, width: coreR * 2, height: coreR * 2)),
              with: .color(OffGridFumePalette.text)
            )
          } else {
            // Nighttime: deep midnight night-sky dome + crisp constellation stars;
            // Moon Phase disc below takes center stage.
            var domeFill = Path()
            domeFill.move(to: CGPoint(x: padX, y: horizonY))
            for i in 0...steps {
              let pt = arcPoint(Double(i) / Double(steps))
              domeFill.addLine(to: pt)
            }
            domeFill.closeSubpath()
            let nightDomeGrad = Gradient(colors: [
              Color(hex: 0x02040A).opacity(0.84),
              Color(hex: 0x050914).opacity(0.50),
              Color.clear,
            ])
            context.fill(
              domeFill,
              with: .linearGradient(
                nightDomeGrad,
                startPoint: CGPoint(x: w / 2, y: peakY),
                endPoint: CGPoint(x: w / 2, y: horizonY)
              )
            )

            // Subtle dusk afterglow at right (sunset) anchor
            let sunsetPt = arcPoint(1.0)
            let duskR: CGFloat = 7.0
            let duskGrad = Gradient(colors: [activeColor.opacity(0.28), activeColor.opacity(0.0)])
            context.fill(
              Path(ellipseIn: CGRect(x: sunsetPt.x - duskR, y: sunsetPt.y - duskR, width: duskR * 2, height: duskR * 2)),
              with: .radialGradient(duskGrad, center: sunsetPt, startRadius: 0.5, endRadius: duskR)
            )

            // Seasonal & hemisphere-aware constellation inside the night sky dome
            let spec = Self.constellationSpec(astro.constellation)
            let pts = spec.stars.map { st in
              CGPoint(x: padX + spanW * CGFloat(st.u), y: horizonY - arcH * CGFloat(st.v))
            }

            var constPath = Path()
            for edge in spec.edges {
              constPath.move(to: pts[edge.0])
              constPath.addLine(to: pts[edge.1])
            }
            context.stroke(
              constPath,
              with: .color(Color.white.opacity(0.24)),
              style: StrokeStyle(lineWidth: 0.65, lineCap: .round)
            )

            // Subtle flank stardust
            for bg in [(0.18, 0.34), (0.84, 0.32)] {
              let bx = padX + spanW * CGFloat(bg.0)
              let by = horizonY - arcH * CGFloat(bg.1)
              context.fill(
                Path(ellipseIn: CGRect(x: bx - 0.85, y: by - 0.85, width: 1.7, height: 1.7)),
                with: .color(Color.white.opacity(0.45))
              )
            }

            for (idx, st) in spec.stars.enumerated() {
              let pt = pts[idx]
              let r: CGFloat = st.major ? 2.4 : 1.15
              if st.major {
                let glowR = r * 2.3
                let starGlow = Gradient(colors: [
                  Color.white.opacity(0.42),
                  activeColor.opacity(0.18),
                  Color.clear,
                ])
                context.fill(
                  Path(ellipseIn: CGRect(x: pt.x - glowR, y: pt.y - glowR, width: glowR * 2, height: glowR * 2)),
                  with: .radialGradient(starGlow, center: pt, startRadius: 0.4, endRadius: glowR)
                )
                var starPath = Path()
                starPath.move(to: CGPoint(x: pt.x, y: pt.y - r * 1.45))
                starPath.addLine(to: CGPoint(x: pt.x, y: pt.y + r * 1.45))
                starPath.move(to: CGPoint(x: pt.x - r * 1.45, y: pt.y))
                starPath.addLine(to: CGPoint(x: pt.x + r * 1.45, y: pt.y))
                context.stroke(
                  starPath,
                  with: .color(Color.white.opacity(0.96)),
                  style: StrokeStyle(lineWidth: 0.9, lineCap: .round)
                )
              }
              let dotR: CGFloat = st.major ? 1.2 : r
              context.fill(
                Path(ellipseIn: CGRect(x: pt.x - dotR, y: pt.y - dotR, width: dotR * 2, height: dotR * 2)),
                with: .color(Color.white.opacity(st.major ? 1.0 : 0.85))
              )
            }
          }
      }
      .frame(height: 40)

      // Bottom horizon baseline: Sunrise | Moon Phase + Label | Sunset
      HStack(alignment: .center, spacing: 4) {
        Text(astro.sunriseText)
          .font(.system(size: 10, weight: .semibold, design: .monospaced))
          .foregroundColor(OffGridFumePalette.text.opacity(astro.isDaytime ? 0.88 : 0.65))

        Spacer(minLength: 4)

        HStack(spacing: 4) {
          OffGridMoonPhaseView(
            phase: astro.moonPhase,
            size: astro.isDaytime ? 15 : 16.5,
            tint: Color(hex: 0xF8FAFC)
          )
          .shadow(color: astro.isDaytime ? .clear : Color.white.opacity(0.45), radius: 4, x: 0, y: 0)
          Text(astro.moonPhaseShortName)
            .font(.system(size: 8, weight: .bold, design: .rounded))
            .tracking(0.4)
            .foregroundColor(astro.isDaytime ? OffGridFumePalette.muted : OffGridFumePalette.text.opacity(0.90))
        }
        .lineLimit(1)
        .minimumScaleFactor(0.8)

        Spacer(minLength: 4)

        Text(astro.sunsetText)
          .font(.system(size: 10, weight: .semibold, design: .monospaced))
          .foregroundColor(OffGridFumePalette.text.opacity(astro.isDaytime ? 0.88 : 0.65))
      }
      .padding(.horizontal, 2)

      // Subtle 1-line Golden / Blue Hour strip matching app Hero card
      if let gh = astro.goldenEveningRangeText {
        HStack(spacing: 4) {
          if astro.isGoldenHour {
            Text("✦ GOLDEN NOW · \(gh)")
              .foregroundColor(Color(hex: 0xFDE68A))
          } else if astro.isBlueHour, let bh = astro.blueEveningRangeText {
            Text("✦ BLUE HOUR · \(bh)")
              .foregroundColor(Color(hex: 0x93C5FD))
          } else {
            Text("✦ GOLDEN \(gh)")
              .foregroundColor(Color(hex: 0xFCD34D).opacity(0.86))
          }
        }
        .font(.system(size: 8.5, weight: .bold, design: .monospaced))
        .lineLimit(1)
        .minimumScaleFactor(0.8)
      }
    }
  }

  private static func constellationSpec(
    _ c: OffGridConstellation
  ) -> (stars: [(u: Double, v: Double, major: Bool)], edges: [(Int, Int)]) {
    switch c {
    case .orion:
      return (
        stars: [
          (0.38, 0.82, true),
          (0.60, 0.78, false),
          (0.45, 0.50, false),
          (0.50, 0.53, true),
          (0.55, 0.56, false),
          (0.40, 0.20, false),
          (0.62, 0.24, true),
        ],
        edges: [(0, 1), (0, 2), (1, 4), (2, 3), (3, 4), (2, 5), (4, 6), (5, 6)]
      )
    case .ursaMajor:
      return (
        stars: [
          (0.26, 0.62, false),
          (0.35, 0.68, false),
          (0.44, 0.60, false),
          (0.53, 0.52, true),
          (0.55, 0.26, false),
          (0.71, 0.28, false),
          (0.73, 0.58, true),
        ],
        edges: [(0, 1), (1, 2), (2, 3), (3, 4), (4, 5), (5, 6), (6, 3)]
      )
    case .cygnus:
      return (
        stars: [
          (0.50, 0.86, true),
          (0.50, 0.54, true),
          (0.50, 0.18, false),
          (0.31, 0.60, false),
          (0.69, 0.48, false),
        ],
        edges: [(0, 1), (1, 2), (3, 1), (1, 4)]
      )
    case .cassiopeia:
      return (
        stars: [
          (0.28, 0.68, false),
          (0.39, 0.34, true),
          (0.50, 0.60, true),
          (0.61, 0.32, false),
          (0.72, 0.70, true),
        ],
        edges: [(0, 1), (1, 2), (2, 3), (3, 4)]
      )
    case .crux:
      return (
        stars: [
          (0.50, 0.84, true),
          (0.50, 0.20, true),
          (0.38, 0.54, true),
          (0.62, 0.58, false),
          (0.44, 0.38, false),
        ],
        edges: [(0, 1), (2, 3)]
      )
    case .scorpius:
      return (
        stars: [
          (0.30, 0.72, false),
          (0.37, 0.62, true),
          (0.45, 0.52, false),
          (0.51, 0.34, false),
          (0.60, 0.22, false),
          (0.69, 0.28, true),
          (0.72, 0.42, false),
        ],
        edges: [(0, 1), (1, 2), (2, 3), (3, 4), (4, 5), (5, 6)]
      )
    }
  }
}
