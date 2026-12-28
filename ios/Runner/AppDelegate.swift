import AVFoundation
import Flutter
import UIKit
import UserNotifications

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    UNUserNotificationCenter.current().delegate = self
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "BmiSounds") {
      SoundEffects.register(with: registrar)
    }
  }
}

private final class SoundEffects: NSObject, FlutterPlugin {
  private var players: [String: AVAudioPlayer] = [:]
  private var current: AVAudioPlayer?

  static func register(with registrar: FlutterPluginRegistrar) {
    let channel = FlutterMethodChannel(name: "bmi/sounds", binaryMessenger: registrar.messenger())
    registrar.addMethodCallDelegate(SoundEffects(), channel: channel)
  }

  func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    switch call.method {
    case "prepare":
      // Ambient playback respects the silent switch and mixes with other apps.
      do {
        try AVAudioSession.sharedInstance().setCategory(.ambient, mode: .default)
      } catch {
        result(FlutterError(code: "audio_session", message: nil, details: nil))
        return
      }
      for name in call.arguments as? [String] ?? [] {
        let path = FlutterDartProject.lookupKey(forAsset: "assets/sounds/\(name).wav")
        guard let url = Bundle.main.url(forResource: path, withExtension: nil),
              let player = try? AVAudioPlayer(contentsOf: url) else { continue }
        player.volume = 0.13
        player.prepareToPlay()
        players[name] = player
      }
      result(players.count)
      return
    case "play":
      guard let name = call.arguments as? String, let player = players[name] else {
        result(nil)
        return
      }
      if name != "achievement" {
        current?.stop()
        current = player
      }
      player.currentTime = 0
      result(player.play())
      return
    case "stop":
      players.values.forEach { $0.stop() }
      current = nil
      players.removeAll()
    default:
      result(FlutterMethodNotImplemented)
      return
    }
    result(nil)
  }
}
