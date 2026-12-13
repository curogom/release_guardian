import Cocoa
import FlutterMacOS
import AVFoundation

class MainFlutterWindow: NSWindow {
  private var gameAudio: GuardianAudio?

  override func awakeFromNib() {
    let flutterViewController = FlutterViewController()
    let windowFrame = self.frame
    self.contentViewController = flutterViewController
    self.setFrame(windowFrame, display: true)
    self.title = "릴리스 가디언"

    RegisterGeneratedPlugins(registry: flutterViewController)
    let registrar = flutterViewController.registrar(forPlugin: "ReleaseGuardianAudio")
    gameAudio = GuardianAudio(registrar: registrar)

    super.awakeFromNib()
  }
}

private final class GuardianAudio {
  private let registrar: FlutterPluginRegistrar
  private let channel: FlutterMethodChannel
  private var music: AVAudioPlayer?
  private var effects: [AVAudioPlayer] = []
  private var effectVolume: Float = 0.72
  private var muted = false

  init(registrar: FlutterPluginRegistrar) {
    self.registrar = registrar
    channel = FlutterMethodChannel(
      name: "release_guardian/audio", binaryMessenger: registrar.messenger)
    channel.setMethodCallHandler { [weak self] call, result in
      guard let self else { result(FlutterMethodNotImplemented); return }
      self.handle(call, result: result)
    }
  }

  private func player(_ name: String, ext: String = "wav") throws -> AVAudioPlayer {
    let asset = "assets/audio/\(name).\(ext)"
    let key = registrar.lookupKey(forAsset: asset)
    let bundled = Bundle.main.bundleURL
      .appendingPathComponent("Contents/Frameworks/App.framework/Resources/flutter_assets")
      .appendingPathComponent(asset)
    let url = Bundle.main.url(forResource: key, withExtension: nil) ?? bundled
    return try AVAudioPlayer(contentsOf: url)
  }

  private func mix(_ values: [String: Any]) {
    muted = values["muted"] as? Bool ?? false
    let musicVolume = Float(values["music"] as? Double ?? 0.38)
    effectVolume = Float(values["effects"] as? Double ?? 0.72)
    music?.volume = muted ? 0 : musicVolume
    for voice in effects { voice.volume = muted ? 0 : effectVolume }
  }

  private func handle(_ call: FlutterMethodCall, result: FlutterResult) {
    let values = call.arguments as? [String: Any] ?? [:]
    do {
      switch call.method {
      case "start":
        if music == nil {
          music = try player("uplink", ext: "m4a")
          music?.numberOfLoops = -1
          mix(values)
          guard music?.play() == true else {
            music = nil
            throw CocoaError(.fileReadUnknown)
          }
        }
      case "mix":
        mix(values)
      case "play":
        effects.removeAll { !$0.isPlaying }
        let validSounds: Set<String> = [
          "select", "deploy", "swap", "upgrade", "hotfix", "launch", "launchReview", "launchSandbox", "impact",
          "weak", "destroy", "breach", "wave", "victory", "defeat",
        ]
        if !muted, effects.count < 14, let sound = values["sound"] as? String,
           validSounds.contains(sound) {
          let voice = try player(sound)
          voice.pan = Float(values["pan"] as? Double ?? 0)
          voice.volume = effectVolume
          if voice.play() { effects.append(voice) }
        }
      case "dispose":
        music?.stop()
        music = nil
        for voice in effects { voice.stop() }
        effects.removeAll()
      default:
        result(FlutterMethodNotImplemented)
        return
      }
      result(nil)
    } catch {
      result(FlutterError(code: "audio", message: error.localizedDescription, details: nil))
    }
  }
}
