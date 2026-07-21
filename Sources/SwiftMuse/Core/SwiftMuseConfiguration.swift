// SwiftMuseConfiguration.swift — SwiftMuse
//
// Static parameters for connecting to an AudioMuse-AI instance: the base URL, an
// optional bearer token, the request timeout, and how results are scoped to a
// media server. Value type, fully Sendable — construct once and pass to the client.

import Foundation

// MARK: - Server scoping

/// How search results are scoped to one of the media servers AudioMuse has analysed.
///
/// AudioMuse can be wired to several media servers. Its result ids are only meaningful for one of
/// them, so a request may name a `server`. Choose the policy that matches your setup.
public enum ServerScoping: Sendable, Equatable {
    /// Send no `server` parameter — AudioMuse answers for its default server. The right choice for a
    /// single-server instance, and the default.
    case none

    /// Read `GET /api/servers` once and scope every search to the reported default server.
    case defaultServer

    /// Scope to a specific server, by the id or display name AudioMuse knows it under.
    case server(String)
}

// MARK: - Configuration

/// Everything needed to reach an AudioMuse-AI instance.
public struct SwiftMuseConfiguration: Sendable {
    /// Base URL of the instance, e.g. `http://nas.local:8000`.
    public let baseURL: URL

    /// Bearer token, or `nil` for an instance running with `AUTH_ENABLED=false`.
    public let token: String?

    /// Per-request timeout used by the default transport. Generous, because a cold CLAP model loads
    /// before the first search can answer.
    public let requestTimeout: TimeInterval

    /// How search results are scoped to a media server. Defaults to ``ServerScoping/none``.
    public let serverScoping: ServerScoping

    /// If non-nil, enables `os.Logger` output under this subsystem. Off by default so a library
    /// consumer opts in rather than being logged for.
    public let logSubsystem: String?

    public init(
        baseURL: URL,
        token: String? = nil,
        requestTimeout: TimeInterval = 120,
        serverScoping: ServerScoping = .none,
        logSubsystem: String? = nil
    ) {
        self.baseURL = baseURL
        self.token = token
        self.requestTimeout = requestTimeout
        self.serverScoping = serverScoping
        self.logSubsystem = logSubsystem
    }

    /// Convenience initializer from a URL string. Returns `nil` when the string is not a usable
    /// absolute URL (no scheme or host).
    public init?(
        urlString: String,
        token: String? = nil,
        requestTimeout: TimeInterval = 120,
        serverScoping: ServerScoping = .none,
        logSubsystem: String? = nil
    ) {
        let trimmed = urlString.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let url = URL(string: trimmed), url.scheme != nil, url.host != nil else { return nil }
        self.init(
            baseURL: url,
            token: token,
            requestTimeout: requestTimeout,
            serverScoping: serverScoping,
            logSubsystem: logSubsystem
        )
    }
}

extension SwiftMuseConfiguration: CustomStringConvertible, CustomDebugStringConvertible {
    /// Redacts the token so it never appears in logs or the debugger.
    public var description: String {
        "SwiftMuseConfiguration(baseURL: \(baseURL.absoluteString), token: \(token == nil ? "nil" : "[REDACTED]"), scoping: \(serverScoping))"
    }
    public var debugDescription: String { description }
}
