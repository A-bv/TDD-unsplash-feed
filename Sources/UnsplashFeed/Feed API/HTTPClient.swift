import Foundation

/// Performs HTTP requests on behalf of the API layer.
///
/// `@preconcurrency`: most clients written before `Sendable` still compile.
@preconcurrency public protocol HTTPClient: Sendable {
    func get(from url: URL) async throws -> (Data, HTTPURLResponse)
}
