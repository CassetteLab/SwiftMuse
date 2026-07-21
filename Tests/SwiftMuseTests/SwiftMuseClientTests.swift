// SwiftMuseClientTests.swift — SwiftMuseTests
//
// Behaviour of SwiftMuseClient over a mocked transport: search decoding, server
// scoping, status-code mapping, the optional token, and warmup.

import Testing
import Foundation
@testable import SwiftMuse

private func makeClient(scoping: ServerScoping = .none, token: String? = nil, transport: MockHTTPTransport) -> SwiftMuseClient {
    let config = SwiftMuseConfiguration(baseURL: URL(string: "http://muse.local:8000")!, token: token, serverScoping: scoping)
    return SwiftMuseClient(configuration: config, transport: transport)
}

@Suite("SwiftMuseClient — search")
struct SearchTests {

    @Test("decodes results in server order")
    func decodesResults() async throws {
        let mock = MockHTTPTransport()
        mock.stub(path: "/api/clap/search",
                  json: #"{"results":[{"item_id":"a","title":"One","author":"X","similarity":0.9},{"item_id":"b","title":"Two"}]}"#)
        let client = makeClient(transport: mock)

        let tracks = try await client.search(query: "calm", limit: 10)

        #expect(tracks.map(\.itemID) == ["a", "b"])
        #expect(tracks[0].author == "X")
        #expect(tracks[0].similarity == 0.9)
    }

    @Test("sends the query and limit in the JSON body")
    func sendsQueryAndLimit() async throws {
        let mock = MockHTTPTransport()
        mock.stub(path: "/api/clap/search", json: #"{"results":[]}"#)
        let client = makeClient(transport: mock)

        _ = try await client.search(query: "energetic upbeat", limit: 42)

        let body = mock.jsonBody(forPath: "/api/clap/search")
        #expect(body?["query"] as? String == "energetic upbeat")
        #expect(body?["limit"] as? Int == 42)
    }

    @Test("an internal fp_ id is flagged, a normal id is not")
    func internalIdFlag() async throws {
        let mock = MockHTTPTransport()
        mock.stub(path: "/api/clap/search",
                  json: #"{"results":[{"item_id":"fp_dead"},{"item_id":"G90Au1giwNr8o1HXhxiXpM"}]}"#)
        let client = makeClient(transport: mock)

        let tracks = try await client.search(query: "calm")

        #expect(tracks[0].hasInternalID)
        #expect(tracks[1].hasInternalID == false)
    }

    @Test("an empty result decodes to an empty array, not an error")
    func emptyResult() async throws {
        let mock = MockHTTPTransport()
        mock.stub(path: "/api/clap/search", json: #"{"results":[]}"#)
        let client = makeClient(transport: mock)
        #expect(try await client.search(query: "calm").isEmpty)
    }
}

@Suite("SwiftMuseClient — scoping")
struct ScopingTests {

    @Test("no scoping sends no server parameter")
    func noScoping() async throws {
        let mock = MockHTTPTransport()
        mock.stub(path: "/api/clap/search", json: #"{"results":[]}"#)
        let client = makeClient(scoping: .none, transport: mock)

        _ = try await client.search(query: "calm")

        #expect(mock.jsonBody(forPath: "/api/clap/search")?["server"] == nil)
    }

    @Test("explicit scoping sends that server")
    func explicitScoping() async throws {
        let mock = MockHTTPTransport()
        mock.stub(path: "/api/clap/search", json: #"{"results":[]}"#)
        let client = makeClient(scoping: .server("nav1"), transport: mock)

        _ = try await client.search(query: "calm")

        #expect(mock.jsonBody(forPath: "/api/clap/search")?["server"] as? String == "nav1")
    }

    @Test("default scoping resolves via /api/servers once, then reuses it")
    func defaultScopingResolvesOnce() async throws {
        let mock = MockHTTPTransport()
        mock.stub(path: "/api/servers", json: #"{"servers":[{"server_id":"nav1","name":"Navidrome"}],"default_id":"nav1"}"#)
        mock.stub(path: "/api/clap/search", json: #"{"results":[]}"#)
        let client = makeClient(scoping: .defaultServer, transport: mock)

        _ = try await client.search(query: "one")
        _ = try await client.search(query: "two")

        #expect(mock.jsonBody(forPath: "/api/clap/search")?["server"] as? String == "nav1")
        // /api/servers hit exactly once across two searches.
        #expect(mock.requests.filter { $0.url?.path == "/api/servers" }.count == 1)
    }
}

@Suite("SwiftMuseClient — status mapping & auth")
struct StatusAndAuthTests {

    @Test("status codes map to distinguishable errors")
    func statusMapping() async {
        let cases: [(Int, SwiftMuseError)] = [
            (400, .searchDisabled("CLAP text search is disabled.")),
            (401, .unauthorized),
            (403, .unauthorized),
            (503, .notAnalysed),
            (500, .httpError(statusCode: 500)),
        ]
        for (status, expected) in cases {
            let mock = MockHTTPTransport()
            mock.stub(path: "/api/clap/search", status: status, json: #"{"error":"CLAP text search is disabled."}"#)
            let client = makeClient(transport: mock)
            await #expect(throws: expected, "HTTP \(status)") {
                try await client.search(query: "calm")
            }
        }
    }

    @Test("a token is sent as a bearer header; none is sent when absent")
    func tokenHeader() async throws {
        let withToken = MockHTTPTransport()
        withToken.stub(path: "/api/clap/search", json: #"{"results":[]}"#)
        _ = try await makeClient(token: "secret", transport: withToken).search(query: "x")
        #expect(withToken.authorizationHeader(forPath: "/api/clap/search") == "Bearer secret")

        let noToken = MockHTTPTransport()
        noToken.stub(path: "/api/clap/search", json: #"{"results":[]}"#)
        _ = try await makeClient(token: nil, transport: noToken).search(query: "x")
        #expect(noToken.authorizationHeader(forPath: "/api/clap/search") == nil)
    }

    @Test("warmup returns true on success and false on failure, never throwing")
    func warmup() async {
        let ok = MockHTTPTransport()
        ok.stub(path: "/api/clap/warmup", json: #"{"loaded":true}"#)
        #expect(await makeClient(transport: ok).warmup())

        let fail = MockHTTPTransport()
        fail.stub(path: "/api/clap/warmup", status: 503, json: #"{}"#)
        #expect(await makeClient(transport: fail).warmup() == false)
    }

    @Test("a bad configuration URL is rejected at construction")
    func badConfig() {
        #expect(SwiftMuseConfiguration(urlString: "not a url") == nil)
        #expect(SwiftMuseConfiguration(urlString: "") == nil)
        #expect(SwiftMuseConfiguration(urlString: "http://muse.local:8000") != nil)
    }
}
