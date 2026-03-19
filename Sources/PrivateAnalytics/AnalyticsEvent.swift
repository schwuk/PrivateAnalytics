import Foundation

public struct AnalyticsEvent: Codable, Sendable, Equatable {
  public let event: String
  public let properties: [String: AnyCodable]
  public let timestamp: Date
  public let device_id: String
  public let session_id: String
  public let app_id: String
  public let app_version: String
  public let app_build: String
  public let platform: String
  public let os_version: String

  public init(
    event: String,
    properties: [String: AnyCodable] = [:],
    timestamp: Date = .now,
    device_id: String,
    session_id: String,
    app_id: String,
    app_version: String,
    app_build: String,
    platform: String,
    os_version: String
  ) {
    self.event = event
    self.properties = properties
    self.timestamp = timestamp
    self.device_id = device_id
    self.session_id = session_id
    self.app_id = app_id
    self.app_version = app_version
    self.app_build = app_build
    self.platform = platform
    self.os_version = os_version
  }
}

// MARK: - AnyCodable

public struct AnyCodable: Codable, Sendable, Equatable {
  public let value: any Sendable

  public init(_ value: any Sendable) {
    self.value = value
  }

  public init(from decoder: Decoder) throws {
    let container = try decoder.singleValueContainer()
    if container.decodeNil() {
      value = Optional<String>.none as Any
    } else if let bool = try? container.decode(Bool.self) {
      value = bool
    } else if let int = try? container.decode(Int.self) {
      value = int
    } else if let double = try? container.decode(Double.self) {
      value = double
    } else if let string = try? container.decode(String.self) {
      value = string
    } else if let array = try? container.decode([AnyCodable].self) {
      value = array
    } else if let dict = try? container.decode([String: AnyCodable].self) {
      value = dict
    } else {
      throw DecodingError.dataCorruptedError(in: container, debugDescription: "Unsupported type")
    }
  }

  public func encode(to encoder: Encoder) throws {
    var container = encoder.singleValueContainer()
    switch value {
    case let v as Bool: try container.encode(v)
    case let v as Int: try container.encode(v)
    case let v as Double: try container.encode(v)
    case let v as String: try container.encode(v)
    case let v as [AnyCodable]: try container.encode(v)
    case let v as [String: AnyCodable]: try container.encode(v)
    default: try container.encodeNil()
    }
  }

  public static func == (lhs: AnyCodable, rhs: AnyCodable) -> Bool {
    switch (lhs.value, rhs.value) {
    case (let l as Bool, let r as Bool): return l == r
    case (let l as Int, let r as Int): return l == r
    case (let l as Double, let r as Double): return l == r
    case (let l as String, let r as String): return l == r
    case (let l as [AnyCodable], let r as [AnyCodable]): return l == r
    case (let l as [String: AnyCodable], let r as [String: AnyCodable]): return l == r
    default: return false
    }
  }
}

// Convenience initializers
extension AnyCodable: ExpressibleByStringLiteral {
  public init(stringLiteral value: String) { self.init(value) }
}

extension AnyCodable: ExpressibleByIntegerLiteral {
  public init(integerLiteral value: Int) { self.init(value) }
}

extension AnyCodable: ExpressibleByFloatLiteral {
  public init(floatLiteral value: Double) { self.init(value) }
}

extension AnyCodable: ExpressibleByBooleanLiteral {
  public init(booleanLiteral value: Bool) { self.init(value) }
}
