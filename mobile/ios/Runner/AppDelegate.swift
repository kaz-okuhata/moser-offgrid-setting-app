import AVFoundation
import CoreLocation
import Flutter
import Speech
import StoreKit
import UIKit
import UserNotifications
import WidgetKit
#if canImport(ActivityKit)
import ActivityKit
#endif

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate, CLLocationManagerDelegate {
  private static weak var sharedInstance: AppDelegate?
  private static var pendingDeepLinkURL: String?
  private static var isFlutterWidgetBridgeReady = false
  private static var hasPendingWidgetReload = false
  private static var lastReloadedSnapshot: OffGridSharedSnapshot?
  private static var lastImmediateReloadAt: TimeInterval = 0
  private static var appLaunchedAt: TimeInterval = Date().timeIntervalSince1970
  private static var pendingThemeReloadWorkItem: DispatchWorkItem?

  private var voiceChannel: FlutterMethodChannel?
  private var tipJarChannel: FlutterMethodChannel?
  private var widgetChannel: FlutterMethodChannel?
  private var transactionUpdatesTask: Task<Void, Never>?
  private var liveActivityAutoEndTask: Task<Void, Never>?
  private let audioEngine = AVAudioEngine()
  private var recognitionRequest: SFSpeechAudioBufferRecognitionRequest?
  private var recognitionTask: SFSpeechRecognitionTask?
  private var silenceTimer: Timer?
  private var pendingResult: FlutterResult?
  private var latestTranscript: String = ""
  private var lastLevelTime: TimeInterval = 0
  private var travelLocationManager: CLLocationManager?

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    AppDelegate.sharedInstance = self
    UNUserNotificationCenter.current().delegate = self
    NotificationCenter.default.addObserver(
      self,
      selector: #selector(handleSystemTimeZoneDidChange),
      name: NSNotification.Name.NSSystemTimeZoneDidChange,
      object: nil
    )
    if let defaults = OffGridAppGroup.userDefaults,
       defaults.bool(forKey: AppDelegate.travelNotifyEnabledKey) {
      self.startTravelLocationMonitoringIfAuthorized()
      if launchOptions?[.location] != nil {
        AppDelegate.checkAndNotifyTimezoneChange(allowOnlyStrictlyBackground: false)
      }
    }
    AppDelegate.endExpiredLiveActivitiesIfNeeded()
    if let url = launchOptions?[.url] as? URL {
      AppDelegate.handleIncomingDeepLink(url)
    }
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  override func application(
    _ app: UIApplication,
    open url: URL,
    options: [UIApplication.OpenURLOptionsKey: Any] = [:]
  ) -> Bool {
    if url.scheme?.lowercased() == "offgridplus" {
      AppDelegate.handleIncomingDeepLink(url)
      return true
    }
    return super.application(app, open: url, options: options)
  }

  static func handleIncomingDeepLink(_ url: URL) {
    guard url.scheme?.lowercased() == "offgridplus" else { return }
    let urlString = url.absoluteString
    DispatchQueue.main.async {
      if isFlutterWidgetBridgeReady, let channel = sharedInstance?.widgetChannel {
        channel.invokeMethod("onDeepLink", arguments: urlString)
      } else {
        pendingDeepLinkURL = urlString
      }
    }
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    AppDelegate.sharedInstance = self
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)

    let channel = FlutterMethodChannel(
      name: "moser/voice",
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    )
    voiceChannel = channel
    channel.setMethodCallHandler { [weak self] call, result in
      guard let self else { return }
      switch call.method {
      case "startListening":
        let args = call.arguments as? [String: Any]
        let localeId = (args?["locale"] as? String) ?? "ja-JP"
        self.startListening(localeId: localeId, result: result)
      case "stopListening":
        self.finishListening()
        result(nil)
      default:
        result(FlutterMethodNotImplemented)
      }
    }

    let tipChannel = FlutterMethodChannel(
      name: "offgrid/tipjar",
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    )
    tipJarChannel = tipChannel
    startTransactionUpdatesListener()
    tipChannel.setMethodCallHandler { [weak self] call, result in
      guard let self else { return }
      switch call.method {
      case "fetchProducts":
        let args = call.arguments as? [String: Any]
        let ids = (args?["ids"] as? [String]) ?? []
        self.fetchTipProducts(ids: ids, result: result)
      case "purchase":
        let args = call.arguments as? [String: Any]
        guard let productId = args?["id"] as? String, !productId.isEmpty else {
          result(FlutterError(code: "INVALID_ARG", message: "Missing product id", details: nil))
          return
        }
        self.purchaseTipProduct(id: productId, result: result)
      default:
        result(FlutterMethodNotImplemented)
      }
    }

    let wChannel = FlutterMethodChannel(
      name: "offgrid/widget",
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    )
    widgetChannel = wChannel
    wChannel.setMethodCallHandler { [weak self] call, result in
      guard let self else { return }
      switch call.method {
      case "syncSnapshot":
        let args = (call.arguments as? [String: Any]) ?? [:]
        self.syncWidgetSnapshot(args: args)
        result(true)
      case "startLiveActivity":
        let args = (call.arguments as? [String: Any]) ?? [:]
        self.startOrUpdateLiveActivity(args: args, result: result)
      case "endLiveActivity":
        self.endLiveActivities(result: result)
      case "consumePendingDeepLink":
        AppDelegate.isFlutterWidgetBridgeReady = true
        let pending = AppDelegate.pendingDeepLinkURL
        AppDelegate.pendingDeepLinkURL = nil
        result(pending)
      case "getSyncedTheme":
        result(OffGridSharedSnapshot.loadIfPresent()?.theme)
      case "requestNotificationPermission":
        self.requestNotificationPermission(result: result)
      case "scheduleQuickAlarmNotification":
        let args = (call.arguments as? [String: Any]) ?? [:]
        self.scheduleQuickAlarmNotification(args: args, result: result)
      case "cancelQuickAlarmNotification":
        self.cancelQuickAlarmNotification()
        result(true)
      case "setTravelNotifyConfig":
        let args = (call.arguments as? [String: Any]) ?? [:]
        let enabled = (args["enabled"] as? Bool) ?? false
        let lang = (args["lang"] as? String) ?? "en"
        self.setTravelNotifyConfig(enabled: enabled, lang: lang)
        result(true)
      case "shareImage":
        let args = (call.arguments as? [String: Any]) ?? [:]
        guard let typed = args["bytes"] as? FlutterStandardTypedData else {
          result(false)
          return
        }
        let filename = (args["filename"] as? String) ?? "offgrid-journey.png"
        self.presentImageShareSheet(data: typed.data, filename: filename, result: result)
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }

  static func notifySyncedThemeIfNeeded() {
    guard let snap = OffGridSharedSnapshot.loadIfPresent() else { return }
    DispatchQueue.main.async {
      lastReloadedSnapshot = snap
      sharedInstance?.widgetChannel?.invokeMethod("onSyncedTheme", arguments: snap.theme)
    }
  }

  private static func triggerWidgetReload() {
    WidgetCenter.shared.reloadTimelines(ofKind: "OffGridHomeWidget")
  }

  static func flushPendingWidgetReloadIfNeeded() {
    DispatchQueue.main.async {
      pendingThemeReloadWorkItem?.cancel()
      pendingThemeReloadWorkItem = nil
      guard hasPendingWidgetReload else { return }
      hasPendingWidgetReload = false
      let current = OffGridSharedSnapshot.load()
      if let last = lastReloadedSnapshot, current.widgetVisibleEquals(last) {
        return
      }
      lastReloadedSnapshot = current
      var bgTask: UIBackgroundTaskIdentifier = .invalid
      bgTask = UIApplication.shared.beginBackgroundTask(withName: "OffGridWidgetReload") {
        if bgTask != .invalid {
          UIApplication.shared.endBackgroundTask(bgTask)
          bgTask = .invalid
        }
      }
      triggerWidgetReload()
      DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
        if bgTask != .invalid {
          UIApplication.shared.endBackgroundTask(bgTask)
          bgTask = .invalid
        }
      }
    }
  }

  // MARK: - WidgetKit & Live Activity Bridge

  private func syncWidgetSnapshot(args: [String: Any]) {
    let theme = (args["theme"] as? String) ?? "blue"
    let activeCityName = (args["activeCityName"] as? String) ?? "TOKYO"
    let activeCityTz = (args["activeCityTz"] as? String) ?? "Asia/Tokyo"
    let activeCityOffset = (args["activeCityOffset"] as? String) ?? "UTC+9"
    let nextAlarmLabel = (args["nextAlarmLabel"] as? String) ?? "NO ALARM"
    let nextAlarmTime = (args["nextAlarmTime"] as? String) ?? "--:--"
    let nextAlarmEnabled = (args["nextAlarmEnabled"] as? Bool) ?? false
    let quickOnceTargetEpoch: Double? = (args["quickOnceTargetEpoch"] as? NSNumber)?.doubleValue
    let quickOnceLabel = args["quickOnceLabel"] as? String
    let batteryPercent = (args["batteryPercent"] as? NSNumber)?.intValue
    let isConnected = (args["isConnected"] as? Bool) ?? false
    let isDemoMode = (args["isDemoMode"] as? Bool) ?? false
    let aiConfigured = (args["aiConfigured"] as? Bool) ?? false
    let forceReload = (args["forceReload"] as? Bool) ?? false

    let snapshot = OffGridSharedSnapshot(
      theme: theme,
      activeCityName: activeCityName,
      activeCityTz: activeCityTz,
      activeCityOffset: activeCityOffset,
      nextAlarmLabel: nextAlarmLabel,
      nextAlarmTime: nextAlarmTime,
      nextAlarmEnabled: nextAlarmEnabled,
      quickOnceTargetEpoch: quickOnceTargetEpoch,
      quickOnceLabel: quickOnceLabel,
      batteryPercent: batteryPercent,
      isConnected: isConnected,
      isDemoMode: isDemoMode,
      aiConfigured: aiConfigured,
      updatedAt: Date().timeIntervalSince1970
    )
    let previous = OffGridSharedSnapshot.loadIfPresent()
    let hasVisibleChange = previous.map { !snapshot.widgetVisibleEquals($0) } ?? true
    snapshot.save()
    // Suppress automatic startup sync (init() sending disconnected=false right after launch)
    // so we NEVER burn chronod's burst allowance at t=0 before the user acts.
    let isStartupAutoSync = !forceReload && (Date().timeIntervalSince1970 - AppDelegate.appLaunchedAt < 2.0)
    if isStartupAutoSync {
      if hasVisibleChange {
        AppDelegate.hasPendingWidgetReload = true
      }
      return
    }
    if hasVisibleChange || forceReload {
      // Never waste a chronod reload slot if the visible widget state is identical to
      // what we already reloaded.
      if let last = AppDelegate.lastReloadedSnapshot, snapshot.widgetVisibleEquals(last) {
        return
      }
      // Fire IMMEDIATELY (0ms) while the app is foreground (.active) for any real visible
      // change (theme, home city, connection status, battery) so XPC delivery finishes
      // before the user swipes home. Coalesce rapid follow-ups within 0.8s into one trailing reload.
      DispatchQueue.main.async {
        AppDelegate.pendingThemeReloadWorkItem?.cancel()
        AppDelegate.pendingThemeReloadWorkItem = nil
        let now = Date().timeIntervalSince1970
        if now - AppDelegate.lastImmediateReloadAt >= 0.8 {
          AppDelegate.lastImmediateReloadAt = now
          AppDelegate.lastReloadedSnapshot = snapshot
          AppDelegate.hasPendingWidgetReload = false
          AppDelegate.triggerWidgetReload()
        } else {
          AppDelegate.hasPendingWidgetReload = true
          let work = DispatchWorkItem {
            AppDelegate.pendingThemeReloadWorkItem = nil
            let latest = OffGridSharedSnapshot.load()
            if let last = AppDelegate.lastReloadedSnapshot, latest.widgetVisibleEquals(last) {
              AppDelegate.hasPendingWidgetReload = false
              return
            }
            AppDelegate.lastImmediateReloadAt = Date().timeIntervalSince1970
            AppDelegate.lastReloadedSnapshot = latest
            AppDelegate.hasPendingWidgetReload = false
            AppDelegate.triggerWidgetReload()
          }
          AppDelegate.pendingThemeReloadWorkItem = work
          DispatchQueue.main.asyncAfter(deadline: .now() + 0.8, execute: work)
        }
      }
    }

    #if canImport(ActivityKit)
    if #available(iOS 16.2, *) {
      Task {
        try? await Task.sleep(nanoseconds: 150_000_000)
        for activity in Activity<OffGridAlarmAttributes>.activities {
          var nextState = activity.content.state
          if nextState.themeId != theme || nextState.cityLabel != activeCityName {
            nextState.themeId = theme
            nextState.cityLabel = activeCityName
            nextState.cityTz = activeCityTz
            await activity.update(ActivityContent(state: nextState, staleDate: nextState.targetDate))
          }
        }
      }
    }
    #endif
  }

  private func startOrUpdateLiveActivity(args: [String: Any], result: @escaping FlutterResult) {
    #if canImport(ActivityKit)
    guard #available(iOS 16.2, *) else {
      result(false)
      return
    }
    guard ActivityAuthorizationInfo().areActivitiesEnabled else {
      result(false)
      return
    }
    guard let targetEpochMs = (args["targetEpochMs"] as? NSNumber)?.doubleValue else {
      result(false)
      return
    }
    let startDate: Date
    if let startEpochMs = (args["startEpochMs"] as? NSNumber)?.doubleValue {
      startDate = Date(timeIntervalSince1970: startEpochMs / 1000.0)
    } else {
      startDate = Date()
    }
    let targetDate = Date(timeIntervalSince1970: targetEpochMs / 1000.0)
    let theme = (args["theme"] as? String) ?? "blue"
    let cityLabel = (args["cityLabel"] as? String) ?? "TOKYO"
    let cityTz = (args["cityTz"] as? String) ?? "Asia/Tokyo"
    let alarmTimeText = (args["alarmTimeText"] as? String) ?? "--:--"
    let minutesSet = (args["minutesSet"] as? NSNumber)?.intValue ?? 1
    let presetLabel = args["presetLabel"] as? String

    let state = OffGridAlarmAttributes.ContentState(
      startedAt: startDate,
      targetDate: targetDate,
      themeId: theme,
      cityLabel: cityLabel,
      cityTz: cityTz,
      alarmTimeText: alarmTimeText,
      minutesSet: minutesSet,
      presetLabel: presetLabel
    )

    Task {
      let content = ActivityContent(state: state, staleDate: targetDate)
      let existing = Activity<OffGridAlarmAttributes>.activities
      if let first = existing.first {
        await first.update(content)
        for extra in existing.dropFirst() {
          await extra.end(nil, dismissalPolicy: .immediate)
        }
        DispatchQueue.main.async {
          self.scheduleLiveActivityAutoEnd(targetDate: targetDate)
          result(true)
        }
        return
      }
      do {
        _ = try Activity.request(
          attributes: OffGridAlarmAttributes(alarmSlot: 2),
          content: content,
          pushType: nil
        )
        DispatchQueue.main.async {
          self.scheduleLiveActivityAutoEnd(targetDate: targetDate)
          result(true)
        }
      } catch {
        DispatchQueue.main.async { result(false) }
      }
    }
    #else
    result(false)
    #endif
  }

  private func scheduleLiveActivityAutoEnd(targetDate: Date) {
    liveActivityAutoEndTask?.cancel()
    let delaySec = max(1.0, targetDate.timeIntervalSinceNow + 2.0)
    liveActivityAutoEndTask = Task {
      try? await Task.sleep(nanoseconds: UInt64(delaySec * 1_000_000_000))
      guard !Task.isCancelled else { return }
      AppDelegate.endExpiredLiveActivitiesIfNeeded()
    }
  }

  static func endExpiredLiveActivitiesIfNeeded() {
    #if canImport(ActivityKit)
    guard #available(iOS 16.2, *) else { return }
    Task {
      let now = Date()
      var endedAny = false
      for activity in Activity<OffGridAlarmAttributes>.activities {
        if activity.content.state.targetDate <= now {
          await activity.end(nil, dismissalPolicy: .immediate)
          endedAny = true
        }
      }
      if endedAny {
        WidgetCenter.shared.reloadTimelines(ofKind: "OffGridHomeWidget")
      }
    }
    #endif
  }

  private func endLiveActivities(result: @escaping FlutterResult) {
    liveActivityAutoEndTask?.cancel()
    liveActivityAutoEndTask = nil
    #if canImport(ActivityKit)
    guard #available(iOS 16.2, *) else {
      result(true)
      return
    }
    Task {
      for activity in Activity<OffGridAlarmAttributes>.activities {
        await activity.end(nil, dismissalPolicy: .immediate)
      }
      DispatchQueue.main.async { result(true) }
    }
    #else
    result(true)
    #endif
  }

  // MARK: - Local Quick Alarm Notification (Optional, Default OFF)

  private static let quickAlarmNotificationId = "offgrid_quick_alarm_2"
  private static let travelTimezoneNotificationId = "offgrid_travel_tz_notice"
  private static let travelNotifyEnabledKey = "offgrid_travel_notify_enabled"
  private static let travelNotifyLangKey = "offgrid_travel_notify_lang"
  private static let travelLastNotifiedOffsetKey = "offgrid_travel_last_notified_offset"

  private func ensureTravelLocationManager() -> CLLocationManager {
    if let existing = travelLocationManager {
      return existing
    }
    let mgr = CLLocationManager()
    mgr.delegate = self
    mgr.allowsBackgroundLocationUpdates = true
    mgr.pausesLocationUpdatesAutomatically = true
    travelLocationManager = mgr
    return mgr
  }

  private func startTravelLocationMonitoringIfAuthorized() {
    guard CLLocationManager.significantLocationChangeMonitoringAvailable() else { return }
    let mgr = ensureTravelLocationManager()
    let status = mgr.authorizationStatus
    if status == .authorizedAlways || status == .authorizedWhenInUse {
      mgr.startMonitoringSignificantLocationChanges()
    }
  }

  private func requestTravelLocationAuthorizationAndStart() {
    guard CLLocationManager.significantLocationChangeMonitoringAvailable() else { return }
    let mgr = ensureTravelLocationManager()
    switch mgr.authorizationStatus {
    case .notDetermined:
      mgr.requestAlwaysAuthorization()
    case .authorizedWhenInUse:
      mgr.requestAlwaysAuthorization()
      mgr.startMonitoringSignificantLocationChanges()
    case .authorizedAlways:
      mgr.startMonitoringSignificantLocationChanges()
    case .denied, .restricted:
      break
    @unknown default:
      break
    }
  }

  func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
    guard let defaults = OffGridAppGroup.userDefaults,
          defaults.bool(forKey: AppDelegate.travelNotifyEnabledKey) else {
      return
    }
    let status = manager.authorizationStatus
    if status == .authorizedAlways || status == .authorizedWhenInUse {
      if CLLocationManager.significantLocationChangeMonitoringAvailable() {
        manager.startMonitoringSignificantLocationChanges()
      }
    }
  }

  func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
    // Coordinates are intentionally never read, stored, or transmitted.
    // Significant Location Changes (cell-tower handover after landing) is used purely
    // as a low-power wake trigger to compare the device's OS timezone against the watch city.
    if UIApplication.shared.applicationState != .active {
      AppDelegate.checkAndNotifyTimezoneChange(allowOnlyStrictlyBackground: false)
    }
  }

  override func userNotificationCenter(
    _ center: UNUserNotificationCenter,
    willPresent notification: UNNotification,
    withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
  ) {
    completionHandler([.banner, .sound, .list])
  }

  override func userNotificationCenter(
    _ center: UNUserNotificationCenter,
    didReceive response: UNNotificationResponse,
    withCompletionHandler completionHandler: @escaping () -> Void
  ) {
    if response.notification.request.identifier == AppDelegate.travelTimezoneNotificationId,
       let url = URL(string: "offgridplus://quick") {
      AppDelegate.handleIncomingDeepLink(url)
    }
    completionHandler()
  }

  private func setTravelNotifyConfig(enabled: Bool, lang: String) {
    if let defaults = OffGridAppGroup.userDefaults {
      defaults.set(enabled, forKey: AppDelegate.travelNotifyEnabledKey)
      defaults.set(lang, forKey: AppDelegate.travelNotifyLangKey)
      if !enabled {
        defaults.removeObject(forKey: AppDelegate.travelLastNotifiedOffsetKey)
      }
      defaults.synchronize()
    }
    if enabled {
      DispatchQueue.main.async {
        self.requestTravelLocationAuthorizationAndStart()
      }
    } else {
      DispatchQueue.main.async {
        self.travelLocationManager?.stopMonitoringSignificantLocationChanges()
      }
      let center = UNUserNotificationCenter.current()
      center.removePendingNotificationRequests(withIdentifiers: [AppDelegate.travelTimezoneNotificationId])
      center.removeDeliveredNotifications(withIdentifiers: [AppDelegate.travelTimezoneNotificationId])
    }
  }

  @objc private func handleSystemTimeZoneDidChange() {
    // Strictly require .background (NOT .inactive or .active) so waking the app to open it
    // never fires a redundant notification on top of the prominent in-app Travel banner.
    AppDelegate.checkAndNotifyTimezoneChange(allowOnlyStrictlyBackground: true)
  }

  private static func checkAndNotifyTimezoneChange(allowOnlyStrictlyBackground: Bool) {
    guard let defaults = OffGridAppGroup.userDefaults,
          defaults.bool(forKey: travelNotifyEnabledKey) else {
      return
    }
    if allowOnlyStrictlyBackground && UIApplication.shared.applicationState != .background {
      return
    }
    guard let snap = OffGridSharedSnapshot.loadIfPresent() else { return }
    NSTimeZone.resetSystemTimeZone()
    let now = Date()
    let deviceTz = TimeZone.current
    let deviceOffsetSec = deviceTz.secondsFromGMT(for: now)
    let watchOffsetSec = snap.timeZone.secondsFromGMT(for: now)
    guard deviceOffsetSec != watchOffsetSec else { return }

    if defaults.object(forKey: travelLastNotifiedOffsetKey) != nil,
       defaults.integer(forKey: travelLastNotifiedOffsetKey) == deviceOffsetSec {
      return
    }
    defaults.set(deviceOffsetSec, forKey: travelLastNotifiedOffsetKey)
    defaults.synchronize()

    let sign = deviceOffsetSec < 0 ? "-" : "+"
    let absMin = abs(deviceOffsetSec) / 60
    let h = absMin / 60
    let m = absMin % 60
    let offsetStr = m == 0 ? "UTC\(sign)\(h)" : String(format: "UTC%@%d:%02d", sign, h, m)
    let lang = (defaults.string(forKey: travelNotifyLangKey) ?? "en").lowercased()

    let title: String
    let body: String
    switch lang {
    case "ja":
      title = "Off-Grid+ · タイムゾーン変更を検知"
      body = "現在地（\(offsetStr)）に合わせて時計のホーム都市（\(snap.activeCityName)）を切り替えますか？"
    case "fr":
      title = "Off-Grid+ · Fuseau horaire détecté"
      body = "Mettre à jour la ville d’origine (\(snap.activeCityName)) vers \(offsetStr) ?"
    case "de":
      title = "Off-Grid+ · Zeitzone erkannt"
      body = "Heimatstadt (\(snap.activeCityName)) auf \(offsetStr) umstellen?"
    case "it":
      title = "Off-Grid+ · Fuso orario rilevato"
      body = "Aggiornare la città Home (\(snap.activeCityName)) a \(offsetStr)?"
    case "es":
      title = "Off-Grid+ · Zona horaria detectada"
      body = "¿Cambiar la ciudad local (\(snap.activeCityName)) a \(offsetStr)?"
    default:
      title = "Off-Grid+ · Travel Detected"
      body = "Switch watch Home City (\(snap.activeCityName)) to \(offsetStr)?"
    }

    let content = UNMutableNotificationContent()
    content.title = title
    content.body = body
    content.sound = .default

    let req = UNNotificationRequest(
      identifier: travelTimezoneNotificationId,
      content: content,
      trigger: nil
    )
    UNUserNotificationCenter.current().add(req, withCompletionHandler: nil)
  }

  private func requestNotificationPermission(result: @escaping FlutterResult) {
    UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { granted, _ in
      DispatchQueue.main.async {
        result(granted)
      }
    }
  }

  private func scheduleQuickAlarmNotification(args: [String: Any], result: @escaping FlutterResult) {
    guard let targetEpochMs = (args["targetEpochMs"] as? NSNumber)?.doubleValue else {
      result(false)
      return
    }
    let title = (args["title"] as? String) ?? "Off-Grid+ Alarm 2"
    let body = (args["body"] as? String) ?? "Quick alarm time reached."
    let targetDate = Date(timeIntervalSince1970: targetEpochMs / 1000.0)
    let delay = targetDate.timeIntervalSinceNow
    guard delay > 0.5 else {
      result(false)
      return
    }

    let center = UNUserNotificationCenter.current()
    center.removePendingNotificationRequests(withIdentifiers: [AppDelegate.quickAlarmNotificationId])

    let content = UNMutableNotificationContent()
    content.title = title
    content.body = body
    content.sound = .default

    let trigger = UNTimeIntervalNotificationTrigger(timeInterval: delay, repeats: false)
    let req = UNNotificationRequest(
      identifier: AppDelegate.quickAlarmNotificationId,
      content: content,
      trigger: trigger
    )
    center.add(req) { error in
      DispatchQueue.main.async {
        result(error == nil)
      }
    }
  }

  private func cancelQuickAlarmNotification() {
    let center = UNUserNotificationCenter.current()
    center.removePendingNotificationRequests(withIdentifiers: [AppDelegate.quickAlarmNotificationId])
    center.removeDeliveredNotifications(withIdentifiers: [AppDelegate.quickAlarmNotificationId])
  }

  // MARK: - StoreKit 2 Tip Jar

  private func startTransactionUpdatesListener() {
    transactionUpdatesTask?.cancel()
    transactionUpdatesTask = Task.detached(priority: .background) {
      for await verification in Transaction.updates {
        if case .verified(let transaction) = verification {
          await transaction.finish()
        }
      }
    }
  }

  private func fetchTipProducts(ids: [String], result: @escaping FlutterResult) {
    Task {
      do {
        let products = try await Product.products(for: ids)
        let sorted = products.sorted { $0.price < $1.price }
        let payload: [[String: Any]] = sorted.map { p in
          [
            "id": p.id,
            "displayName": p.displayName,
            "displayPrice": p.displayPrice,
            "price": NSDecimalNumber(decimal: p.price).doubleValue,
          ]
        }
        DispatchQueue.main.async {
          result(payload)
        }
      } catch {
        DispatchQueue.main.async {
          result(FlutterError(code: "STOREKIT_ERR", message: error.localizedDescription, details: nil))
        }
      }
    }
  }

  private func purchaseTipProduct(id: String, result: @escaping FlutterResult) {
    Task {
      do {
        let products = try await Product.products(for: [id])
        guard let product = products.first else {
          DispatchQueue.main.async { result("not_found") }
          return
        }
        let purchaseResult = try await product.purchase()
        switch purchaseResult {
        case .success(let verification):
          switch verification {
          case .verified(let transaction):
            await transaction.finish()
            DispatchQueue.main.async { result("purchased") }
          case .unverified(_, _):
            DispatchQueue.main.async { result("unverified") }
          }
        case .userCancelled:
          DispatchQueue.main.async { result("cancelled") }
        case .pending:
          DispatchQueue.main.async { result("pending") }
        @unknown default:
          DispatchQueue.main.async { result("cancelled") }
        }
      } catch {
        DispatchQueue.main.async {
          result(FlutterError(code: "PURCHASE_ERR", message: error.localizedDescription, details: nil))
        }
      }
    }
  }

  // MARK: - Voice Recognition (SFSpeechRecognizer + RMS)

  private func startListening(localeId: String, result: @escaping FlutterResult) {
    finishListening()
    SFSpeechRecognizer.requestAuthorization { [weak self] authStatus in
      DispatchQueue.main.async {
        guard let self else { return }
        guard authStatus == .authorized else {
          result(FlutterError(code: "DENIED", message: "Speech recognition permission denied", details: nil))
          return
        }
        AVAudioSession.sharedInstance().requestRecordPermission { granted in
          DispatchQueue.main.async {
            guard granted else {
              result(FlutterError(code: "MIC_DENIED", message: "Microphone permission denied", details: nil))
              return
            }
            self.beginRecognition(localeId: localeId, result: result)
          }
        }
      }
    }
  }

  private func beginRecognition(localeId: String, result: @escaping FlutterResult) {
    let recognizer = SFSpeechRecognizer(locale: Locale(identifier: localeId))
      ?? SFSpeechRecognizer(locale: Locale(identifier: "en-US"))
    guard let recognizer, recognizer.isAvailable else {
      result(FlutterError(code: "UNAVAILABLE", message: "Speech recognizer unavailable", details: nil))
      return
    }

    do {
      let session = AVAudioSession.sharedInstance()
      try session.setCategory(.playAndRecord, mode: .default, options: [.duckOthers, .defaultToSpeaker, .allowBluetooth])
      try session.setActive(true, options: .notifyOthersOnDeactivation)

      let req = SFSpeechAudioBufferRecognitionRequest()
      req.shouldReportPartialResults = true
      recognitionRequest = req
      pendingResult = result
      latestTranscript = ""

      let inputNode = audioEngine.inputNode
      inputNode.removeTap(onBus: 0)
      let recordingFormat = inputNode.outputFormat(forBus: 0)
      let tapFormat: AVAudioFormat? = (recordingFormat.sampleRate > 0 && recordingFormat.channelCount > 0)
        ? recordingFormat
        : nil
      inputNode.installTap(onBus: 0, bufferSize: 1024, format: tapFormat) { [weak self] buffer, _ in
        req.append(buffer)
        guard let self, let channelData = buffer.floatChannelData?[0] else { return }
        let frames = Int(buffer.frameLength)
        guard frames > 0 else { return }
        let now = CACurrentMediaTime()
        if now - self.lastLevelTime < 0.04 { return }
        self.lastLevelTime = now
        var sumSq: Float = 0
        var i = 0
        while i < frames {
          let s = channelData[i]
          sumSq += s * s
          i += 2
        }
        let rms = sqrt(sumSq / Float(max(1, frames / 2)))
        let db = 20.0 * log10(max(rms, 1e-6))
        let norm = max(0.0, min(1.0, Double((db + 50.0) / 42.0)))
        DispatchQueue.main.async {
          self.voiceChannel?.invokeMethod("onLevel", arguments: norm)
        }
      }

      audioEngine.prepare()
      try audioEngine.start()

      // Main-thread RunLoop timer: max 8s wait if no speech detected
      scheduleSilenceTimer(seconds: 8.0)

      recognitionTask = recognizer.recognitionTask(with: req) { [weak self] res, err in
        DispatchQueue.main.async {
          guard let self else { return }
          if let res {
            let text = res.bestTranscription.formattedString
            if !text.isEmpty {
              self.latestTranscript = text
              self.voiceChannel?.invokeMethod("onPartial", arguments: text)
              self.scheduleSilenceTimer(seconds: 1.6)
            }
            if res.isFinal {
              self.finishListening()
            }
          } else if err != nil {
            self.finishListening()
          }
        }
      }
    } catch {
      finishListening()
      result(FlutterError(code: "AUDIO_ERR", message: error.localizedDescription, details: nil))
    }
  }

  private func scheduleSilenceTimer(seconds: TimeInterval) {
    silenceTimer?.invalidate()
    silenceTimer = Timer.scheduledTimer(withTimeInterval: seconds, repeats: false) { [weak self] _ in
      self?.finishListening()
    }
  }

  private func presentImageShareSheet(data: Data, filename: String, result: @escaping FlutterResult) {
    DispatchQueue.main.async {
      let safeName = filename.replacingOccurrences(of: "/", with: "_")
      let fileURL = FileManager.default.temporaryDirectory.appendingPathComponent(safeName)
      do {
        try data.write(to: fileURL, options: .atomic)
      } catch {
        result(false)
        return
      }
      guard let scene = UIApplication.shared.connectedScenes.first(where: { $0.activationState == .foregroundActive }) as? UIWindowScene,
            var topVC = scene.windows.first(where: { $0.isKeyWindow })?.rootViewController else {
        result(false)
        return
      }
      while let presented = topVC.presentedViewController {
        topVC = presented
      }
      let activityVC = UIActivityViewController(activityItems: [fileURL], applicationActivities: nil)
      if let popover = activityVC.popoverPresentationController {
        popover.sourceView = topVC.view
        popover.sourceRect = CGRect(x: topVC.view.bounds.midX, y: topVC.view.bounds.midY, width: 1, height: 1)
        popover.permittedArrowDirections = []
      }
      topVC.present(activityVC, animated: true) {
        result(true)
      }
    }
  }

  private func finishListening() {
    if !Thread.isMainThread {
      DispatchQueue.main.async { [weak self] in self?.finishListening() }
      return
    }
    silenceTimer?.invalidate()
    silenceTimer = nil
    if audioEngine.isRunning {
      audioEngine.stop()
      audioEngine.inputNode.removeTap(onBus: 0)
    }
    recognitionRequest?.endAudio()
    recognitionRequest = nil
    recognitionTask?.cancel()
    recognitionTask = nil
    try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    if let cb = pendingResult {
      pendingResult = nil
      cb(latestTranscript)
    }
  }
}
