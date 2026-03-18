import Foundation

enum LifecycleEvent: String, Sendable {
  case didBecomeActive = "app_did_become_active"
  case willResignActive = "app_will_resign_active"
  case didEnterBackground = "app_did_enter_background"
  case willTerminate = "app_will_terminate"
}

protocol LifecycleObserver: Sendable {
  func start(handler: @escaping @Sendable (LifecycleEvent) -> Void)
  func stop()
}
