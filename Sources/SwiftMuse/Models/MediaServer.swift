// MediaServer.swift — SwiftMuse
//
// The media servers an AudioMuse instance has been wired to, as reported by
// GET /api/servers. Used to resolve ServerScoping.defaultServer.

import Foundation

/// One media server known to an AudioMuse instance.
public struct MediaServer: Decodable, Sendable, Equatable, Identifiable {
    public let id: String
    public let name: String?

    enum CodingKeys: String, CodingKey {
        case id = "server_id"
        case name
    }

    public init(id: String, name: String? = nil) {
        self.id = id
        self.name = name
    }
}

/// The full `GET /api/servers` payload: the configured servers and which one is the default.
public struct MediaServerList: Decodable, Sendable, Equatable {
    public let servers: [MediaServer]
    public let defaultID: String?

    enum CodingKeys: String, CodingKey {
        case servers
        case defaultID = "default_id"
    }

    public init(servers: [MediaServer], defaultID: String? = nil) {
        self.servers = servers
        self.defaultID = defaultID
    }

    /// The server a scoped request should target: the reported default, else the first configured.
    public var resolvedDefault: String? {
        defaultID ?? servers.first?.id ?? servers.first?.name
    }
}
