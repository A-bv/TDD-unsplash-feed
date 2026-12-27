/// Loads a feed of Unsplash images. Callers depend on this behaviour,
/// not on a concrete source.
///
/// `@preconcurrency`: most loaders written before `Sendable` still compile.
@preconcurrency public protocol FeedLoader: Sendable {
    func load() async throws -> [UnsplashImage]
}
