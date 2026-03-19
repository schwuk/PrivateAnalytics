import Foundation
import os.log

actor AnalyticsActor {
  private var queue: [AnalyticsEvent] = []
  private let config: Configuration
  private let environment: DeviceEnvironment
  private let network: NetworkClient
  private let persistence: PersistenceClient
  private let rateLimiter: RateLimiter
  private let retryDelays: [UInt64]
  private let logger: Logger?
  private var timerTask: Task<Void, Never>?
  private var isFlushing = false

  var errorHandler: (@Sendable (Error) -> Void)?

  init(
    config: Configuration,
    environment: DeviceEnvironment,
    network: NetworkClient? = nil,
    persistence: PersistenceClient? = nil,
    rateLimiter: RateLimiter? = nil,
    retryDelays: [UInt64]? = nil
  ) {
    self.config = config
    self.environment = environment
    self.network = network ?? URLSessionNetworkClient()
    self.persistence = persistence ?? JSONFilePersistenceClient(appId: config.appId)
    self.rateLimiter = rateLimiter ?? RateLimiter()
    self.retryDelays = retryDelays ?? [5_000_000_000, 30_000_000_000]
    self.logger =
      config.enableLogging ? Logger(subsystem: config.appId, category: "Analytics") : nil
  }

  // MARK: - Lifecycle

  func start() {
    loadPersistedEvents()
    startTimer()
  }

  func shutdown() async {
    timerTask?.cancel()
    timerTask = nil
    await flush()
    // Persist anything left after final flush attempt
    if !queue.isEmpty {
      persistQueue()
    }
  }

  // MARK: - Track

  func track(_ name: String, properties: [String: AnyCodable]) async {
    guard await rateLimiter.shouldAllow() else {
      logger?.warning("Rate limit exceeded, dropping event: \(name)")
      return
    }

    let event = AnalyticsEvent(
      event: name,
      properties: properties,
      device_id: environment.deviceId,
      session_id: environment.sessionId,
      app_id: config.appId,
      app_version: environment.appVersion,
      app_build: environment.appBuild,
      platform: environment.platform,
      os_version: environment.osVersion
    )

    queue.append(event)
    enforceMaxQueueSize()
    logger?.debug("Tracked: \(name) (queue: \(self.queue.count))")

    if queue.count >= config.batchSize {
      await flush()
    }
  }

  // MARK: - Flush

  func flush() async {
    guard !isFlushing, !queue.isEmpty else { return }
    isFlushing = true
    defer { isFlushing = false }

    let batch = Array(queue.prefix(config.batchSize))
    logger?.info("Flushing \(batch.count) events")

    do {
      let response = try await sendWithRetry(batch)
      handleBatchResponse(response, batch: batch)
    } catch {
      logger?.error("Flush failed after retries: \(error.localizedDescription)")
      persistQueue()
      errorHandler?(error)
    }
  }

  // MARK: - Retry

  private func sendWithRetry(_ batch: [AnalyticsEvent]) async throws -> BatchResponse {
    let delays = retryDelays

    var lastError: Error?

    // Initial attempt
    do {
      return try await network.sendBatch(
        batch, endpoint: config.endpoint, token: config.token, collection: config.collection)
    } catch {
      lastError = error
      logger?.warning("Send failed, will retry: \(error.localizedDescription)")
    }

    // Retries
    for delay in delays {
      try? await Task.sleep(nanoseconds: delay)
      if Task.isCancelled { break }

      do {
        return try await network.sendBatch(
          batch, endpoint: config.endpoint, token: config.token, collection: config.collection)
      } catch {
        lastError = error
        logger?.warning("Retry failed: \(error.localizedDescription)")
      }
    }

    throw lastError ?? NetworkError.allFailed
  }

  private func handleBatchResponse(_ response: BatchResponse, batch: [AnalyticsEvent]) {
    var retryEvents: [AnalyticsEvent] = []

    for (index, result) in response.results.enumerated() {
      if (200...299).contains(result.status) {
        continue  // success
      } else if result.status >= 500 {
        // Server error — re-queue for retry
        if index < batch.count {
          retryEvents.append(batch[index])
        }
      }
      // 4xx — drop (client error, won't succeed on retry)
    }

    // Remove sent batch from queue
    let sentSet = Set(
      batch.map { "\($0.timestamp.timeIntervalSince1970)-\($0.event)-\($0.session_id)" })
    queue.removeAll {
      sentSet.contains("\($0.timestamp.timeIntervalSince1970)-\($0.event)-\($0.session_id)")
    }

    // Re-queue server errors
    if !retryEvents.isEmpty {
      queue.insert(contentsOf: retryEvents, at: 0)
      logger?.info("Re-queued \(retryEvents.count) events (server errors)")
    }
  }

  // MARK: - Timer

  private func startTimer() {
    timerTask = Task {
      while !Task.isCancelled {
        try? await Task.sleep(nanoseconds: UInt64(self.config.flushInterval * 1_000_000_000))
        if Task.isCancelled { break }
        await self.flush()
      }
    }
  }

  // MARK: - Persistence

  private func loadPersistedEvents() {
    do {
      let persisted = try persistence.load()
      if !persisted.isEmpty {
        queue.insert(contentsOf: persisted, at: 0)
        try persistence.clear()
        logger?.info("Loaded \(persisted.count) persisted events")
      }
    } catch {
      logger?.error("Failed to load persisted events: \(error.localizedDescription)")
    }
  }

  private func persistQueue() {
    do {
      try persistence.save(queue)
      logger?.info("Persisted \(self.queue.count) events to disk")
    } catch {
      logger?.error("Failed to persist queue: \(error.localizedDescription)")
    }
  }

  // MARK: - Queue management

  private func enforceMaxQueueSize() {
    if queue.count > config.maxQueueSize {
      let overflow = queue.count - config.maxQueueSize
      queue.removeFirst(overflow)  // drop oldest
      logger?.warning("Queue overflow, dropped \(overflow) oldest events")
    }
  }

  // MARK: - Testing helpers

  var queueCount: Int { queue.count }
  var queuedEvents: [AnalyticsEvent] { queue }
}
