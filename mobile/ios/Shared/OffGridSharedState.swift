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

  public static func load() -> OffGridSharedSnapshot {
    guard let defaults = OffGridAppGroup.userDefaults,
          let data = defaults.data(forKey: OffGridAppGroup.snapshotKey),
          let decoded = try? JSONDecoder().decode(OffGridSharedSnapshot.self, from: data) else {
      return .placeholder
    }
    return decoded
  }

  public func save() {
    guard let defaults = OffGridAppGroup.userDefaults,
          let data = try? JSONEncoder().encode(self) else {
      return
    }
    defaults.set(data, forKey: OffGridAppGroup.snapshotKey)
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

      // Luminous rim ring
      let rimPath = Path(ellipseIn: dialRect.insetBy(dx: max(0.7, r * 0.04), dy: max(0.7, r * 0.04)))
      context.stroke(
        rimPath,
        with: .color(monochrome ? .white.opacity(0.65) : palette.accent.opacity(0.55)),
        lineWidth: max(0.9, r * 0.055)
      )

      // 12 hour batons (double vertical baton at 12 o'clock)
      let batonColor = Color.white.opacity(monochrome ? 0.92 : 0.9)
      for i in 0..<12 {
        let angle = (Double(i) / 12.0) * 2.0 * .pi - .pi / 2.0
        let outerBatonR = r * 0.85
        let innerBatonR = i == 0 ? r * 0.63 : (i % 3 == 0 ? r * 0.68 : r * 0.72)
        if i == 0 {
          let sep = max(1.0, r * 0.085)
          for offset in [-sep, sep] {
            var p = Path()
            p.move(to: CGPoint(x: center.x + offset, y: center.y - innerBatonR))
            p.addLine(to: CGPoint(x: center.x + offset, y: center.y - outerBatonR))
            context.stroke(
              p,
              with: .color(batonColor),
              style: StrokeStyle(lineWidth: max(0.9, r * 0.065), lineCap: .round)
            )
          }
        } else {
          var p = Path()
          p.move(to: CGPoint(
            x: center.x + cos(angle) * innerBatonR,
            y: center.y + sin(angle) * innerBatonR
          ))
          p.addLine(to: CGPoint(
            x: center.x + cos(angle) * outerBatonR,
            y: center.y + sin(angle) * outerBatonR
          ))
          context.stroke(
            p,
            with: .color(batonColor.opacity(i % 3 == 0 ? 0.92 : 0.65)),
            style: StrokeStyle(lineWidth: max(0.8, r * (i % 3 == 0 ? 0.065 : 0.048)), lineCap: .round)
          )
        }
      }

      // Hands in active city timezone
      var cal = Calendar(identifier: .gregorian)
      cal.timeZone = timeZone
      let comps = cal.dateComponents([.hour, .minute], from: date)
      let hourVal = Double((comps.hour ?? 10) % 12) + Double(comps.minute ?? 10) / 60.0
      let minVal = Double(comps.minute ?? 10)

      let hourAngle = (hourVal / 12.0) * 2.0 * .pi - .pi / 2.0
      let minAngle = (minVal / 60.0) * 2.0 * .pi - .pi / 2.0

      var hourPath = Path()
      hourPath.move(to: center)
      hourPath.addLine(to: CGPoint(
        x: center.x + cos(hourAngle) * (r * 0.48),
        y: center.y + sin(hourAngle) * (r * 0.48)
      ))
      context.stroke(
        hourPath,
        with: .color(.white),
        style: StrokeStyle(lineWidth: max(1.3, r * 0.095), lineCap: .round)
      )

      var minPath = Path()
      minPath.move(to: center)
      minPath.addLine(to: CGPoint(
        x: center.x + cos(minAngle) * (r * 0.68),
        y: center.y + sin(minAngle) * (r * 0.68)
      ))
      context.stroke(
        minPath,
        with: .color(.white.opacity(0.95)),
        style: StrokeStyle(lineWidth: max(1.0, r * 0.072), lineCap: .round)
      )

      let hubR = max(1.4, r * 0.11)
      context.fill(
        Path(ellipseIn: CGRect(x: center.x - hubR, y: center.y - hubR, width: hubR * 2, height: hubR * 2)),
        with: .color(monochrome ? .white : palette.accent)
      )
      let innerHubR = hubR * 0.45
      context.fill(
        Path(ellipseIn: CGRect(x: center.x - innerHubR, y: center.y - innerHubR, width: innerHubR * 2, height: innerHubR * 2)),
        with: .color(OffGridFumePalette.bg)
      )
    }
    .frame(width: size, height: size)
  }
}
