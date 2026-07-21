// URLSessionTransport.swift — SwiftMuse
//
// The default HTTPTransport, backed by URLSession. SwiftMuseClient creates one
// automatically from the configuration's timeout; pass your own to customise the
// session (proxying, certificate pinning, a shared session, …).

import Foundation

/// The default ``HTTPTransport``, wrapping `URLSession`.
public struct URLSessionTransport: HTTPTransport, Sendable {
    private let session: URLSession

    /// Wraps an existing `URLSession`.
    public init(session: URLSession) {
        self.session = session
    }

    /// Builds a session from a request timeout (seconds), generous by default because a cold CLAP
    /// model has to load before the first search can answer.
    public init(requestTimeout: TimeInterval = 120) {
        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = requestTimeout
        config.timeoutIntervalForResource = requestTimeout
        self.session = URLSession(configuration: config)
    }

    public func data(for request: URLRequest) async throws -> (Data, HTTPURLResponse) {
        let (data, response) = try await session.data(for: request)
        guard let http = response as? HTTPURLResponse else {
            throw SwiftMuseError.transport("Non-HTTP response")
        }
        return (data, http)
    }
}
