import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private let channelName = "com.solvzie.fess/instagram_story"

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)

    let channel = FlutterMethodChannel(
      name: channelName,
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    )
    channel.setMethodCallHandler { call, result in
      guard call.method == "shareToInstagramStory" else {
        result(FlutterMethodNotImplemented)
        return
      }
      guard
        let args = call.arguments as? [String: Any],
        let filePath = args["filePath"] as? String,
        !filePath.isEmpty
      else {
        result(FlutterError(code: "INVALID_ARGS", message: "Missing story image file path.", details: nil))
        return
      }
      let facebookAppId = (args["facebookAppId"] as? String) ?? ""
      self.shareToInstagramStory(filePath: filePath, facebookAppId: facebookAppId, result: result)
    }
  }

  private func shareToInstagramStory(
    filePath: String,
    facebookAppId: String,
    result: @escaping FlutterResult
  ) {
    let encodedAppId = facebookAppId.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
    guard let urlScheme = URL(string: "instagram-stories://share?source_application=\(encodedAppId)") else {
      result(FlutterError(code: "INVALID_URL", message: "Invalid Instagram Stories URL.", details: nil))
      return
    }

    guard UIApplication.shared.canOpenURL(urlScheme) else {
      result(FlutterError(code: "INSTAGRAM_NOT_INSTALLED", message: "Instagram belum terpasang.", details: nil))
      return
    }

    let fileURL = URL(fileURLWithPath: filePath)
    guard let imageData = try? Data(contentsOf: fileURL) else {
      result(FlutterError(code: "FILE_NOT_FOUND", message: "File gambar story tidak ditemukan.", details: nil))
      return
    }

    let pasteboardItems: [[String: Any]] = [[
      "com.instagram.sharedSticker.backgroundImage": imageData,
      "com.instagram.sharedSticker.appID": facebookAppId,
    ]]
    let pasteboardOptions: [UIPasteboard.OptionsKey: Any] = [
      .expirationDate: Date().addingTimeInterval(60 * 5),
    ]
    UIPasteboard.general.setItems(pasteboardItems, options: pasteboardOptions)

    UIApplication.shared.open(urlScheme, options: [:]) { success in
      if success {
        result(true)
      } else {
        result(FlutterError(code: "OPEN_FAILED", message: "Gagal membuka Instagram Story.", details: nil))
      }
    }
  }
}
