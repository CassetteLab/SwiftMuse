// SwiftMuseClient.swift — SwiftMuse
//
// The main entry point for the SwiftMuse library.
//
// SwiftMuseClient is a Swift actor: it is thread-safe by construction and can be
// called from any concurrency context without additional synchronisation.
//
// Endpoint implementations live in separate extension files (SwiftMuseClient+*.swift)
// grouped by API area. This file defines the actor, its state, and the shared
// send(...) helper every endpoint uses.

import Foundation
import os

/// A Swift-native client for the [AudioMuse-AI](https://github.com/NeptuneHub/AudioMuse-AI) HTTP API.
///
/// Currently covers the CLAP text-search surface — sonic search from free text, the model warmup,
/// and the media-server listing used to scope results. These are the endpoints that answer
/// "give me tracks that *sound like* this phrase", with no seed track and no LLM.
///
/// ```swift
/// let config = SwiftMuseConfiguration(urlString: "http://nas.local:8000", token: "…")!
/// let client = SwiftMuseClient(configuration: config)
/// await client.warmup()                                  // optional: load the model first
/// let tracks = try await client.search(query: "energetic upbeat", limit: 50)
/// ```
///
/// ## Injecting a custom transport
///
/// ```swift
/// let client = SwiftMuseClient(configuration: config, transport: MyLoggingTransport())
/// ```
public actor SwiftMuseClient {

    /// The configuration this client was created with.
    public let configuration: SwiftMuseConfiguration

    let transport: any HTTPTransport
    private let logger: Logger

    /// Resolved once when scoping is `.defaultServer`: `nil` = not yet resolved,
    /// `.some(nil)` = resolved to no server, `.some(id)` = the server to scope to.
    private var resolvedScopeServer: String??

    /// Creates a client.
    ///
    /// - Parameters:
    ///   - configuration: Connection parameters. See ``SwiftMuseConfiguration``.
    ///   - transport: The HTTP transport. When `nil` (default), a ``URLSessionTransport`` is created
    ///     from the configuration's timeout.
    public init(configuration: SwiftMuseConfiguration, transport: (any HTTPTransport)? = nil) {
        self.configuration = configuration
        self.transport = transport ?? URLSessionTransport(requestTimeout: configuration.requestTimeout)
        if let subsystem = configuration.logSubsystem {
            self.logger = Logger(subsystem: subsystem, category: "SwiftMuseClient")
        } else {
            self.logger = Logger(.disabled)
        }
    }

    // MARK: - Scoping

    /// The `server` value to attach to a scoped request, resolving it once when needed.
    func scopeServer() async -> String? {
        switch configuration.serverScoping {
        case .none:
            return nil
        case .server(let id):
            return id
        case .defaultServer:
            if let cached = resolvedScopeServer { return cached }
            let resolved = (try? await listServers())?.resolvedDefault
            resolvedScopeServer = .some(resolved)
            logger.info("Scoping searches to server '\(resolved ?? "default", privacy: .public)'")
            return resolved
        }
    }

    // MARK: - Transport

    /// Builds and sends a request to `path`, applying auth, and maps the status to an error.
    /// Returns the raw body on 2xx.
    func send(path: String, method: String = "POST", jsonBody: [String: any Sendable]? = nil) async throws -> Data {
        guard let url = URL(string: path, relativeTo: configuration.baseURL) else {
            throw SwiftMuseError.badURL
        }
        var request = URLRequest(url: url, timeoutInterval: configuration.requestTimeout)
        request.httpMethod = method
        if let jsonBody {
            request.httpBody = try JSONSerialization.data(withJSONObject: jsonBody)
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        }
        if let token = configuration.token, !token.isEmpty {
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }

        let data: Data
        let response: HTTPURLResponse
        do {
            (data, response) = try await transport.data(for: request)
        } catch {
            throw SwiftMuseError.transport(String(describing: error))
        }

        logger.debug("\(method, privacy: .public) \(path, privacy: .public) → \(response.statusCode, privacy: .public)")
        switch response.statusCode {
        case 200...299: return data
        case 400:       throw SwiftMuseError.searchDisabled(Self.errorMessage(in: data))
        case 401, 403:  throw SwiftMuseError.unauthorized
        case 503:       throw SwiftMuseError.notAnalysed
        default:        throw SwiftMuseError.httpError(statusCode: response.statusCode)
        }
    }

    /// AudioMuse reports failures as `{"error": "..."}`. Returns nil when the body is not that shape.
    static func errorMessage(in data: Data) -> String? {
        guard let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { return nil }
        return object["error"] as? String
    }
}
