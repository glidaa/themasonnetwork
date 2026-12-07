import XCTest
@testable import MasonNetwork

final class JokeServiceTests: XCTestCase {
    override func tearDown() {
        StubURLProtocol.handler = nil
        super.tearDown()
    }

    private func makeService(baseURL: String?) -> JokeService {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [StubURLProtocol.self]
        return JokeService(baseURL: baseURL.flatMap { URL(string: $0) }, session: URLSession(configuration: configuration))
    }

    private static func response(for request: URLRequest, status: Int, body: String) -> (HTTPURLResponse, Data) {
        let response = HTTPURLResponse(url: request.url!, statusCode: status, httpVersion: nil, headerFields: nil)!
        return (response, Data(body.utf8))
    }

    func testFetchesFromTheJokesRoute() async throws {
        var requestedURL: URL?
        StubURLProtocol.handler = { request in
            requestedURL = request.url
            return Self.response(for: request, status: 200, body: #"[{"id": "1", "title": "T", "joke": "J"}]"#)
        }

        let jokes = try await makeService(baseURL: "https://mason.example.com").fetchJokes()

        XCTAssertEqual(requestedURL, URL(string: "https://mason.example.com/jokes"))
        XCTAssertEqual(jokes.map(\.title), ["T"])
    }

    func testKeepsTheJokesRouteWhenTheBaseURLHasAPath() async throws {
        var requestedURL: URL?
        StubURLProtocol.handler = { request in
            requestedURL = request.url
            return Self.response(for: request, status: 200, body: "[]")
        }

        _ = try await makeService(baseURL: "https://mason.example.com/api/v1/").fetchJokes()

        XCTAssertEqual(requestedURL, URL(string: "https://mason.example.com/api/v1/jokes"))
    }

    func testFailsWhenNoServerIsConfigured() async {
        do {
            _ = try await makeService(baseURL: nil).fetchJokes()
            XCTFail("Expected an error")
        } catch {
            XCTAssertEqual(error as? JokeServiceError, .notConfigured)
        }
    }

    func testFailsWhenTheServerReturnsAnErrorStatus() async {
        StubURLProtocol.handler = { request in
            Self.response(for: request, status: 503, body: "Service Unavailable")
        }

        do {
            _ = try await makeService(baseURL: "https://mason.example.com").fetchJokes()
            XCTFail("Expected an error")
        } catch {
            XCTAssertEqual(error as? JokeServiceError, .badStatus(503))
        }
    }

    func testFailsWhenThePayloadIsNotAListOfHeadlines() async {
        StubURLProtocol.handler = { request in
            Self.response(for: request, status: 200, body: "<html>not the API</html>")
        }

        do {
            _ = try await makeService(baseURL: "https://mason.example.com").fetchJokes()
            XCTFail("Expected an error")
        } catch {
            XCTAssertTrue(error is DecodingError)
        }
    }
}

/// Answers the service's requests without touching the network.
final class StubURLProtocol: URLProtocol {
    static var handler: ((URLRequest) throws -> (HTTPURLResponse, Data))?

    override class func canInit(with request: URLRequest) -> Bool { true }

    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        guard let handler = Self.handler else { return }
        do {
            let (response, data) = try handler(request)
            client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
            client?.urlProtocol(self, didLoad: data)
            client?.urlProtocolDidFinishLoading(self)
        } catch {
            client?.urlProtocol(self, didFailWithError: error)
        }
    }

    override func stopLoading() {}
}
