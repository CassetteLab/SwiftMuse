// HTTPTransport.swift — SwiftMuse
//
// Defines the HTTPTransport protocol: the single seam between SwiftMuseClient
// and the network layer.
//
// Inject a custom conformance via SwiftMuseClient(configuration:transport:) to:
//   - Add request logging
//   - Pin SSL certificates
//   - Route through a proxy
//   - Stub network calls in tests (see MockHTTPTransport in the test target)

import Foundation

/// Performs a single HTTP request and returns the raw response.
///
/// The default implementation is ``URLSessionTransport``, which wraps `URLSession`.
/// Inject a custom conformance to intercept or replace network calls.
///
/// > Warning: **Never log the full `URLRequest` or its `Authorization` header.**
/// > An AudioMuse instance may be protected by a bearer token; log only safe fields
/// > such as the HTTP method, path, or response status code.
public protocol HTTPTransport: Sendable {
    /// Executes the request and returns the response body and HTTP metadata.
    ///
    /// - Parameter request: The fully constructed `URLRequest` to execute.
    /// - Returns: A tuple of the response body and the HTTP response metadata.
    /// - Throws: Any error encountered during the network call (typically `URLError`).
    func data(for request: URLRequest) async throws -> (Data, HTTPURLResponse)
}
