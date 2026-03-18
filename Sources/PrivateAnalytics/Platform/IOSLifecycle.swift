#if os(iOS)
  import UIKit

  final class IOSLifecycleObserver: LifecycleObserver, @unchecked Sendable {
    private var observers: [NSObjectProtocol] = []
    private let lock = NSLock()

    func start(handler: @escaping @Sendable (LifecycleEvent) -> Void) {
      let center = NotificationCenter.default
      let mappings: [(Notification.Name, LifecycleEvent)] = [
        (UIApplication.didBecomeActiveNotification, .didBecomeActive),
        (UIApplication.willResignActiveNotification, .willResignActive),
        (UIApplication.didEnterBackgroundNotification, .didEnterBackground),
        (UIApplication.willTerminateNotification, .willTerminate),
      ]

      lock.lock()
      for (name, event) in mappings {
        let observer = center.addObserver(forName: name, object: nil, queue: .main) { _ in
          handler(event)
        }
        observers.append(observer)
      }
      lock.unlock()
    }

    func stop() {
      lock.lock()
      let current = observers
      observers.removeAll()
      lock.unlock()

      for observer in current {
        NotificationCenter.default.removeObserver(observer)
      }
    }
  }
#endif
