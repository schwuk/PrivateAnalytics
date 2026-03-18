import Foundation

@testable import PrivateAnalytics

final class MockNetworkClient: NetworkClient, @unchecked Sendable {
  var sentBatches: [[AnalyticsEvent]] = []
  var shouldFail = false
  var failCount = 0  // fail this many times before succeeding
  private var callCount = 0
  var responseOverride: BatchResponse?
  var delay: UInt64 = 0

  func sendBatch(_ events: [AnalyticsEvent], endpoint: URL, token: String, collection: String)
    async throws -> BatchResponse
  {
    if delay > 0 {
      try? await Task.sleep(nanoseconds: delay)
    }

    callCount += 1

    if shouldFail {
      throw NetworkError.httpError(statusCode: 500, body: "mock failure")
    }

    if callCount <= failCount {
      throw NetworkError.httpError(statusCode: 500, body: "mock transient failure")
    }

    sentBatches.append(events)

    if let override = responseOverride {
      return override
    }

    let results = events.map { _ in BatchItemResult(status: 200, body: nil) }
    return BatchResponse(results: results)
  }

  func reset() {
    sentBatches.removeAll()
    shouldFail = false
    failCount = 0
    callCount = 0
    responseOverride = nil
    delay = 0
  }
}
