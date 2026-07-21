// SonicTrack.swift — SwiftMuse
//
// One track from a CLAP text search. Decodes only the stable, useful fields;
// AudioMuse may add more, and ignoring the rest keeps this resilient to growth.

import Foundation

/// A single result from ``SwiftMuseClient/search(query:limit:)``.
///
/// - Note: `itemID` is normally the media server's own track id, usable directly against that server.
///   When AudioMuse's catalogue has no mapping for a track it can instead return an internal
///   canonical id (prefixed `fp_`), which the media server will not recognise — check
///   ``hasInternalID`` and fall back to matching by ``title`` / ``author`` if you need to.
public struct SonicTrack: Decodable, Sendable, Equatable {
    /// The track id. Usually the media server's id; occasionally an internal `fp_` id — see
    /// ``hasInternalID``.
    public let itemID: String

    public let title: String?

    /// The artist. AudioMuse names this field `author` on the CLAP endpoint (it is `artist` on other
    /// routes — the API is not consistent, so this type is not shared with them).
    public let author: String?

    public let album: String?

    /// Cosine similarity to the query, when the endpoint reports it.
    public let similarity: Double?

    public let topGenre: String?

    enum CodingKeys: String, CodingKey {
        case itemID = "item_id"
        case title, author, album, similarity
        case topGenre = "top_genre"
    }

    /// The prefix AudioMuse uses for its internal canonical ids.
    public static let internalIDPrefix = "fp_"

    /// True when ``itemID`` is an internal AudioMuse id rather than a media-server id.
    public var hasInternalID: Bool { itemID.hasPrefix(Self.internalIDPrefix) }

    public init(itemID: String, title: String? = nil, author: String? = nil, album: String? = nil, similarity: Double? = nil, topGenre: String? = nil) {
        self.itemID = itemID
        self.title = title
        self.author = author
        self.album = album
        self.similarity = similarity
        self.topGenre = topGenre
    }
}
