import Foundation
import os.log

public final class PrivateAnalytics: Sendable {
  private let actor: AnalyticsActor
  private let config: Configuration
  private let lifecycleObserver: (any LifecycleObserver)?
  private let logger: Logger?
  private let environment: DeviceEnvironment

  public init(config: Configuration) {
    self.config = config
    self.environment = DeviceEnvironment(appId: config.appId)
    self.actor = AnalyticsActor(config: config, environment: environment)
    self.logger =
      config.enableLogging ? Logger(subsystem: config.appId, category: "Analytics") : nil

    #if os(macOS)
      self.lifecycleObserver = MacOSLifecycleObserver()
    #elseif os(iOS)
      self.lifecycleObserver = IOSLifecycleObserver()
    #else
      self.lifecycleObserver = nil
    #endif

    Task { await self.actor.start() }
  }

  // Internal init for testing
  init(
    config: Configuration, actor: AnalyticsActor, lifecycleObserver: (any LifecycleObserver)? = nil
  ) {
    self.config = config
    self.environment = DeviceEnvironment(appId: config.appId)
    self.actor = actor
    self.lifecycleObserver = lifecycleObserver
    self.logger =
      config.enableLogging ? Logger(subsystem: config.appId, category: "Analytics") : nil

    Task { await self.actor.start() }
  }

  // MARK: - Public API

  /// Track an event. Non-async, fire-and-forget.
  public func track(_ name: String, properties: [String: AnyCodable] = [:]) {
    Task {
      await actor.track(name, properties: properties)
    }
  }

  /// Force flush queued events.
  public func flush() {
    Task {
      await actor.flush()
    }
  }

  /// Gracefully shutdown, flushing remaining events.
  public func shutdown() {
    Task {
      await actor.shutdown()
      lifecycleObserver?.stop()
    }
  }

  /// Enable automatic lifecycle tracking (session_start, app_did_become_active, etc.)
  public func enableAutomaticTracking() {
    trackSessionStart()
    checkForAppUpdate()

    lifecycleObserver?.start { [weak self] event in
      guard let self else { return }
      switch event {
      case .willResignActive, .didEnterBackground:
        self.track("session_end")
        self.flush()
      case .willTerminate:
        self.track("session_end")
        // Synchronous-ish flush on terminate
        let semaphore = DispatchSemaphore(value: 0)
        Task {
          await self.actor.flush()
          semaphore.signal()
        }
        _ = semaphore.wait(timeout: .now() + 2)
      case .didBecomeActive:
        self.track(event.rawValue)
      }
    }
  }

  /// Set an error handler callback.
  public func onError(_ handler: @escaping @Sendable (Error) -> Void) {
    Task {
      await actor.setErrorHandler(handler)
    }
  }

  // MARK: - Auto-tracking helpers

  private func trackSessionStart() {
    track("session_start")
  }

  private func checkForAppUpdate() {
    let key = "\(config.appId).analytics.lastVersion"
    let currentVersion = environment.appVersion
    let lastVersion = UserDefaults.standard.string(forKey: key)

    if let lastVersion, lastVersion != currentVersion {
      track(
        "app_updated",
        properties: [
          "previous_version": AnyCodable(lastVersion),
          "current_version": AnyCodable(currentVersion),
        ])
    }

    UserDefaults.standard.set(currentVersion, forKey: key)
  }
}

// Extension on actor for error handler
extension AnalyticsActor {
  func setErrorHandler(_ handler: @escaping @Sendable (Error) -> Void) {
    self.errorHandler = handler
  }
}
