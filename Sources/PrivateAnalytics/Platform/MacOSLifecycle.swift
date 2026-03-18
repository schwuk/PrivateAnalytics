#if os(macOS)
  import AppKit

  final class MacOSLifecycleObserver: LifecycleObserver, @unchecked Sendable {
    private var observers: [NSObjectProtocol] = []
    private let lock = NSLock()

    func start(handler: @escaping @Sendable (LifecycleEvent) -> Void) {
      let center = NotificationCenter.default
      let mappings: [(Notification.Name, LifecycleEvent)] = [
        (NSApplication.didBecomeActiveNotification, .didBecomeActive),
        (NSApplication.willResignActiveNotification, .willResignActive),
        (NSApplication.willTerminateNotification, .willTerminate),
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
