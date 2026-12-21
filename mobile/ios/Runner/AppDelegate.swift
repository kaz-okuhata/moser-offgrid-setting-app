import AVFoundation
import Flutter
import Speech
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private let audioEngine = AVAudioEngine()
  private var recognitionRequest: SFSpeechAudioBufferRecognitionRequest?
  private var recognitionTask: SFSpeechRecognitionTask?
  private var silenceTimer: Timer?
  private var pendingResult: FlutterResult?
  private var latestTranscript: String = ""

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
    guard let recognizer = SFSpeechRecognizer(locale: Locale(identifier: localeId)),
          recognizer.isAvailable else {
      result(FlutterError(code: "UNAVAILABLE", message: "Speech recognizer unavailable", details: nil))
      return
    }

    do {
      let session = AVAudioSession.sharedInstance()
      try session.setCategory(.playAndRecord, mode: .measurement, options: [.duckOthers, .defaultToSpeaker])
      try session.setActive(true, options: .notifyOthersOnDeactivation)

      let req = SFSpeechAudioBufferRecognitionRequest()
      req.shouldReportPartialResults = true
      recognitionRequest = req
      pendingResult = result
      latestTranscript = ""

      let inputNode = audioEngine.inputNode
      let format = inputNode.outputFormat(forBus: 0)
      inputNode.removeTap(onBus: 0)
      inputNode.installTap(onBus: 0, bufferSize: 1024, format: format) { buffer, _ in
        req.append(buffer)
      }

      audioEngine.prepare()
      try audioEngine.start()

      // Auto-stop after 10s max or 1.8s silence after speech starts
      silenceTimer = Timer.scheduledTimer(withTimeInterval: 8.0, repeats: false) { [weak self] _ in
        self?.finishListening()
      }

      recognitionTask = recognizer.recognitionTask(with: req) { [weak self] res, err in
        guard let self else { return }
        if let res {
          self.latestTranscript = res.bestTranscription.formattedString
          self.silenceTimer?.invalidate()
          self.silenceTimer = Timer.scheduledTimer(withTimeInterval: 1.6, repeats: false) { [weak self] _ in
            self?.finishListening()
          }
          if res.isFinal {
            self.finishListening()
          }
        } else if err != nil {
          self.finishListening()
        }
      }
    } catch {
      finishListening()
      result(FlutterError(code: "AUDIO_ERR", message: error.localizedDescription, details: nil))
    }
  }

  private func finishListening() {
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
