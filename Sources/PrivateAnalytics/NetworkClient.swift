import Foundation

// MARK: - Protocol

protocol NetworkClient: Sendable {
  func sendBatch(_ events: [AnalyticsEvent], endpoint: URL, token: String, collection: String)
    async throws -> BatchResponse
}

// MARK: - Response types

struct BatchResponse: Sendable {
  let results: [BatchItemResult]
}

struct BatchItemResult: Sendable {
  let status: Int
  let body: Data?
}

// MARK: - Errors

enum NetworkError: Error {
  case invalidResponse
  case httpError(statusCode: Int, body: String?)
  case allFailed
}

// MARK: - URLSession implementation

struct URLSessionNetworkClient: NetworkClient {
  private let session: URLSession

  init(session: URLSession = .shared) {
    self.session = session
  }

  func sendBatch(_ events: [AnalyticsEvent], endpoint: URL, token: String, collection: String)
    async throws -> BatchResponse
  {
    let url = endpoint.appendingPathComponent("api/batch")
    var request = URLRequest(url: url)
    request.httpMethod = "POST"
    request.setValue("application/json", forHTTPHeaderField: "Content-Type")
    request.setValue(token, forHTTPHeaderField: "Authorization")

    let encoder = JSONEncoder()
    encoder.dateEncodingStrategy = .iso8601

    let batchRequests = try events.map { event -> BatchRequest in
      let body = try encoder.encode(event)
      return BatchRequest(
        method: "POST",
        url: "/api/collections/\(collection)/records",
        body: body
      )
    }

    let batchBody = BatchBody(requests: batchRequests)
    request.httpBody = try JSONEncoder().encode(batchBody)

    let (data, response) = try await session.data(for: request)

    guard let httpResponse = response as? HTTPURLResponse else {
      throw NetworkError.invalidResponse
    }

    guard (200...299).contains(httpResponse.statusCode) else {
      let body = String(data: data, encoding: .utf8)
      throw NetworkError.httpError(statusCode: httpResponse.statusCode, body: body)
    }

    let decoded = try JSONDecoder().decode([BatchResponseItem].self, from: data)
    let results = decoded.map {
      BatchItemResult(status: $0.status, body: $0.body?.data(using: .utf8))
    }
    return BatchResponse(results: results)
  }
}

// MARK: - Batch API request models

private struct BatchBody: Encodable {
  let requests: [BatchRequest]
}

private struct BatchRequest: Encodable {
  let method: String
  let url: String
  let body: Data

  func encode(to encoder: Encoder) throws {
    var container = encoder.container(keyedBy: CodingKeys.self)
    try container.encode(method, forKey: .method)
    try container.encode(url, forKey: .url)
    // Encode body as JSON object, not base64 string
    let jsonObject = try JSONSerialization.jsonObject(with: body)
    try container.encode(AnyCodableWrapper(jsonObject), forKey: .body)
  }

  enum CodingKeys: String, CodingKey {
    case method, url, body
  }
}

private struct AnyCodableWrapper: Encodable {
  let value: Any

  init(_ value: Any) {
    self.value = value
  }

  func encode(to encoder: Encoder) throws {
    var container = encoder.singleValueContainer()
    switch value {
    case let v as String: try container.encode(v)
    case let v as Int: try container.encode(v)
    case let v as Double: try container.encode(v)
    case let v as Bool: try container.encode(v)
    case let v as [Any]:
      try container.encode(v.map { AnyCodableWrapper($0) })
    case let v as [String: Any]:
      try container.encode(v.mapValues { AnyCodableWrapper($0) })
    default:
      try container.encodeNil()
    }
  }
}

private struct BatchResponseItem: Decodable {
  let status: Int
  let body: String?
}
