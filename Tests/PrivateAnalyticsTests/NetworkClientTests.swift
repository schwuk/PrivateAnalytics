import Foundation
import Testing

@testable import PrivateAnalytics

@Suite("NetworkClient")
struct NetworkClientTests {

  @Test func mockClientRecordsBatches() async throws {
    let mock = MockNetworkClient()
    let events = [
      AnalyticsEvent(
        event: "test",
        device_id: "d",
        session_id: "s",
        app_id: "com.test",
        app_version: "1",
        app_build: "1",
        platform: "macOS",
        os_version: "14"
      )
    ]

    let response = try await mock.sendBatch(
      events,
      endpoint: URL(string: "https://example.com")!,
      token: "token",
      collection: "events"
    )

    #expect(mock.sentBatches.count == 1)
    #expect(response.results.count == 1)
    #expect(response.results[0].status == 200)
  }

  @Test func mockClientCanFail() async {
    let mock = MockNetworkClient()
    mock.shouldFail = true

    do {
      _ = try await mock.sendBatch(
        [],
        endpoint: URL(string: "https://example.com")!,
        token: "token",
        collection: "events"
      )
      #expect(Bool(false), "Should have thrown")
    } catch {
      // expected
    }
  }
}
