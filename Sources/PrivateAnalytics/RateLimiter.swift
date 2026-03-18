import Foundation

actor RateLimiter {
  private let maxEvents: Int
  private let windowInterval: TimeInterval
  private var timestamps: [Date] = []

  init(maxEvents: Int = 1000, windowInterval: TimeInterval = 3600) {
    self.maxEvents = maxEvents
    self.windowInterval = windowInterval
  }

  func shouldAllow() -> Bool {
    let now = Date.now
    let cutoff = now.addingTimeInterval(-windowInterval)
    timestamps.removeAll { $0 < cutoff }

    guard timestamps.count < maxEvents else { return false }
    timestamps.append(now)
    return true
  }

  func reset() {
    timestamps.removeAll()
  }
}
