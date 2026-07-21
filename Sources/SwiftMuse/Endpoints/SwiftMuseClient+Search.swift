// SwiftMuseClient+Search.swift — SwiftMuse
//
// The CLAP text search: the core of the library. Returns tracks whose audio
// matches a free-text prompt, using AudioMuse's CLAP embeddings — no seed track,
// no LLM, deterministic for a given index.

import Foundation

private struct ClapSearchResponse: Decodable {
    let results: [SonicTrack]
}

extension SwiftMuseClient {

    /// Free-text sonic search: returns tracks whose *sound* matches `query`.
    ///
    /// CLAP embeds audio against English text, so prompts like `"energetic upbeat"` or
    /// `"late night calm piano"` work best. Results are ordered by similarity, most similar first,
    /// and are deterministic for a given index.
    ///
    /// - Parameters:
    ///   - query: The free-text prompt. Must be non-empty.
    ///   - limit: Maximum results. AudioMuse clamps this to `1...500`.
    /// - Returns: The matching tracks, in similarity order. May include internal `fp_` ids — see
    ///   ``SonicTrack/hasInternalID``.
    public func search(query: String, limit: Int = 100) async throws -> [SonicTrack] {
        var body: [String: any Sendable] = ["query": query, "limit": limit]
        if let server = await scopeServer() { body["server"] = server }
        let data = try await send(path: "/api/clap/search", jsonBody: body)
        do {
            return try JSONDecoder().decode(ClapSearchResponse.self, from: data).results
        } catch {
            throw SwiftMuseError.decoding(String(describing: error))
        }
    }
}
