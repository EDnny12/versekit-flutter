import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "FindingPhotoTemporaryFiles") {
      FindingPhotoTemporaryFiles.register(with: registrar)
    }
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "TransparencyBridge") {
      TransparencyBridge.register(with: registrar)
    }
  }
}

final class TransparencyBridge: NSObject, FlutterStreamHandler {
  private var sink: FlutterEventSink?
  private var observer: NSObjectProtocol?

  static func register(with registrar: FlutterPluginRegistrar) {
    let bridge = TransparencyBridge()
    let channel = FlutterEventChannel(name: "versekit/reduce_transparency", binaryMessenger: registrar.messenger())
    channel.setStreamHandler(bridge)
    registrar.publish(bridge)
  }

  func onListen(withArguments arguments: Any?, eventSink events: @escaping FlutterEventSink) -> FlutterError? {
    sink = events
    events(UIAccessibility.isReduceTransparencyEnabled)
    observer = NotificationCenter.default.addObserver(
      forName: UIAccessibility.reduceTransparencyStatusDidChangeNotification,
      object: nil, queue: .main
    ) { [weak self] _ in self?.sink?(UIAccessibility.isReduceTransparencyEnabled) }
    return nil
  }

  func onCancel(withArguments arguments: Any?) -> FlutterError? {
    if let observer = observer { NotificationCenter.default.removeObserver(observer) }
    observer = nil
    sink = nil
    return nil
  }
}

// Only the exact temporary file returned by image_picker_ios is eligible.
final class FindingPhotoTemporaryFiles: NSObject {
  static func register(with registrar: FlutterPluginRegistrar) {
    let channel = FlutterMethodChannel(name: "versekit/finding_photo_temporary", binaryMessenger: registrar.messenger())
    channel.setMethodCallHandler { call, result in
      guard call.method == "remove", let path = call.arguments as? String else {
        result(FlutterMethodNotImplemented)
        return
      }
      DispatchQueue.global(qos: .utility).async {
        removePickerFile(path, temporaryDirectory: NSTemporaryDirectory())
        DispatchQueue.main.async { result(nil) }
      }
    }
  }

  static func removePickerFile(_ path: String, temporaryDirectory: String) {
    let temporary = URL(fileURLWithPath: temporaryDirectory, isDirectory: true).resolvingSymlinksInPath().standardizedFileURL
    let file = URL(fileURLWithPath: path).standardizedFileURL
    guard file.lastPathComponent.hasPrefix("image_picker_"),
          file.deletingLastPathComponent().resolvingSymlinksInPath().standardizedFileURL == temporary,
          let attributes = try? FileManager.default.attributesOfItem(atPath: file.path),
          attributes[.type] as? FileAttributeType == .typeRegular else { return }
    try? FileManager.default.removeItem(at: file)
  }
}
