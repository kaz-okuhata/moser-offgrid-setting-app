import Foundation

#if canImport(ActivityKit)
import ActivityKit

@available(iOS 16.2, *)
public struct OffGridAlarmAttributes: ActivityAttributes {
  public struct ContentState: Codable, Hashable {
    public var startedAt: Date
    public var targetDate: Date
    public var themeId: String
    public var cityLabel: String
    public var cityTz: String
    public var alarmTimeText: String
    public var minutesSet: Int
    public var presetLabel: String?

    public init(
      startedAt: Date = Date(),
      targetDate: Date,
      themeId: String,
      cityLabel: String,
      cityTz: String,
      alarmTimeText: String,
      minutesSet: Int,
      presetLabel: String? = nil
    ) {
      self.startedAt = startedAt
      self.targetDate = targetDate
      self.themeId = themeId
      self.cityLabel = cityLabel
      self.cityTz = cityTz
      self.alarmTimeText = alarmTimeText
      self.minutesSet = minutesSet
      self.presetLabel = presetLabel
    }
  }

  public var alarmSlot: Int

  public init(alarmSlot: Int = 2) {
    self.alarmSlot = alarmSlot
  }
}
#endif
