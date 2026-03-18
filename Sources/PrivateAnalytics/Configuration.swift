import Foundation

public struct Configuration: Sendable {
  public let endpoint: URL
  public let token: String
  public let appId: String
  public let collection: String
  public let batchSize: Int
  public let flushInterval: TimeInterval
  public let maxQueueSize: Int
  public let maxRetries: Int
  public let enableLogging: Bool

  public init(
    endpoint: URL,
    token: String,
    appId: String,
    collection: String = "analytics_events",
    batchSize: Int = 25,
    flushInterval: TimeInterval = 60,
    maxQueueSize: Int = 1000,
    maxRetries: Int = 3,
    enableLogging: Bool = false
  ) {
    self.endpoint = endpoint
    self.token = token
    self.appId = appId
    self.collection = collection
    self.batchSize = batchSize
    self.flushInterval = flushInterval
    self.maxQueueSize = maxQueueSize
    self.maxRetries = maxRetries
    self.enableLogging = enableLogging
  }
}
