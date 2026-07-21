# Changelog

All notable changes to SwiftMuse are documented here.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Added

- Initial release.
- `SwiftMuseClient` actor with:
  - `search(query:limit:)` — CLAP free-text sonic search (`POST /api/clap/search`), similarity-ordered.
  - `warmup()` — loads the CLAP model ahead of a batch (`POST /api/clap/warmup`); never throws.
  - `listServers()` — media servers wired to the instance (`GET /api/servers`).
- `SwiftMuseConfiguration` value type with optional token, request timeout, opt-in logging, and `ServerScoping` (`.none` / `.defaultServer` / `.server(_)`).
- `SonicTrack` model exposing `hasInternalID` and `internalIDPrefix` so internal `fp_` ids can be recovered by name.
- `SwiftMuseError` typed errors mapping the instance's HTTP conditions.
- `HTTPTransport` protocol with the default `URLSessionTransport`, for logging, certificate pinning, proxying, and test stubbing.
- Swift 6 strict concurrency; `Sendable` throughout; zero dependencies.
