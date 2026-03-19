# PrivateAnalytics

Self-hosted, privacy-first analytics for macOS and iOS. Ships as a Swift Package with zero external dependencies. Backend is [Pocketbase](https://pocketbase.io).

## Why

Third-party analytics services see everything. PrivateAnalytics keeps event data on infrastructure you control — a single Pocketbase instance handles collection, storage, and the admin UI.

## Design principles

- **Fire-and-forget** — `track()` is synchronous. It never blocks the caller.
- **Actor-isolated** — all mutable state lives in one actor. No locks, no data races.
- **Offline-resilient** — events persist to disk on failure and replay on next launch.
- **No dependencies** — pure Foundation + os.log. No Combine, no third-party packages.

## Installation

```swift
// Package.swift
dependencies: [
    .package(url: "https://github.com/you/PrivateAnalytics.git", from: "0.1.0"),
]
```

Requires macOS 14+ / iOS 17+.

## Usage

```swift
import PrivateAnalytics

let analytics = PrivateAnalytics(config: Configuration(
    endpoint: URL(string: "https://your-pb-instance.com")!,
    token: "your-api-token",
    appId: "com.yourapp"
))

// Fire-and-forget
analytics.track("button_tapped", properties: ["screen": "settings"])

// Automatic session/lifecycle tracking
analytics.enableAutomaticTracking()

// Graceful shutdown (flushes remaining events)
analytics.shutdown()
```

### Configuration defaults

| Parameter | Default | |
|---|---|---|
| `collection` | `"analytics_events"` | Pocketbase collection name |
| `batchSize` | 25 | Events per network request |
| `flushInterval` | 60s | Timer-based flush cadence |
| `maxQueueSize` | 1000 | FIFO eviction drops oldest |
| `enableLogging` | false | os.Logger output |

### Automatic tracking events

`enableAutomaticTracking()` emits:

- `session_start` — on enable
- `session_end` — on resign active, enter background, terminate
- `app_did_become_active` — on foreground
- `app_updated` — when `appVersion` changes between launches

### Error handling

```swift
analytics.onError { error in
    print("Analytics send failed: \(error)")
}
```

## Pocketbase setup

1. Create an `analytics_events` collection with fields matching the event schema: `event`, `properties` (json), `timestamp` (date), `device_id`, `session_id`, `app_id`, `app_version`, `app_build`, `platform`, `os_version`.
2. Enable the batch API in Pocketbase settings.
3. Create an API token with write access to the collection.

## How it works

Events queue in memory. Flush triggers at `batchSize` threshold or `flushInterval` timer. Network failures retry twice (5s, 30s) then persist the queue to a JSON file in Application Support. Persisted events reload on next launch. Partial batch failures re-queue 5xx responses and drop 4xx (client errors won't succeed on retry). A sliding-window rate limiter (1000 events/hour) prevents runaway tracking.

## License

MIT
