import Foundation
import Testing

@testable import PrivateAnalytics

@Suite("AnalyticsEvent")
struct EventTests {

  @Test func encodeDecodeRoundTrip() throws {
    let event = AnalyticsEvent(
      event: "test_event",
      properties: ["key": "value", "count": 42],
      device_id: "device-1",
      session_id: "session-1",
      app_id: "com.test",
      app_version: "1.0",
      app_build: "1",
      platform: "macOS",
      os_version: "14.0"
    )

    let encoder = JSONEncoder()
    encoder.dateEncodingStrategy = .iso8601
    let data = try encoder.encode(event)

    let decoder = JSONDecoder()
    decoder.dateDecodingStrategy = .iso8601
    let decoded = try decoder.decode(AnalyticsEvent.self, from: data)

    #expect(decoded.event == "test_event")
    #expect(decoded.device_id == "device-1")
    #expect(decoded.properties["key"] == "value")
    #expect(decoded.properties["count"] == 42)
  }

  @Test func snakeCaseKeys() throws {
    let event = AnalyticsEvent(
      event: "test",
      device_id: "d",
      session_id: "s",
      app_id: "a",
      app_version: "1",
      app_build: "1",
      platform: "macOS",
      os_version: "14"
    )

    let encoder = JSONEncoder()
    encoder.dateEncodingStrategy = .iso8601
    let data = try encoder.encode(event)
    let json = try JSONSerialization.jsonObject(with: data) as! [String: Any]

    #expect(json.keys.contains("device_id"))
    #expect(json.keys.contains("session_id"))
    #expect(json.keys.contains("app_id"))
    #expect(json.keys.contains("app_version"))
    #expect(json.keys.contains("platform"))
  }

  @Test func anyCodableTypes() throws {
    let props: [String: AnyCodable] = [
      "string": "hello",
      "int": 42,
      "double": 3.14,
      "bool": true,
    ]

    let data = try JSONEncoder().encode(props)
    let decoded = try JSONDecoder().decode([String: AnyCodable].self, from: data)

    #expect(decoded["string"] == "hello")
    #expect(decoded["int"] == 42)
    #expect(decoded["bool"] == true)
  }
}
