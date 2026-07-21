// MockHTTPTransport.swift — SwiftMuseTests
//
// A stub HTTPTransport that replays canned responses per path and records the
// requests it saw, so the client can be tested without a network.

import Foundation
@testable import SwiftMuse

final class MockHTTPTransport: HTTPTransport, @unchecked Sendable {
    struct Stub { let status: Int; let body: Data }

    private let lock = NSLock()
    private var stubs: [String: Stub] = [:]
    private(set) var requests: [URLRequest] = []

    /// Stub the response for a path (matched on `url.path`).
    func stub(path: String, status: Int = 200, json: String) {
        lock.withLock { stubs[path] = Stub(status: status, body: Data(json.utf8)) }
    }

    func data(for request: URLRequest) async throws -> (Data, HTTPURLResponse) {
        lock.withLock { requests.append(request) }
        let path = request.url?.path ?? ""
        let stub = lock.withLock { stubs[path] } ?? Stub(status: 404, body: Data("{}".utf8))
        let response = HTTPURLResponse(url: request.url!, statusCode: stub.status, httpVersion: nil, headerFields: nil)!
        return (stub.body, response)
    }

    // MARK: - Introspection helpers

    var lastRequest: URLRequest? { lock.withLock { requests.last } }

    /// Reads the JSON body a request carried (URLRequest keeps it in httpBody for our constructed
    /// requests, since the client sets httpBody directly).
    func jsonBody(forPath path: String) -> [String: Any]? {
        lock.withLock {
            guard let req = requests.last(where: { $0.url?.path == path }), let body = req.httpBody else { return nil }
            return (try? JSONSerialization.jsonObject(with: body)) as? [String: Any]
        }
    }

    func authorizationHeader(forPath path: String) -> String? {
        lock.withLock {
            requests.last(where: { $0.url?.path == path })?.value(forHTTPHeaderField: "Authorization")
        }
    }
}
