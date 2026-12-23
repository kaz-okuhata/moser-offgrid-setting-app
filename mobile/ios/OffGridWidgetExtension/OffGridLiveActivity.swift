import ActivityKit
import SwiftUI
import WidgetKit

@available(iOS 16.2, *)
struct OffGridLiveActivity: Widget {
  var body: some WidgetConfiguration {
    ActivityConfiguration(for: OffGridAlarmAttributes.self) { context in
      OffGridLockScreenLiveActivityView(state: context.state, isStale: context.isStale)
        .widgetURL(URL(string: "offgridplus://quick"))
        .activityBackgroundTint(OffGridFumePalette.bg)
        .activitySystemActionForegroundColor(OffGridFumePalette.forTheme(context.state.themeId).accent)
    } dynamicIsland: { context in
      let palette = OffGridFumePalette.forTheme(context.state.themeId)
      let tz = TimeZone(identifier: context.state.cityTz) ?? .current
      let startDate = context.state.startedAt
      let endDate = max(startDate.addingTimeInterval(1), context.state.targetDate)
      let expired = context.isStale || Date() >= context.state.targetDate
      let badgeTag = (context.state.presetLabel?.isEmpty == false)
        ? "\(context.state.presetLabel!.uppercased()) · +\(context.state.minutesSet)m"
        : "ONCE · +\(context.state.minutesSet)m"
      let bottomLabel = (context.state.presetLabel?.isEmpty == false)
        ? "ALARM 2 · \(context.state.presetLabel!.uppercased())"
        : "CALIBRE D10 · ALARM 2"

      return DynamicIsland {
        DynamicIslandExpandedRegion(.leading) {
          HStack(spacing: 11) {
            OffGridBezelProgressDial(
              palette: palette,
              targetDate: context.state.targetDate,
              timeZone: tz,
              startDate: startDate,
              endDate: endDate,
              expired: expired,
              outerSize: 48,
              dialSize: 34,
              showAura: true
            )

            VStack(alignment: .leading, spacing: 2) {
              Text("OFF-GRID+")
                .font(.system(size: 9.5, weight: .bold, design: .rounded))
                .tracking(1.4)
                .foregroundColor(palette.accent)
              Text(context.state.cityLabel)
                .font(.system(size: 13, weight: .bold, design: .rounded))
                .foregroundColor(OffGridFumePalette.text)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
            }
          }
          .padding(.leading, 4)
        }

        DynamicIslandExpandedRegion(.trailing) {
          VStack(alignment: .trailing, spacing: 4) {
            HStack(spacing: 4) {
              Image(systemName: "bell.fill")
                .font(.system(size: 9.5, weight: .bold))
                .foregroundColor(palette.accent.opacity(0.9))
              Text(context.state.alarmTimeText)
                .font(.system(size: 18, weight: .bold, design: .monospaced))
                .foregroundColor(OffGridFumePalette.text)
            }

            Text(badgeTag)
              .font(.system(size: 9.5, weight: .bold, design: .rounded))
              .tracking(0.4)
              .foregroundColor(palette.accent)
              .padding(.horizontal, 7)
              .padding(.vertical, 2.5)
              .background(palette.accent.opacity(0.16))
              .overlay(
                Capsule()
                  .stroke(palette.accent.opacity(0.42), lineWidth: 0.7)
              )
              .clipShape(Capsule())
          }
          .padding(.trailing, 4)
        }

        DynamicIslandExpandedRegion(.bottom) {
          VStack(spacing: 7) {
            HStack(alignment: .lastTextBaseline) {
              HStack(spacing: 5) {
                Circle()
                  .fill(expired ? OffGridFumePalette.muted : palette.accent)
                  .frame(width: 5, height: 5)
                  .shadow(color: expired ? .clear : palette.accent.opacity(0.9), radius: 3)
                Text(bottomLabel)
                  .font(.system(size: 9.5, weight: .bold, design: .rounded))
                  .tracking(1.1)
                  .foregroundColor(OffGridFumePalette.muted)
                  .lineLimit(1)
              }

              Spacer(minLength: 8)

              if expired {
                Text("DONE")
                  .font(.system(size: 20, weight: .bold, design: .rounded))
                  .tracking(1.2)
                  .foregroundColor(OffGridFumePalette.muted)
              } else {
                Text(timerInterval: startDate...endDate, countsDown: true)
                  .font(.system(size: 26, weight: .bold, design: .monospaced))
                  .monospacedDigit()
                  .foregroundColor(palette.accent)
                  .shadow(color: palette.accent.opacity(0.42), radius: 8, x: 0, y: 0)
                  .multilineTextAlignment(.trailing)
              }
            }

            OffGridChronographScaleBar(
              startDate: startDate,
              endDate: endDate,
              palette: palette,
              expired: expired
            )
          }
          .padding(.horizontal, 8)
          .padding(.top, 2)
          .padding(.bottom, 4)
        }
      } compactLeading: {
        OffGridBezelProgressDial(
          palette: palette,
          targetDate: context.state.targetDate,
          timeZone: tz,
          startDate: startDate,
          endDate: endDate,
          expired: expired,
          outerSize: 24,
          dialSize: 16,
          showAura: false
        )
        .padding(.leading, 1)
      } compactTrailing: {
        if expired {
          Text("DONE")
            .font(.system(size: 11, weight: .bold, design: .rounded))
            .foregroundColor(OffGridFumePalette.muted)
        } else {
          HStack(spacing: 4) {
            Circle()
              .fill(palette.accent)
              .frame(width: 4, height: 4)
              .shadow(color: palette.accent.opacity(0.9), radius: 2.5)
            Text(timerInterval: startDate...endDate, countsDown: true)
              .font(.system(size: 13, weight: .bold, design: .monospaced))
              .monospacedDigit()
              .foregroundColor(palette.accent)
              .frame(maxWidth: 50, alignment: .trailing)
          }
        }
      } minimal: {
        OffGridBezelProgressDial(
          palette: palette,
          targetDate: context.state.targetDate,
          timeZone: tz,
          startDate: startDate,
          endDate: endDate,
          expired: expired,
          outerSize: 24,
          dialSize: 16,
          showAura: false
        )
      }
      .widgetURL(URL(string: "offgridplus://quick"))
      .keylineTint(palette.accent)
    }
  }
}

// MARK: - Horological Live Activity Components

@available(iOS 16.2, *)
private struct OffGridBezelProgressDial: View {
  let palette: OffGridFumePalette
  let targetDate: Date
  let timeZone: TimeZone
  let startDate: Date
  let endDate: Date
  let expired: Bool
  let outerSize: CGFloat
  let dialSize: CGFloat
  let showAura: Bool

  var body: some View {
    ZStack {
      if showAura {
        Circle()
          .fill(
            RadialGradient(
              colors: [
                palette.accent.opacity(expired ? 0.08 : 0.28),
                Color.clear,
              ],
              center: .center,
              startRadius: dialSize * 0.25,
              endRadius: outerSize * 0.65
            )
          )
          .frame(width: outerSize * 1.25, height: outerSize * 1.25)
      }

      // Subtle bezel track under the live countdown ring
      Circle()
        .stroke(Color.white.opacity(0.12), lineWidth: outerSize >= 40 ? 2.2 : 1.5)
        .frame(width: outerSize - 2, height: outerSize - 2)

      // Live rotating bezel countdown ring (system-driven smooth updates)
      if expired {
        Circle()
          .stroke(OffGridFumePalette.muted.opacity(0.35), lineWidth: outerSize >= 40 ? 2.2 : 1.5)
          .frame(width: outerSize - 2, height: outerSize - 2)
      } else {
        ProgressView(
          timerInterval: startDate...endDate,
          countsDown: true
        ) {
          EmptyView()
        } currentValueLabel: {
          EmptyView()
        }
        .progressViewStyle(.circular)
        .tint(palette.accent)
        .frame(width: outerSize, height: outerSize)
      }

      OffGridMiniDialView(
        palette: palette,
        date: targetDate,
        timeZone: timeZone,
        size: dialSize
      )
      .shadow(color: palette.accent.opacity(showAura ? 0.35 : 0.2), radius: showAura ? 6 : 2)
    }
    .frame(width: outerSize, height: outerSize)
  }
}

@available(iOS 16.2, *)
private struct OffGridChronographScaleBar: View {
  let startDate: Date
  let endDate: Date
  let palette: OffGridFumePalette
  let expired: Bool

  var body: some View {
    VStack(spacing: 3) {
      // Fine horological scale ticks above the progress track
      HStack(alignment: .bottom, spacing: 0) {
        ForEach(0..<21, id: \.self) { idx in
          let isMajor = idx % 5 == 0
          RoundedRectangle(cornerRadius: 0.5)
            .fill(
              isMajor
                ? palette.accent.opacity(expired ? 0.25 : 0.65)
                : Color.white.opacity(0.20)
            )
            .frame(width: isMajor ? 1.2 : 0.8, height: isMajor ? 5.5 : 3.0)
          if idx < 20 {
            Spacer(minLength: 0)
          }
        }
      }
      .padding(.horizontal, 1)

      // Live countdown track
      if expired {
        Capsule()
          .fill(Color.white.opacity(0.12))
          .frame(height: 4)
      } else {
        ProgressView(
          timerInterval: startDate...endDate,
          countsDown: true
        ) {
          EmptyView()
        } currentValueLabel: {
          EmptyView()
        }
        .tint(palette.accent)
        .shadow(color: palette.accent.opacity(0.45), radius: 4, x: 0, y: 0)
      }
    }
  }
}

@available(iOS 16.2, *)
private struct OffGridLockScreenLiveActivityView: View {
  let state: OffGridAlarmAttributes.ContentState
  let isStale: Bool

  var body: some View {
    let palette = OffGridFumePalette.forTheme(state.themeId)
    let tz = TimeZone(identifier: state.cityTz) ?? .current
    let startDate = state.startedAt
    let endDate = max(startDate.addingTimeInterval(1), state.targetDate)
    let expired = isStale || Date() >= state.targetDate
    let presetTag = (state.presetLabel?.isEmpty == false)
      ? state.presetLabel!.uppercased()
      : "ONCE"

    ZStack {
      LinearGradient(
        colors: [
          OffGridFumePalette.bg,
          palette.dial2.opacity(0.95),
          OffGridFumePalette.card,
        ],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
      )

      RadialGradient(
        colors: [
          palette.accent.opacity(0.22),
          Color.clear,
        ],
        center: .topLeading,
        startRadius: 6,
        endRadius: 210
      )

      VStack(spacing: 10) {
        HStack(spacing: 13) {
          OffGridBezelProgressDial(
            palette: palette,
            targetDate: state.targetDate,
            timeZone: tz,
            startDate: startDate,
            endDate: endDate,
            expired: expired,
            outerSize: 52,
            dialSize: 36,
            showAura: true
          )

          VStack(alignment: .leading, spacing: 3) {
            HStack(spacing: 6) {
              Text("OFF-GRID+")
                .font(.system(size: 9.5, weight: .bold, design: .rounded))
                .tracking(1.3)
                .foregroundColor(palette.accent)
              Text(presetTag)
                .font(.system(size: 8.5, weight: .bold, design: .rounded))
                .tracking(0.4)
                .foregroundColor(palette.accent)
                .padding(.horizontal, 6)
                .padding(.vertical, 1.5)
                .background(palette.accent.opacity(0.16))
                .overlay(
                  Capsule()
                    .stroke(palette.accent.opacity(0.42), lineWidth: 0.6)
                )
                .clipShape(Capsule())
            }

            HStack(spacing: 5) {
              Text(state.cityLabel)
                .font(.system(size: 13.5, weight: .bold, design: .rounded))
                .foregroundColor(OffGridFumePalette.text)
                .lineLimit(1)
              Text("·")
                .foregroundColor(OffGridFumePalette.muted)
              Image(systemName: "bell.fill")
                .font(.system(size: 9, weight: .bold))
                .foregroundColor(palette.accent.opacity(0.85))
              Text(state.alarmTimeText)
                .font(.system(size: 13.5, weight: .bold, design: .monospaced))
                .foregroundColor(OffGridFumePalette.text)
            }

            Text("CALIBRE D10 · ALARM 2 (+\(state.minutesSet)m)")
              .font(.system(size: 9.5, weight: .semibold, design: .rounded))
              .tracking(0.6)
              .foregroundColor(OffGridFumePalette.muted)
              .lineLimit(1)
          }

          Spacer(minLength: 4)

          if expired {
            Text("DONE")
              .font(.system(size: 18, weight: .bold, design: .rounded))
              .tracking(1.0)
              .foregroundColor(OffGridFumePalette.muted)
          } else {
            Text(timerInterval: startDate...endDate, countsDown: true)
              .font(.system(size: 25, weight: .bold, design: .monospaced))
              .monospacedDigit()
              .foregroundColor(palette.accent)
              .shadow(color: palette.accent.opacity(0.42), radius: 8, x: 0, y: 0)
              .multilineTextAlignment(.trailing)
          }
        }

        OffGridChronographScaleBar(
          startDate: startDate,
          endDate: endDate,
          palette: palette,
          expired: expired
        )
      }
      .padding(.horizontal, 16)
      .padding(.vertical, 13)
    }
  }
}
