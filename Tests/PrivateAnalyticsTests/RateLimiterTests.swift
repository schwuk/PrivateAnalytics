import Foundation
import Testing

@testable import PrivateAnalytics

@Suite("RateLimiter")
struct RateLimiterTests {

  @Test func allowsWithinLimit() async {
    let limiter = RateLimiter(maxEvents: 5, windowInterval: 3600)

    for _ in 0..<5 {
      let allowed = await limiter.shouldAllow()
      #expect(allowed)
    }
  }

  @Test func blocksOverLimit() async {
    let limiter = RateLimiter(maxEvents: 3, windowInterval: 3600)

    for _ in 0..<3 {
      _ = await limiter.shouldAllow()
    }

    let blocked = await limiter.shouldAllow()
    #expect(!blocked)
  }

  @Test func resetClearsHistory() async {
    let limiter = RateLimiter(maxEvents: 1, windowInterval: 3600)
    _ = await limiter.shouldAllow()

    let blocked = await limiter.shouldAllow()
    #expect(!blocked)

    await limiter.reset()
    let allowed = await limiter.shouldAllow()
    #expect(allowed)
  }
}
