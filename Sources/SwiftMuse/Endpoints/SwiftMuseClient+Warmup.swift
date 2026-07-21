// SwiftMuseClient+Warmup.swift — SwiftMuse
//
// Loads the CLAP model ahead of a batch of searches. AudioMuse evicts the model
// after ten minutes idle, so a job that runs rarely always finds it cold.

import Foundation

extension SwiftMuseClient {

    /// Loads the CLAP model and resets its idle timer.
    ///
    /// Worth calling before a batch of searches: AudioMuse evicts the model after ~10 minutes idle,
    /// so an occasional job always finds it cold and would otherwise pay the load inside the first
    /// search's timeout.
    ///
    /// Failure is not fatal — search still works, just slower — so this returns `false` rather than
    /// throwing, and callers are expected to proceed either way.
    @discardableResult
    public func warmup() async -> Bool {
        do {
            _ = try await send(path: "/api/clap/warmup")
            return true
        } catch {
            return false
        }
    }
}
