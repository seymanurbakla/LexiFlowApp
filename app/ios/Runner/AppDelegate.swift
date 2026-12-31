import AVFoundation
import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private let speech = SpeechPlayer()

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    let channel = FlutterMethodChannel(
      name: "lexiflow/speech",
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    )
    channel.setMethodCallHandler { [speech] call, result in
      switch call.method {
      case "speak":
        let arguments = call.arguments as? [String: String]
        speech.speak(arguments?["text"] ?? "", accent: arguments?["accent"] ?? "en-US")
        result(nil)
      case "stop":
        speech.stop()
        result(nil)
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }
}

private final class SpeechPlayer: NSObject, AVSpeechSynthesizerDelegate {
  // Loading a voice for the first time is slow, so it must not block the screen.
  private let queue = DispatchQueue(label: "lexiflow.speech", qos: .userInitiated)
  private lazy var synthesizer: AVSpeechSynthesizer = {
    let synthesizer = AVSpeechSynthesizer()
    synthesizer.delegate = self
    return synthesizer
  }()

  func speak(_ text: String, accent: String) {
    queue.async { [self] in
      synthesizer.stopSpeaking(at: .immediate)
      // Speech must be heard even when the phone is in silent mode.
      let session = AVAudioSession.sharedInstance()
      try? session.setCategory(.playback, mode: .spokenAudio, options: .duckOthers)
      try? session.setActive(true)
      let utterance = AVSpeechUtterance(string: text)
      utterance.voice = AVSpeechSynthesisVoice(language: accent)
      utterance.rate = 0.45
      synthesizer.speak(utterance)
    }
  }

  func stop() {
    queue.async { [self] in _ = synthesizer.stopSpeaking(at: .immediate) }
  }

  /// Gives the sound back to music or a podcast that was playing.
  func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
    queue.async {
      guard !synthesizer.isSpeaking else { return }
      try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    }
  }
}
