import XCTest
import UnsplashFeed

/// An app in Swift 6 mode can only share these types between tasks when
/// they are `Sendable`. The tests build in Swift 5 mode, where a missing
/// conformance is not an error, so they check which `isSendable` overload
/// the compiler picks.
final class SendableTests: XCTestCase {

    func test_isSendable_isFalseForANonSendableType() {
        XCTAssertFalse(isSendable(NonSendable.self))
    }

    func test_publicTypes_areSendable() {
        XCTAssertTrue(isSendable(UnsplashImage.self))
        XCTAssertTrue(isSendable((any FeedLoader).self))
        XCTAssertTrue(isSendable((any HTTPClient).self))
        XCTAssertTrue(isSendable(RemoteFeedLoader.self))
        XCTAssertTrue(isSendable(URLSessionHTTPClient.self))
    }

    // MARK: - Helpers

    private final class NonSendable { var value = 0 }

    private func isSendable<T>(_: T.Type) -> Bool { false }
    private func isSendable<T: Sendable>(_: T.Type) -> Bool { true }
}
