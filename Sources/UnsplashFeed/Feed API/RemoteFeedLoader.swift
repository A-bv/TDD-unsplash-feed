import Foundation

/// Loads the Unsplash feed over HTTP.
public final class RemoteFeedLoader: FeedLoader {
    private let url: URL
    private let client: HTTPClient

    public enum Error: Swift.Error, Hashable {
        case connectivity
        /// Unsplash answered with an error, e.g. 401 for a wrong access key
        /// or 503 when it's down.
        case errorResponse(statusCode: Int)
        case invalidData
    }

    public init(url: URL, client: HTTPClient) {
        self.url = url
        self.client = client
    }

    public func load() async throws -> [UnsplashImage] {
        let data: Data
        let response: HTTPURLResponse
        do {
            (data, response) = try await client.get(from: url)
        } catch {
            // `URLError.cancelled` alone is not enough: URLSession also sends
            // it when the app's own certificate check refuses the server.
            if Task.isCancelled || error is CancellationError {
                throw CancellationError()
            }
            throw Error.connectivity
        }

        return try UnsplashImageMapper.map(data, from: response)
    }
}
