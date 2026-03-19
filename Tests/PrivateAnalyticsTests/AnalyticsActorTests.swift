import Foundation
import Testing

@testable import PrivateAnalytics

@Suite("AnalyticsActor")
struct AnalyticsActorTests {
  let config = Configuration(
    endpoint: URL(string: "https://test.example.com")!,
    token: "test-token",
    appId: "com.test.analytics",
    batchSize: 5,
    flushInterval: 300  // long interval so timer doesn't interfere
  )

  let environment = DeviceEnvironment(appId: "com.test.analytics")

  @Test func trackAddsToQueue() async {
    let network = MockNetworkClient()
    let persistence = MockPersistenceClient()
    let actor = AnalyticsActor(
      config: config, environment: environment, network: network, persistence: persistence)

    await actor.track("test_event", properties: [:])
    let count = await actor.queueCount
    #expect(count == 1)
  }

  @Test func flushSendsEvents() async {
    let network = MockNetworkClient()
    let persistence = MockPersistenceClient()
    let actor = AnalyticsActor(
      config: config, environment: environment, network: network, persistence: persistence)

    await actor.track("event1", properties: [:])
    await actor.track("event2", properties: [:])
    await actor.flush()

    #expect(network.sentBatches.count == 1)
    #expect(network.sentBatches[0].count == 2)

    let count = await actor.queueCount
    #expect(count == 0)
  }

  @Test func batchSizeTrigger() async {
    let network = MockNetworkClient()
    let persistence = MockPersistenceClient()
    let actor = AnalyticsActor(
      config: config, environment: environment, network: network, persistence: persistence)

    // batchSize is 5, tracking 5 events should trigger auto-flush
    for i in 0..<5 {
      await actor.track("event_\(i)", properties: [:])
    }

    // Give the flush a moment
    try? await Task.sleep(nanoseconds: 100_000_000)
    #expect(network.sentBatches.count >= 1)
  }

  @Test func emptyFlushIsNoop() async {
    let network = MockNetworkClient()
    let persistence = MockPersistenceClient()
    let actor = AnalyticsActor(
      config: config, environment: environment, network: network, persistence: persistence)

    await actor.flush()
    #expect(network.sentBatches.isEmpty)
  }

  @Test func networkFailurePersistsQueue() async {
    let network = MockNetworkClient()
    network.shouldFail = true
    let persistence = MockPersistenceClient()
    let actor = AnalyticsActor(
      config: config, environment: environment, network: network, persistence: persistence,
      rateLimiter: RateLimiter(), retryDelays: [1_000_000, 1_000_000])

    await actor.track("event", properties: [:])
    await actor.flush()

    #expect(persistence.saveCallCount > 0)
  }

  @Test func loadsPersistedEventsOnStart() async {
    let network = MockNetworkClient()
    let persistence = MockPersistenceClient()
    let event = AnalyticsEvent(
      event: "persisted",
      device_id: "d",
      session_id: "s",
      app_id: "com.test",
      app_version: "1",
      app_build: "1",
      platform: "macOS",
      os_version: "14"
    )
    persistence.eventsToLoad = [event]

    let actor = AnalyticsActor(
      config: config, environment: environment, network: network, persistence: persistence)
    await actor.start()

    let count = await actor.queueCount
    #expect(count == 1)

    let events = await actor.queuedEvents
    #expect(events[0].event == "persisted")
  }

  @Test func queueOverflowDropsOldest() async {
    let smallConfig = Configuration(
      endpoint: URL(string: "https://test.example.com")!,
      token: "test-token",
      appId: "com.test.analytics",
      batchSize: 100,  // don't auto-flush
      maxQueueSize: 5
    )

    let network = MockNetworkClient()
    let persistence = MockPersistenceClient()
    let actor = AnalyticsActor(
      config: smallConfig, environment: environment, network: network, persistence: persistence)

    for i in 0..<10 {
      await actor.track("event_\(i)", properties: [:])
    }

    let count = await actor.queueCount
    #expect(count == 5)

    // Newest events should survive
    let events = await actor.queuedEvents
    #expect(events.last?.event == "event_9")
  }

  @Test func partialBatchFailureRequeues5xx() async {
    let network = MockNetworkClient()
    network.responseOverride = BatchResponse(results: [
      BatchItemResult(status: 200, body: nil),
      BatchItemResult(status: 500, body: nil),
      BatchItemResult(status: 400, body: nil),
    ])
    let persistence = MockPersistenceClient()
    let actor = AnalyticsActor(
      config: config, environment: environment, network: network, persistence: persistence)

    await actor.track("success", properties: [:])
    await actor.track("server_error", properties: [:])
    await actor.track("client_error", properties: [:])
    await actor.flush()

    let count = await actor.queueCount
    // Only the 500 should be re-queued
    #expect(count == 1)
    let events = await actor.queuedEvents
    #expect(events[0].event == "server_error")
  }
}
