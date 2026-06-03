import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate {
  private var initialLink: String?
  private var linkEventSink: FlutterEventSink?

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    GeneratedPluginRegistrant.register(with: self)

    if let url = launchOptions?[.url] as? URL {
      initialLink = url.absoluteString
    }

    if let controller = window?.rootViewController as? FlutterViewController {
      FlutterMethodChannel(
        name: "tierloom/share",
        binaryMessenger: controller.binaryMessenger
      ).setMethodCallHandler { [weak self] call, result in
        guard call.method == "shareText" else {
          result(FlutterMethodNotImplemented)
          return
        }

        guard
          let args = call.arguments as? [String: Any],
          let text = (args["text"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines),
          !text.isEmpty
        else {
          result(FlutterError(code: "missing_text", message: "Share text is required.", details: nil))
          return
        }

        var items: [Any] = [text]
        if let subject = (args["subject"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines),
           !subject.isEmpty {
          items.insert(subject, at: 0)
        }

        let activity = UIActivityViewController(activityItems: items, applicationActivities: nil)
        controller.present(activity, animated: true)
        result(nil)
      }

      FlutterMethodChannel(
        name: "tierloom/app_links",
        binaryMessenger: controller.binaryMessenger
      ).setMethodCallHandler { [weak self] call, result in
        if call.method == "getInitialLink" {
          result(self?.initialLink)
        } else {
          result(FlutterMethodNotImplemented)
        }
      }

      FlutterEventChannel(
        name: "tierloom/app_links/events",
        binaryMessenger: controller.binaryMessenger
      ).setStreamHandler(self)
    }

    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  override func application(
    _ application: UIApplication,
    open url: URL,
    options: [UIApplication.OpenURLOptionsKey : Any] = [:]
  ) -> Bool {
    handleLink(url.absoluteString)
    return super.application(application, open: url, options: options)
  }

  override func application(
    _ application: UIApplication,
    continue userActivity: NSUserActivity,
    restorationHandler: @escaping ([UIUserActivityRestoring]?) -> Void
  ) -> Bool {
    if userActivity.activityType == NSUserActivityTypeBrowsingWeb,
       let url = userActivity.webpageURL {
      handleLink(url.absoluteString)
    }
    return super.application(application, continue: userActivity, restorationHandler: restorationHandler)
  }

  private func handleLink(_ link: String) {
    if initialLink == nil {
      initialLink = link
    }
    linkEventSink?(link)
  }
}

extension AppDelegate: FlutterStreamHandler {
  func onListen(withArguments arguments: Any?, eventSink events: @escaping FlutterEventSink) -> FlutterError? {
    linkEventSink = events
    return nil
  }

  func onCancel(withArguments arguments: Any?) -> FlutterError? {
    linkEventSink = nil
    return nil
  }
}
