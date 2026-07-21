// SwiftMuseError.swift — SwiftMuse
//
// The error type thrown by all SwiftMuseClient methods. All cases are Sendable
// and safe to propagate across concurrency boundaries.

import Foundation

/// The error type thrown by all `SwiftMuseClient` methods.
///
/// ```swift
/// do {
///     let tracks = try await client.search(query: "calm piano")
/// } catch let error as SwiftMuseError {
///     switch error {
///     case .searchDisabled(let message):  // CLAP is off on the instance
///     case .notAnalysed:                  // no sonic index built yet
///     case .unauthorized:                 // token missing or rejected
///     default: break
///     }
/// }
/// ```
public enum SwiftMuseError: Error, Equatable, Sendable {
    /// HTTP 400 — usually `CLAP_ENABLED=false` on the instance, or an invalid parameter.
    /// Carries the server's own `{"error": "..."}` message when present.
    case searchDisabled(String?)

    /// HTTP 503 — the sonic analysis has not been run, so there is no index to query.
    case notAnalysed

    /// HTTP 401 / 403 — the bearer token is missing, wrong, or expired.
    case unauthorized

    /// The configured base URL is not a usable absolute URL.
    case badURL

    /// A non-2xx status not covered by a more specific case.
    case httpError(statusCode: Int)

    /// A network-level failure before a usable response was received.
    case transport(String)

    /// A 2xx response whose body could not be decoded.
    case decoding(String)
}
