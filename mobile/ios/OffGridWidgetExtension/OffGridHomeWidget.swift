import SwiftUI
import WidgetKit

struct OffGridWidgetEntry: TimelineEntry {
  let date: Date
  let snapshot: OffGridSharedSnapshot
}

struct OffGridWidgetProvider: TimelineProvider {
  func placeholder(in context: Context) -> OffGridWidgetEntry {
    OffGridWidgetEntry(date: Date(), snapshot: .placeholder)
  }

  func getSnapshot(in context: Context, completion: @escaping (OffGridWidgetEntry) -> Void) {
    completion(OffGridWidgetEntry(date: Date(), snapshot: OffGridSharedSnapshot.load()))
  }

  func getTimeline(in context: Context, completion: @escaping (Timeline<OffGridWidgetEntry>) -> Void) {
    let now = Date()
    let snapshot = OffGridSharedSnapshot.load()
    var entries: [OffGridWidgetEntry] = []
    for step in 0..<4 {
      let entryDate = Calendar.current.date(byAdding: .minute, value: step * 15, to: now) ?? now
      entries.append(OffGridWidgetEntry(date: entryDate, snapshot: snapshot))
    }
    let nextRefresh = Calendar.current.date(byAdding: .minute, value: 60, to: now) ?? now.addingTimeInterval(3600)
    completion(Timeline(entries: entries, policy: .after(nextRefresh)))
  }
}

struct OffGridHomeWidget: Widget {
  let kind: String = "OffGridHomeWidget"

  var body: some WidgetConfiguration {
    StaticConfiguration(kind: kind, provider: OffGridWidgetProvider()) { entry in
      OffGridWidgetEntryView(entry: entry)
    }
    .configurationDisplayName("Off-Grid+")
    .description("Fumé watch dial, watch connection status, and one-tap voice control.")
    .supportedFamilies([
      .systemSmall,
      .systemMedium,
      .accessoryCircular,
      .accessoryRectangular,
      .accessoryInline,
    ])
    .offGridDisableDefaultMargins()
  }
}

private struct OffGridWidgetEntryView: View {
  @Environment(\.widgetFamily) private var family
  let entry: OffGridWidgetEntry

  var body: some View {
    switch family {
    case .systemSmall:
      OffGridSmallWidgetView(entry: entry)
        .offGridGlassBackground(palette: entry.snapshot.palette, isActive: entry.snapshot.isConnected || entry.snapshot.isDemoMode)
    case .systemMedium:
      OffGridMediumWidgetView(entry: entry)
        .offGridGlassBackground(palette: entry.snapshot.palette, isActive: entry.snapshot.isConnected || entry.snapshot.isDemoMode)
    case .accessoryCircular:
      OffGridCircularLockScreenView(entry: entry)
        .offGridAccessoryBackground()
    case .accessoryRectangular:
      OffGridRectangularLockScreenView(entry: entry)
        .offGridAccessoryBackground()
    case .accessoryInline:
      OffGridInlineLockScreenView(entry: entry)
    default:
      OffGridSmallWidgetView(entry: entry)
        .offGridGlassBackground(palette: entry.snapshot.palette, isActive: entry.snapshot.isConnected || entry.snapshot.isDemoMode)
    }
  }
}

// MARK: - Connection Status Pill

private struct OffGridConnectionBadge: View {
  let snapshot: OffGridSharedSnapshot
  let palette: OffGridFumePalette
  var compact: Bool = false

  var body: some View {
    let isActive = snapshot.isConnected || snapshot.isDemoMode
    let dangerColor = Color(hex: 0xF87171)
    let fgColor = isActive ? palette.accent : dangerColor

    HStack(spacing: 4) {
      if isActive {
        Circle()
          .fill(palette.accent)
          .frame(width: 6, height: 6)
          .shadow(color: palette.accent.opacity(0.9), radius: 3, x: 0, y: 0)
      } else {
        Image(systemName: "antenna.radiowaves.left.and.right.slash")
          .font(.system(size: compact ? 8.5 : 9, weight: .bold))
          .foregroundColor(dangerColor)
      }

      if compact {
        if isActive {
          if let pct = snapshot.batteryPercent {
            Text("\(pct)%")
              .font(.system(size: 10, weight: .bold, design: .monospaced))
              .foregroundColor(pct <= 20 ? dangerColor : OffGridFumePalette.text)
          } else {
            Text(snapshot.isDemoMode ? "DEMO" : "ON")
              .font(.system(size: 9, weight: .bold, design: .rounded))
              .foregroundColor(fgColor)
          }
        } else {
          Text("NO WATCH")
            .font(.system(size: 8.2, weight: .bold, design: .rounded))
            .tracking(0.3)
            .foregroundColor(dangerColor)
            .lineLimit(1)
            .minimumScaleFactor(0.75)
        }
      } else {
        Text(snapshot.isDemoMode ? "DEMO" : (snapshot.isConnected ? "CONNECTED" : "WATCH DISCONNECTED"))
          .font(.system(size: 8.5, weight: .bold, design: .rounded))
          .tracking(0.4)
          .foregroundColor(fgColor)
          .lineLimit(1)
          .minimumScaleFactor(0.72)

        if let pct = snapshot.batteryPercent, isActive {
          Text("· \(pct)%")
            .font(.system(size: 9, weight: .bold, design: .monospaced))
            .foregroundColor(pct <= 20 ? dangerColor : OffGridFumePalette.text)
            .lineLimit(1)
        }
      }
    }
    .padding(.horizontal, compact ? 7 : 8)
    .padding(.vertical, compact ? 3.5 : 4)
    .background(isActive ? palette.accent.opacity(0.15) : dangerColor.opacity(0.18))
    .overlay(
      Capsule()
        .stroke(isActive ? palette.accent.opacity(0.42) : dangerColor.opacity(0.65), lineWidth: 0.9)
    )
    .clipShape(Capsule())
  }
}

// MARK: - Small Home Widget

private struct OffGridSmallWidgetView: View {
  let entry: OffGridWidgetEntry

  var body: some View {
    let s = entry.snapshot
    let p = s.palette
    let isActive = s.isConnected || s.isDemoMode
    let home = OffGridCityItem(name: s.activeCityName, tzName: s.activeCityTz, offsetLabel: s.activeCityOffset)

    VStack(alignment: .leading, spacing: 0) {
      // Top: Hero Fumé Dial + Compact Connection / Battery Pill
      HStack(alignment: .top) {
        OffGridMiniDialView(
          palette: p,
          date: entry.date,
          timeZone: s.timeZone,
          size: 50
        )
        .opacity(isActive ? 1.0 : 0.62)
        .shadow(color: isActive ? p.accent.opacity(0.38) : .clear, radius: 7, x: 0, y: 0)

        Spacer(minLength: 4)

        OffGridConnectionBadge(snapshot: s, palette: p, compact: true)
      }

      Spacer(minLength: 6)

      // Middle: Clean Editorial City Hierarchy
      VStack(alignment: .leading, spacing: 1.5) {
        Text(home.name)
          .font(.system(size: 14, weight: .bold, design: .rounded))
          .foregroundColor(OffGridFumePalette.text)
          .lineLimit(1)
          .minimumScaleFactor(0.75)
        Text("OFF-GRID+ · \(home.offsetLabel)")
          .font(.system(size: 9.5, weight: .medium, design: .monospaced))
          .foregroundColor(OffGridFumePalette.muted)
          .lineLimit(1)
          .minimumScaleFactor(0.8)
      }

      Spacer(minLength: 8)

      // Bottom: Tactile Concentric Action Pill
      HStack(spacing: 5) {
        Image(systemName: isActive ? "waveform" : "antenna.radiowaves.left.and.right")
          .font(.system(size: 11.5, weight: .bold))
        Text(isActive ? (s.aiConfigured ? "Voice AI" : "Voice") : "Connect Watch")
          .font(.system(size: 11.5, weight: .bold, design: .rounded))
          .lineLimit(1)
          .minimumScaleFactor(0.85)
      }
      .foregroundColor(isActive ? OffGridFumePalette.text : Color(hex: 0xF87171))
      .frame(maxWidth: .infinity)
      .frame(height: 32)
      .background(
        isActive
          ? AnyShapeStyle(
              LinearGradient(
                colors: [p.accent.opacity(0.30), p.accent2.opacity(0.18)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
              )
            )
          : AnyShapeStyle(Color(hex: 0xF87171).opacity(0.14))
      )
      .overlay(
        RoundedRectangle(cornerRadius: 12)
          .stroke(
            isActive ? p.accent.opacity(0.55) : Color(hex: 0xF87171).opacity(0.45),
            lineWidth: 1
          )
      )
      .clipShape(RoundedRectangle(cornerRadius: 12))
    }
    .padding(14)
    .widgetURL(URL(string: isActive ? "offgridplus://voice" : "offgridplus://connect"))
  }
}

// MARK: - Medium Home Widget

private struct OffGridMediumWidgetView: View {
  let entry: OffGridWidgetEntry

  var body: some View {
    let s = entry.snapshot
    let p = s.palette
    let isActive = s.isConnected || s.isDemoMode
    let home = OffGridCityItem(name: s.activeCityName, tzName: s.activeCityTz, offsetLabel: s.activeCityOffset)

    HStack(spacing: 14) {
      // Left: Hero Fumé Dial + Editorial Metadata + Connection Status
      HStack(spacing: 14) {
        OffGridMiniDialView(
          palette: p,
          date: entry.date,
          timeZone: s.timeZone,
          size: 74
        )
        .opacity(isActive ? 1.0 : 0.62)
        .shadow(color: isActive ? p.accent.opacity(0.42) : .clear, radius: 10, x: 0, y: 0)

        VStack(alignment: .leading, spacing: 4) {
          Text("OFF-GRID+")
            .font(.system(size: 9, weight: .bold, design: .rounded))
            .tracking(1.2)
            .foregroundColor(isActive ? p.accent : OffGridFumePalette.muted)

          Text(home.name)
            .font(.system(size: 16, weight: .bold, design: .rounded))
            .foregroundColor(OffGridFumePalette.text)
            .lineLimit(1)
            .minimumScaleFactor(0.75)

          Text(home.offsetLabel)
            .font(.system(size: 10.5, weight: .medium, design: .monospaced))
            .foregroundColor(OffGridFumePalette.muted)
            .lineLimit(1)

          OffGridConnectionBadge(snapshot: s, palette: p, compact: false)
            .padding(.top, 3)
        }
      }
      .frame(maxWidth: .infinity, alignment: .leading)

      // Right: Dedicated Concentric Voice Action Card (dynamic Voice AI / Voice)
      if isActive {
        Link(destination: URL(string: "offgridplus://voice")!) {
          VStack(spacing: 5) {
            Image(systemName: "waveform")
              .font(.system(size: 24, weight: .bold))
              .foregroundColor(p.accent)
            Text(s.aiConfigured ? "Voice AI" : "Voice")
              .font(.system(size: 13, weight: .bold, design: .rounded))
              .foregroundColor(OffGridFumePalette.text)
            Text(s.aiConfigured ? "Speak" : "On-Device")
              .font(.system(size: 9.5, weight: .medium, design: .rounded))
              .foregroundColor(OffGridFumePalette.muted)
          }
          .frame(width: 102)
          .frame(maxHeight: .infinity)
          .background(
            LinearGradient(
              colors: [p.accent.opacity(0.28), p.accent2.opacity(0.15)],
              startPoint: .topLeading,
              endPoint: .bottomTrailing
            )
          )
          .overlay(
            RoundedRectangle(cornerRadius: 18)
              .stroke(p.accent.opacity(0.55), lineWidth: 1)
          )
          .clipShape(RoundedRectangle(cornerRadius: 18))
        }
      } else {
        VStack(spacing: 5) {
          Image(systemName: "waveform.slash")
            .font(.system(size: 20, weight: .semibold))
            .foregroundColor(OffGridFumePalette.muted.opacity(0.5))
          Text(s.aiConfigured ? "Voice AI" : "Voice")
            .font(.system(size: 12, weight: .bold, design: .rounded))
            .foregroundColor(OffGridFumePalette.muted.opacity(0.55))
          Text("NO WATCH")
            .font(.system(size: 8.2, weight: .bold, design: .rounded))
            .tracking(0.6)
            .foregroundColor(Color(hex: 0xF87171).opacity(0.88))
            .padding(.horizontal, 7)
            .padding(.vertical, 2)
            .background(Color(hex: 0xF87171).opacity(0.14))
            .clipShape(Capsule())
        }
        .frame(width: 102)
        .frame(maxHeight: .infinity)
        .background(Color.white.opacity(0.035))
        .overlay(
          RoundedRectangle(cornerRadius: 18)
            .stroke(Color.white.opacity(0.10), lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 18))
      }
    }
    .padding(16)
    .widgetURL(URL(string: isActive ? "offgridplus://quick" : "offgridplus://connect"))
  }
}

// MARK: - Lock Screen Complications (Circular / Rectangular / Inline)

private struct OffGridCircularLockScreenView: View {
  let entry: OffGridWidgetEntry

  var body: some View {
    let s = entry.snapshot
    let isActive = s.isConnected || s.isDemoMode
    ZStack {
      AccessoryWidgetBackground()
      VStack(spacing: 1.5) {
        OffGridMiniDialView(
          palette: s.palette,
          date: entry.date,
          timeZone: s.timeZone,
          size: 34,
          monochrome: true
        )
        .opacity(isActive ? 1.0 : 0.65)
        Text(
          isActive
            ? (s.batteryPercent.map { "\($0)%" } ?? "ON")
            : "OFF"
        )
          .font(.system(size: 9, weight: .bold, design: .monospaced))
          .minimumScaleFactor(0.75)
          .lineLimit(1)
      }
    }
    .widgetURL(URL(string: isActive ? "offgridplus://quick" : "offgridplus://connect"))
  }
}

private struct OffGridRectangularLockScreenView: View {
  let entry: OffGridWidgetEntry

  var body: some View {
    let s = entry.snapshot
    let home = OffGridCityItem(name: s.activeCityName, tzName: s.activeCityTz, offsetLabel: s.activeCityOffset)
    let isActive = s.isConnected || s.isDemoMode
    let statusText: String = {
      if s.isDemoMode {
        return s.batteryPercent.map { "DEMO · \($0)%" } ?? "DEMO"
      }
      if isActive {
        return s.batteryPercent.map { "CONNECTED · \($0)%" } ?? "CONNECTED"
      }
      return "WATCH DISCONNECTED"
    }()

    VStack(alignment: .leading, spacing: 3) {
      HStack(spacing: 4) {
        Image(systemName: isActive ? "dot.radiowaves.left.and.right" : "antenna.radiowaves.left.and.right.slash")
          .font(.system(size: 10, weight: .bold))
        Text("OFF-GRID+")
          .font(.system(size: 10, weight: .bold, design: .rounded))
          .tracking(0.8)
      }
      Text("\(home.name) · \(home.offsetLabel)")
        .font(.system(size: 13.5, weight: .bold, design: .rounded))
        .lineLimit(1)
      Text(statusText)
        .font(.system(size: 11, weight: .semibold, design: .monospaced))
        .lineLimit(1)
    }
    .widgetURL(URL(string: isActive ? "offgridplus://quick" : "offgridplus://connect"))
  }
}

private struct OffGridInlineLockScreenView: View {
  let entry: OffGridWidgetEntry

  var body: some View {
    let s = entry.snapshot
    let isActive = s.isConnected || s.isDemoMode
    let text: String = {
      if isActive {
        if let pct = s.batteryPercent {
          return "\(s.activeCityName) · Connected \(pct)%"
        }
        return "\(s.activeCityName) · Connected"
      }
      return "\(s.activeCityName) · Not Connected"
    }()
    Label(text, systemImage: isActive ? "dot.radiowaves.left.and.right" : "antenna.radiowaves.left.and.right.slash")
      .widgetURL(URL(string: isActive ? "offgridplus://quick" : "offgridplus://connect"))
  }
}

// MARK: - Helpers

private extension WidgetConfiguration {
  func offGridDisableDefaultMargins() -> some WidgetConfiguration {
    if #available(iOS 17.0, *) {
      return self.contentMarginsDisabled()
    } else {
      return self
    }
  }
}

private extension View {
  @ViewBuilder
  func offGridGlassBackground(palette: OffGridFumePalette, isActive: Bool) -> some View {
    let bg = ZStack {
      LinearGradient(
        colors: [
          OffGridFumePalette.bg,
          (isActive ? palette.dial2 : OffGridFumePalette.card).opacity(0.88),
          OffGridFumePalette.card,
        ],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
      )
      RadialGradient(
        colors: [
          (isActive ? palette.accent : Color(hex: 0xF87171)).opacity(isActive ? 0.18 : 0.10),
          Color.clear,
        ],
        center: .topLeading,
        startRadius: 4,
        endRadius: 155
      )
    }

    if #available(iOS 17.0, *) {
      self.containerBackground(for: .widget) { bg }
    } else {
      self.background(bg)
    }
  }

  @ViewBuilder
  func offGridAccessoryBackground() -> some View {
    if #available(iOS 17.0, *) {
      self.containerBackground(for: .widget) { Color.clear }
    } else {
      self
    }
  }
}
