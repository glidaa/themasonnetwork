import XCTest
@testable import MasonNetwork

final class HomeViewModelTests: XCTestCase {
    override func tearDown() {
        StubURLProtocol.handler = nil
        super.tearDown()
    }

    /// A service whose requests are answered by `StubURLProtocol.handler`.
    private func stubbedService() -> JokeService {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [StubURLProtocol.self]
        return JokeService(baseURL: URL(string: "https://mason.example.com"), session: URLSession(configuration: configuration))
    }

    private func headline(_ id: String) -> String {
        #"{"id": "\#(id)", "title": "Headline \#(id)", "joke": "Joke \#(id)"}"#
    }

    private func serveHeadlines(_ ids: [String]) {
        StubURLProtocol.handler = { request in
            let response = HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
            return (response, Data("[\(ids.map(self.headline).joined(separator: ", "))]".utf8))
        }
    }

    @MainActor
    func testLoadsHeadlinesFromTheServer() async {
        serveHeadlines(["1", "2"])
        let model = HomeViewModel(service: stubbedService())

        await model.loadIfNeeded()

        XCTAssertEqual(model.jokes.map(\.title), ["Headline 1", "Headline 2"])
        XCTAssertEqual(model.currentJoke?.title, "Headline 1")
        XCTAssertFalse(model.isShowingSamples)
        XCTAssertNil(model.notice)
    }

    @MainActor
    func testFallsBackToSampleHeadlinesWhenNoServerIsConfigured() async {
        let model = HomeViewModel(service: JokeService(baseURL: nil))

        await model.loadIfNeeded()

        XCTAssertTrue(model.isShowingSamples)
        XCTAssertFalse(model.jokes.isEmpty)
        XCTAssertEqual(model.notice, "No server is configured yet, so these are sample headlines.")
    }

    @MainActor
    func testFallsBackToSampleHeadlinesWhenTheServerIsUnreachable() async {
        StubURLProtocol.handler = { _ in throw URLError(.cannotConnectToHost) }
        let model = HomeViewModel(service: stubbedService())

        await model.loadIfNeeded()

        XCTAssertTrue(model.isShowingSamples)
        XCTAssertEqual(model.notice, "Couldn't reach the server, so these are sample headlines.")
    }

    @MainActor
    func testFailedRefreshKeepsHeadlinesAlreadyLoadedFromTheServer() async {
        serveHeadlines(["1"])
        let model = HomeViewModel(service: stubbedService())
        await model.loadIfNeeded()
        XCTAssertEqual(model.jokes.map(\.title), ["Headline 1"])

        StubURLProtocol.handler = { _ in throw URLError(.notConnectedToInternet) }
        await model.refresh()

        XCTAssertEqual(model.jokes.map(\.title), ["Headline 1"])
        XCTAssertFalse(model.isShowingSamples)
        XCTAssertEqual(model.notice, "Couldn't refresh. Showing the last headlines that loaded.")
    }

    @MainActor
    func testRefreshAfterAFailureReplacesTheSampleHeadlines() async {
        StubURLProtocol.handler = { _ in throw URLError(.cannotConnectToHost) }
        let model = HomeViewModel(service: stubbedService())
        await model.loadIfNeeded()
        XCTAssertTrue(model.isShowingSamples)

        serveHeadlines(["1"])
        await model.refresh()

        XCTAssertEqual(model.jokes.map(\.title), ["Headline 1"])
        XCTAssertFalse(model.isShowingSamples)
        XCTAssertNil(model.notice)
    }

    @MainActor
    func testSteppingStopsAtEitherEnd() async {
        let model = HomeViewModel(service: JokeService(baseURL: nil))
        await model.loadIfNeeded()
        let last = model.jokes.count - 1

        model.showPrevious()
        XCTAssertEqual(model.currentIndex, 0)

        for _ in 0..<(last + 5) { model.showNext() }
        XCTAssertEqual(model.currentIndex, last)

        model.showPrevious()
        XCTAssertEqual(model.currentIndex, last - 1)
    }

    func testSampleNoticeExplainsEachFailure() {
        XCTAssertEqual(
            HomeViewModel.sampleNotice(for: JokeServiceError.badStatus(500)),
            "The server returned an error (500), so these are sample headlines."
        )
        XCTAssertTrue(HomeViewModel.sampleNotice(for: URLError(.timedOut)).hasPrefix("Couldn't reach the server"))
    }
}
