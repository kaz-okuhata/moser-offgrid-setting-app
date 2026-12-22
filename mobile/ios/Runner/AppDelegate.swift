import AVFoundation
import Flutter
import Speech
import StoreKit
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private var voiceChannel: FlutterMethodChannel?
  private var tipJarChannel: FlutterMethodChannel?
  private var transactionUpdatesTask: Task<Void, Never>?
  private let audioEngine = AVAudioEngine()
  private var recognitionRequest: SFSpeechAudioBufferRecognitionRequest?
  private var recognitionTask: SFSpeechRecognitionTask?
  private var silenceTimer: Timer?
  private var pendingResult: FlutterResult?
  private var latestTranscript: String = ""
  private var lastLevelTime: TimeInterval = 0

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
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
  }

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
