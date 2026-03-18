import Foundation

struct DeviceEnvironment: Sendable {
  let deviceId: String
  let sessionId: String
  let appVersion: String
  let appBuild: String
  let osName: String
  let osVersion: String

  init(appId: String) {
    let key = "\(appId).analytics.deviceId"
    if let existing = UserDefaults.standard.string(forKey: key) {
      self.deviceId = existing
    } else {
      let id = UUID().uuidString
      UserDefaults.standard.set(id, forKey: key)
      self.deviceId = id
    }

    self.sessionId = UUID().uuidString

    self.appVersion =
      Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "0.0.0"
    self.appBuild = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "0"

    #if os(macOS)
      self.osName = "macOS"
    #elseif os(iOS)
      self.osName = "iOS"
    #else
      self.osName = "unknown"
    #endif

    self.osVersion = ProcessInfo.processInfo.operatingSystemVersionString
  }
}
