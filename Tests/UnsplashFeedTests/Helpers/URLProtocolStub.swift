import Foundation

/// Intercepts URL loading so `URLSessionHTTPClient` can be tested against
/// canned responses instead of the real network.
final class URLProtocolStub: URLProtocol {
    private struct Stub {
        let data: Data?
        let response: URLResponse?
        let error: Error?
        var isPending = false
    }

    private static var stub: Stub?
    private static var requestObserver: ((URLRequest) -> Void)?

    static func stub(data: Data?, response: URLResponse?, error: Error?) {
        stub = Stub(data: data, response: response, error: error)
    }

    /// The request starts but never gets an answer, so a test can cancel it
    /// while it is running.
    static func stubPendingRequest() {
        stub = Stub(data: nil, response: nil, error: nil, isPending: true)
    }

    static func observeRequests(_ observer: @escaping (URLRequest) -> Void) {
        requestObserver = observer
    }

    /// A session wired to this stub. Use it as the client's session so no
    /// real requests escape the test.
    static func makeSession() -> URLSession {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [URLProtocolStub.self]
        return URLSession(configuration: configuration)
    }

    static func reset() {
        stub = nil
        requestObserver = nil
    }

    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        if let observer = URLProtocolStub.requestObserver {
            observer(request)
        }

        if URLProtocolStub.stub?.isPending == true { return }

        // Same order as a real server: the response, then the data.
        if let response = URLProtocolStub.stub?.response {
            client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        }
        if let data = URLProtocolStub.stub?.data {
            client?.urlProtocol(self, didLoad: data)
        }
        if let error = URLProtocolStub.stub?.error {
            client?.urlProtocol(self, didFailWithError: error)
        } else {
            client?.urlProtocolDidFinishLoading(self)
        }
    }

    override func stopLoading() {}
}
