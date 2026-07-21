// SwiftMuseClient+Servers.swift — SwiftMuse
//
// Lists the media servers an AudioMuse instance is wired to. Used internally to
// resolve ServerScoping.defaultServer, and exposed for callers that need it.

import Foundation

extension SwiftMuseClient {

    /// The media servers this AudioMuse instance has analysed, plus which one is the default.
    ///
    /// Relevant only when an instance is wired to more than one media server; a single-server
    /// instance reports one entry.
    public func listServers() async throws -> MediaServerList {
        let data = try await send(path: "/api/servers", method: "GET")
        do {
            return try JSONDecoder().decode(MediaServerList.self, from: data)
        } catch {
            throw SwiftMuseError.decoding(String(describing: error))
        }
    }
}
