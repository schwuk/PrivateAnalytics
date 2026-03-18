# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Commands

```bash
swift build          # build
swift test           # run all tests
swift test --filter PrivateAnalyticsTests.EventTests           # run one suite
swift test --filter PrivateAnalyticsTests.EventTests/snakeCaseKeys  # run one test
```

## Architecture

See README.md for philosophy and behavior. Key internal details:

- `PrivateAnalytics` → `AnalyticsActor` — public API is a thin Sendable wrapper; all state lives in the actor.
- `NetworkClient` / `PersistenceClient` — protocol-based, injected into actor for testability.
- Platform lifecycle via `#if os()`: `MacOSLifecycleObserver` (NSApplication), `IOSLifecycleObserver` (UIApplication).

**Testing:** Swift Testing framework. Mock both `NetworkClient` and `PersistenceClient` via protocol injection. Pass `retryDelays: [1_000_000, 1_000_000]` in tests to avoid real retry waits.

## Conventions

- Event model uses snake_case property names (matches Pocketbase schema directly, no key strategy needed).
- `AnyCodable` is the type-erased wrapper for event properties — supports String/Int/Double/Bool/Array/Dict.
- Auth is a static token passed in `Configuration`, no refresh logic.
