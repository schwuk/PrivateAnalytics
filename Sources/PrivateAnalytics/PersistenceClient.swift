import Foundation

// MARK: - Protocol

protocol PersistenceClient: Sendable {
  func save(_ events: [AnalyticsEvent]) throws
  func load() throws -> [AnalyticsEvent]
  func clear() throws
}

// MARK: - JSON file implementation

struct JSONFilePersistenceClient: PersistenceClient {
  private let fileURL: URL

  init(appId: String) {
    let appSupport = FileManager.default.urls(
      for: .applicationSupportDirectory, in: .userDomainMask
    ).first!
    let dir = appSupport.appendingPathComponent(appId)
    try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
    self.fileURL = dir.appendingPathComponent("analytics-queue.json")
  }

  init(fileURL: URL) {
    self.fileURL = fileURL
  }

  func save(_ events: [AnalyticsEvent]) throws {
    let encoder = JSONEncoder()
    encoder.dateEncodingStrategy = .iso8601
    let data = try encoder.encode(events)
    try data.write(to: fileURL, options: .atomic)
  }

  func load() throws -> [AnalyticsEvent] {
    guard FileManager.default.fileExists(atPath: fileURL.path) else { return [] }
    let data = try Data(contentsOf: fileURL)
    let decoder = JSONDecoder()
    decoder.dateDecodingStrategy = .iso8601
    return try decoder.decode([AnalyticsEvent].self, from: data)
  }

  func clear() throws {
    guard FileManager.default.fileExists(atPath: fileURL.path) else { return }
    try FileManager.default.removeItem(at: fileURL)
  }
}
