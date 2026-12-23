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

      return DynamicIsland {
        DynamicIslandExpandedRegion(.leading) {
          HStack(spacing: 10) {
            OffGridMiniDialView(
              palette: palette,
              date: context.state.targetDate,
              timeZone: tz,
              size: 42
            )
            VStack(alignment: .leading, spacing: 2) {
              Text("OFF-GRID+")
                .font(.system(size: 10, weight: .bold, design: .rounded))
                .tracking(1.1)
                .foregroundColor(palette.accent)
              Text(context.state.cityLabel)
                .font(.system(size: 11, weight: .semibold))
                .foregroundColor(OffGridFumePalette.muted)
                .lineLimit(1)
            }
          }
          .padding(.leading, 4)
        }

        DynamicIslandExpandedRegion(.trailing) {
          VStack(alignment: .trailing, spacing: 3) {
            Text(context.state.alarmTimeText)
              .font(.system(size: 17, weight: .bold, design: .monospaced))
              .foregroundColor(OffGridFumePalette.text)
            Text(badgeTag)
              .font(.system(size: 10, weight: .semibold, design: .rounded))
              .foregroundColor(palette.accent)
              .padding(.horizontal, 6)
              .padding(.vertical, 2)
              .background(palette.accent.opacity(0.18))
              .clipShape(Capsule())
          }
          .padding(.trailing, 4)
        }

        DynamicIslandExpandedRegion(.bottom) {
          VStack(spacing: 6) {
            HStack {
              Text(
                (context.state.presetLabel?.isEmpty == false)
                  ? "ALARM 2 · \(context.state.presetLabel!.uppercased())"
                  : "ALARM 2"
              )
                .font(.system(size: 11, weight: .semibold, design: .rounded))
                .foregroundColor(OffGridFumePalette.muted)
              Spacer()
              if expired {
                Text("DONE")
                  .font(.system(size: 18, weight: .bold, design: .rounded))
                  .foregroundColor(OffGridFumePalette.muted)
              } else {
                Text(timerInterval: startDate...endDate, countsDown: true)
                  .font(.system(size: 22, weight: .bold, design: .monospaced))
                  .monospacedDigit()
                  .foregroundColor(palette.accent)
                  .multilineTextAlignment(.trailing)
              }
            }
            ProgressView(
              timerInterval: startDate...endDate,
              countsDown: true
            ) {
              EmptyView()
            } currentValueLabel: {
              EmptyView()
            }
            .tint(palette.accent)
          }
          .padding(.horizontal, 6)
          .padding(.bottom, 4)
        }
      } compactLeading: {
        OffGridMiniDialView(
          palette: palette,
          date: context.state.targetDate,
          timeZone: tz,
          size: 22
        )
      } compactTrailing: {
        if expired {
          Text("DONE")
            .font(.system(size: 11, weight: .bold, design: .rounded))
            .foregroundColor(OffGridFumePalette.muted)
        } else {
          Text(timerInterval: startDate...endDate, countsDown: true)
            .font(.system(size: 13, weight: .bold, design: .monospaced))
            .monospacedDigit()
            .foregroundColor(palette.accent)
            .frame(maxWidth: 52, alignment: .trailing)
        }
      } minimal: {
        OffGridMiniDialView(
          palette: palette,
          date: context.state.targetDate,
          timeZone: tz,
          size: 22
        )
      }
      .widgetURL(URL(string: "offgridplus://quick"))
      .keylineTint(palette.accent)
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
          palette.dial2.opacity(0.92),
          OffGridFumePalette.card,
        ],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
      )

      VStack(spacing: 10) {
        HStack(spacing: 12) {
          OffGridMiniDialView(
            palette: palette,
            date: state.targetDate,
            timeZone: tz,
            size: 48
          )
          .shadow(color: palette.accent.opacity(0.35), radius: 8, x: 0, y: 0)

          VStack(alignment: .leading, spacing: 3) {
            HStack(spacing: 6) {
              Text("OFF-GRID+")
                .font(.system(size: 10, weight: .bold, design: .rounded))
                .tracking(1.2)
                .foregroundColor(palette.accent)
              Text(presetTag)
                .font(.system(size: 9, weight: .bold, design: .rounded))
                .foregroundColor(palette.accent)
                .padding(.horizontal, 5)
                .padding(.vertical, 1.5)
                .background(palette.accent.opacity(0.18))
                .clipShape(Capsule())
            }
            Text("\(state.cityLabel) · \(state.alarmTimeText)")
              .font(.system(size: 13, weight: .semibold, design: .rounded))
              .foregroundColor(OffGridFumePalette.text)
              .lineLimit(1)
            Text("Quick Alarm 2 (+\(state.minutesSet)m)")
              .font(.system(size: 11, weight: .medium))
              .foregroundColor(OffGridFumePalette.muted)
          }

          Spacer(minLength: 4)

          if expired {
            Text("DONE")
              .font(.system(size: 18, weight: .bold, design: .rounded))
              .foregroundColor(OffGridFumePalette.muted)
          } else {
            Text(timerInterval: startDate...endDate, countsDown: true)
              .font(.system(size: 24, weight: .bold, design: .monospaced))
              .monospacedDigit()
              .foregroundColor(palette.accent)
              .multilineTextAlignment(.trailing)
          }
        }

        ProgressView(
          timerInterval: startDate...endDate,
          countsDown: true
        ) {
          EmptyView()
        } currentValueLabel: {
          EmptyView()
        }
        .tint(palette.accent)
      }
      .padding(.horizontal, 16)
      .padding(.vertical, 13)
    }
  }
}
