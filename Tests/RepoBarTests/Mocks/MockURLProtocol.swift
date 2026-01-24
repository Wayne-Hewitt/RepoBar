import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

/// Mock URL protocol for testing HTTP requests without network access.
/// Thread-safe implementation using a lock for static mutable properties.
final class MockURLProtocol: URLProtocol, @unchecked Sendable {
    /// Lock for thread-safe access to static properties.
    private static let lock = NSLock()

    /// Internal storage for request handler.
    nonisolated(unsafe) private static var _requestHandler: ((URLRequest) throws -> (HTTPURLResponse, Data))?

    /// Handler for incoming requests. Set this before running tests.
    static var requestHandler: ((URLRequest) throws -> (HTTPURLResponse, Data))? {
        get {
            lock.lock()
            defer { lock.unlock() }
            return _requestHandler
        }
        set {
            lock.lock()
            defer { lock.unlock() }
            _requestHandler = newValue
        }
    }

    /// Internal storage for recorded requests.
    nonisolated(unsafe) private static var _recordedRequests: [URLRequest] = []

    /// Recorded requests for verification.
    static var recordedRequests: [URLRequest] {
        get {
            lock.lock()
            defer { lock.unlock() }
            return _recordedRequests
        }
        set {
            lock.lock()
            defer { lock.unlock() }
            _recordedRequests = newValue
        }
    }

    /// Append a request to recorded requests (thread-safe).
    private static func recordRequest(_ request: URLRequest) {
        lock.lock()
        defer { lock.unlock() }
        _recordedRequests.append(request)
    }

    override class func canInit(with request: URLRequest) -> Bool {
        // Handle all requests
        return true
    }

    override class func canonicalRequest(for request: URLRequest) -> URLRequest {
        return request
    }

    override func startLoading() {
        MockURLProtocol.recordRequest(request)

        guard let handler = MockURLProtocol.requestHandler else {
            let error = NSError(
                domain: "MockURLProtocol",
                code: 0,
                userInfo: [NSLocalizedDescriptionKey: "No mock handler configured"]
            )
            client?.urlProtocol(self, didFailWithError: error)
            return
        }

        do {
            let (response, data) = try handler(request)
            client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
            client?.urlProtocol(self, didLoad: data)
            client?.urlProtocolDidFinishLoading(self)
        } catch {
            client?.urlProtocol(self, didFailWithError: error)
        }
    }

    override func stopLoading() {
        // Nothing to do
    }

    // MARK: - Test Helpers

    /// Reset state between tests.
    static func reset() {
        requestHandler = nil
        recordedRequests = []
    }

    /// Create a mock JSON response.
    static func mockJSONResponse<T: Encodable>(
        _ data: T,
        statusCode: Int = 200,
        headers: [String: String] = [:]
    ) -> (HTTPURLResponse, Data) {
        let encoder = JSONEncoder()
        encoder.keyEncodingStrategy = .convertToSnakeCase
        encoder.dateEncodingStrategy = .iso8601
        let responseData = try! encoder.encode(data)

        var allHeaders = headers
        allHeaders["Content-Type"] = "application/json"

        let response = HTTPURLResponse(
            url: URL(string: "https://api.github.com")!,
            statusCode: statusCode,
            httpVersion: "HTTP/1.1",
            headerFields: allHeaders
        )!

        return (response, responseData)
    }

    /// Create a mock error response.
    static func mockErrorResponse(statusCode: Int, message: String = "") -> (HTTPURLResponse, Data) {
        let response = HTTPURLResponse(
            url: URL(string: "https://api.github.com")!,
            statusCode: statusCode,
            httpVersion: "HTTP/1.1",
            headerFields: ["Content-Type": "application/json"]
        )!

        let errorBody = """
        {"message": "\(message)"}
        """

        return (response, errorBody.data(using: .utf8)!)
    }
}
