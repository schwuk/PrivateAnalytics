import Foundation

@testable import PrivateAnalytics

final class MockPersistenceClient: PersistenceClient, @unchecked Sendable {
  var savedEvents: [AnalyticsEvent] = []
  var eventsToLoad: [AnalyticsEvent] = []
  var saveCallCount = 0
  var shouldFailOnSave = false
  var shouldFailOnLoad = false

  func save(_ events: [AnalyticsEvent]) throws {
    saveCallCount += 1
    if shouldFailOnSave { throw NSError(domain: "mock", code: 1) }
    savedEvents = events
  }

  func load() throws -> [AnalyticsEvent] {
    if shouldFailOnLoad { throw NSError(domain: "mock", code: 2) }
    return eventsToLoad
  }

  func clear() throws {
    eventsToLoad.removeAll()
  }
}
