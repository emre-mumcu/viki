import Flutter
import UIKit
import UserNotifications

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
    let channel = FlutterMethodChannel(
      name: "net.mumcu.viki/native",
      binaryMessenger: engineBridge.applicationRegistrar.messenger())
    channel.setMethodCallHandler { call, result in
      do {
        try NativeBridge.handle(call, result)
      } catch {
        result(FlutterError(code: "native", message: error.localizedDescription, details: nil))
      }
    }
  }
}

/// Storage, links and medicine reminders without third-party plugins.
enum NativeBridge {
  static func handle(_ call: FlutterMethodCall, _ result: @escaping FlutterResult) throws {
    let args = call.arguments as? [String: Any] ?? [:]
    switch call.method {
    case "read":
      let url = try dataFile(args)
      result(
        FileManager.default.fileExists(atPath: url.path)
          ? try String(contentsOf: url, encoding: .utf8) : nil)
    case "write":
      var url = try dataFile(args)
      try Data((args["data"] as? String ?? "").utf8).write(to: url, options: .atomic)
      // Health data stays on this device.
      var values = URLResourceValues()
      values.isExcludedFromBackup = true
      try url.setResourceValues(values)
      result(nil)
    case "openUrl":
      if let url = URL(string: args["url"] as? String ?? "") { UIApplication.shared.open(url) }
      result(nil)
    case "syncReminders":
      try syncReminders(
        args["items"] as? String ?? "[]", settings: args["settings"] as? String ?? "{}")
      result(nil)
    case "readInbox":
      result("[]")
    case "clearInbox":
      result(nil)
    case "requestNotifications":
      UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { ok, _ in
        DispatchQueue.main.async { result(ok) }
      }
    case "canRemindExactly":
      result(true)
    case "openExactSettings":
      result(nil)
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  private static func dataFile(_ args: [String: Any]) throws -> URL {
    try FileManager.default
      .url(for: .applicationSupportDirectory, in: .userDomainMask, appropriateFor: nil, create: true)
      .appendingPathComponent(args["file"] as? String ?? "viki.json")
  }

  /// Repeating notifications, so they keep coming without opening the app.
  /// iOS keeps at most 64 pending requests.
  private static func syncReminders(_ json: String, settings: String) throws {
    let items = try JSONSerialization.jsonObject(with: Data(json.utf8)) as? [[String: Any]] ?? []
    let center = UNUserNotificationCenter.current()
    center.removeAllPendingNotificationRequests()
    let switches = try JSONSerialization.jsonObject(with: Data(settings.utf8)) as? [String: Any]
    if switches?["on"] as? Bool == false { return }
    for item in items {
      guard let id = item["id"] as? String, let minutes = item["minutes"] as? Int,
        let days = item["days"] as? [Int]
      else { continue }
      let content = UNMutableNotificationContent()
      content.title = item["title"] as? String ?? ""
      content.body = item["body"] as? String ?? ""
      content.sound = .default
      let every = item["every"] as? Int ?? 1, from = item["from"] as? Int ?? 0
      let until = item["until"] as? Int ?? Int.max, anchor = item["anchor"] as? Int ?? 0
      let now = Date(), calendar = Calendar.current
      let today = Int(
        floor((now.timeIntervalSince1970 + Double(TimeZone.current.secondsFromGMT())) / 86400))
      if every > 1 || from > today || until < today + 400 {
        // These cannot repeat by themselves; the next dates are set one by one.
        var left = 8
        for offset in 0..<400 where left > 0 {
          let day = today + offset
          guard day >= from, day <= until, (day - anchor) % every == 0,
            let date = calendar.date(byAdding: .day, value: offset, to: now),
            days.contains((calendar.component(.weekday, from: date) + 5) % 7 + 1)
          else { continue }
          var when = calendar.dateComponents([.year, .month, .day], from: date)
          when.hour = minutes / 60
          when.minute = minutes % 60
          left -= 1
          center.add(
            UNNotificationRequest(
              identifier: "\(id)-d\(day)", content: content,
              trigger: UNCalendarNotificationTrigger(dateMatching: when, repeats: false)))
        }
        continue
      }
      // The app counts from Monday = 1, DateComponents from Sunday = 1.
      let weekdays: [Int?] = days.count == 7 ? [nil] : days.map { $0 % 7 + 1 }
      for weekday in weekdays {
        var when = DateComponents(hour: minutes / 60, minute: minutes % 60)
        when.weekday = weekday
        center.add(
          UNNotificationRequest(
            identifier: "\(id)-\(weekday ?? 0)", content: content,
            trigger: UNCalendarNotificationTrigger(dateMatching: when, repeats: true)))
      }
    }
  }
}
