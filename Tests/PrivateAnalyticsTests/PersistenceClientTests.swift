import Foundation
import Testing

@testable import PrivateAnalytics

@Suite("PersistenceClient")
struct PersistenceClientTests {

  func makeTempClient() -> JSONFilePersistenceClient {
    let url = FileManager.default.temporaryDirectory
      .appendingPathComponent("analytics-test-\(UUID().uuidString).json")
    return JSONFilePersistenceClient(fileURL: url)
  }

  @Test func saveAndLoad() throws {
    let client = makeTempClient()
    let events = [
      AnalyticsEvent(
        name: "test",
        device_id: "d",
        session_id: "s",
        app_id: "com.test",
        app_version: "1",
        app_build: "1",
        os_name: "macOS",
        os_version: "14"
      )
    ]

    try client.save(events)
    let loaded = try client.load()
    #expect(loaded.count == 1)
    #expect(loaded[0].name == "test")
  }

  @Test func loadFromEmptyReturnsEmpty() throws {
    let client = makeTempClient()
    let loaded = try client.load()
    #expect(loaded.isEmpty)
  }

  @Test func clearRemovesFile() throws {
    let client = makeTempClient()
    let events = [
      AnalyticsEvent(
        name: "test",
        device_id: "d",
        session_id: "s",
        app_id: "com.test",
        app_version: "1",
        app_build: "1",
        os_name: "macOS",
        os_version: "14"
      )
    ]

    try client.save(events)
    try client.clear()
    let loaded = try client.load()
    #expect(loaded.isEmpty)
  }
}
