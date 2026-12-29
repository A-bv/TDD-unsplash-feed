import XCTest
@testable import UnsplashFeed

/// Integration tests for the composition root. These drive the *real*
/// `UnsplashFeed.makeRemoteFeedLoader` — endpoint + URLSession client + loader +
/// mapper wired together — against a `URLProtocol`-stubbed session, so no
/// live network is hit while still exercising the assembled stack.
final class UnsplashFeedIntegrationTests: XCTestCase {

    override func tearDown() {
        URLProtocolStub.reset()
        super.tearDown()
    }

    func test_makeRemoteFeedLoader_deliversMappedImagesThroughFullStack() async throws {
        var observedRequest: URLRequest?
        URLProtocolStub.observeRequests { observedRequest = $0 }
        URLProtocolStub.stub(data: Data(unsplashPhotosJSON.utf8), response: ok(), error: nil)

        let sut = UnsplashFeed.makeRemoteFeedLoader(accessKey: "TEST_KEY", session: URLProtocolStub.makeSession())
        let images = try await sut.load()

        // The mapper produced the domain model from the endpoint's response...
        XCTAssertEqual(images.map(\.id), ["abc"])
        XCTAssertEqual(images.first?.authorName, "Jane Doe")
        XCTAssertEqual(images.first?.description, "a scenic mountain view") // alt_description fallback

        // ...and the request actually routed through UnsplashEndpoint.
        XCTAssertEqual(observedRequest?.url?.host, "api.unsplash.com")
        XCTAssertEqual(observedRequest?.url?.path, "/photos")
        XCTAssertTrue(observedRequest?.url?.query?.contains("client_id=TEST_KEY") ?? false)
    }

    func test_makeRemoteFeedLoader_deliversCancellationErrorWhenTaskIsCancelled() async {
        URLProtocolStub.stub(data: Data(unsplashPhotosJSON.utf8), response: ok(), error: nil)
        let sut = UnsplashFeed.makeRemoteFeedLoader(accessKey: "TEST_KEY", session: URLProtocolStub.makeSession())

        let task = Task {
            withUnsafeCurrentTask { $0?.cancel() }
            return try await sut.load()
        }

        do {
            _ = try await task.value
            XCTFail("Expected to throw CancellationError, but returned successfully")
        } catch {
            XCTAssertTrue(error is CancellationError, "Expected CancellationError, got \(error) instead")
        }
    }

    func test_makeRemoteFeedLoader_deliversCancellationErrorWhenCancelledWhileLoading() async {
        let requestStarted = expectation(description: "Wait for the request to start")
        URLProtocolStub.observeRequests { _ in requestStarted.fulfill() }
        URLProtocolStub.stubPendingRequest()
        let sut = UnsplashFeed.makeRemoteFeedLoader(accessKey: "TEST_KEY", session: URLProtocolStub.makeSession())

        let task = Task { try await sut.load() }
        await fulfillment(of: [requestStarted], timeout: 10)
        task.cancel()

        do {
            _ = try await task.value
            XCTFail("Expected to throw CancellationError, but returned successfully")
        } catch {
            XCTAssertTrue(error is CancellationError, "Expected CancellationError, got \(error) instead")
        }
    }

    // MARK: - Helpers

    private func ok() -> HTTPURLResponse {
        HTTPURLResponse(url: URL(string: "https://api.unsplash.com/photos")!,
                        statusCode: 200, httpVersion: nil, headerFields: nil)!
    }

    private let unsplashPhotosJSON = """
    [
      {
        "id": "abc",
        "description": null,
        "alt_description": "a scenic mountain view",
        "urls": { "regular": "https://images.unsplash.com/photo-abc" },
        "user": { "name": "Jane Doe" }
      }
    ]
    """
}
