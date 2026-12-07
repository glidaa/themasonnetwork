import XCTest
@testable import MasonNetwork

final class JokeTests: XCTestCase {
    private func decode(_ json: String) throws -> [Joke] {
        try JSONDecoder().decode([Joke].self, from: Data(json.utf8))
    }

    func testDecodesResponseFromExpressServer() throws {
        // The shape of `GET /jokes`: Mongoose sends `_id` plus an `id` alias and a `__v` counter.
        let jokes = try decode("""
        [{
          "_id": "6439a1b2c3d4e5f6a7b8c9d0", "id": "6439a1b2c3d4e5f6a7b8c9d0", "__v": 0,
          "title": "Headline", "description": "Subheading", "author": "A Reporter",
          "url": "https://example.com/a", "imageUrl": "https://example.com/a.jpg", "joke": "Funny take",
          "content": "Body", "source": "An Outlet",
          "publishedAt": "2026-12-01T09:15:00Z", "createdAt": "2026-12-01T10:00:00.123Z"
        }]
        """)

        let joke = try XCTUnwrap(jokes.first)
        XCTAssertEqual(joke.id, "6439a1b2c3d4e5f6a7b8c9d0")
        XCTAssertEqual(joke.title, "Headline")
        XCTAssertEqual(joke.description, "Subheading")
        XCTAssertEqual(joke.author, "A Reporter")
        XCTAssertEqual(joke.url, URL(string: "https://example.com/a"))
        XCTAssertEqual(joke.imageURL, URL(string: "https://example.com/a.jpg"))
        XCTAssertEqual(joke.joke, "Funny take")
        XCTAssertEqual(joke.content, "Body")
        XCTAssertEqual(joke.source, "An Outlet")
        XCTAssertEqual(joke.publishedAt, ISO8601DateFormatter().date(from: "2026-12-01T09:15:00Z"))
        XCTAssertEqual(joke.createdAt, fractionalDateFormatter.date(from: "2026-12-01T10:00:00.123Z"))
    }

    private var fractionalDateFormatter: ISO8601DateFormatter {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return formatter
    }

    func testFallsBackToMongoIDWhenAliasIsMissing() throws {
        let jokes = try decode(#"[{"_id": "abc123", "title": "T", "joke": "J"}]"#)
        XCTAssertEqual(jokes.first?.id, "abc123")
        XCTAssertNil(jokes.first?.url)
        XCTAssertNil(jokes.first?.author)
        XCTAssertNil(jokes.first?.publishedAt)
    }

    func testAssignsAnIDWhenTheRecordHasNone() throws {
        let jokes = try decode(#"[{"title": "T", "joke": "J"}]"#)
        XCTAssertFalse(try XCTUnwrap(jokes.first).id.isEmpty)
    }

    func testUndefinedStringsAreTreatedAsMissingValues() throws {
        // The server saves the literal "undefined" whenever NewsAPI left a field empty.
        let jokes = try decode("""
        [{"id": "1", "title": "T", "joke": "J", "url": "undefined", "imageUrl": "undefined",
          "author": "undefined", "source": " null ", "description": "  "}]
        """)

        let joke = try XCTUnwrap(jokes.first)
        XCTAssertNil(joke.url)
        XCTAssertNil(joke.imageURL)
        XCTAssertNil(joke.author)
        XCTAssertNil(joke.source)
        XCTAssertNil(joke.description)
    }

    func testOnlyWebLinksCountAsURLs() throws {
        let jokes = try decode(#"""
        [
          {"id": "1", "title": "T", "joke": "J", "url": "not a url", "imageUrl": "/images/1.jpg"},
          {"id": "2", "title": "T", "joke": "J", "url": "javascript:alert(1)", "imageUrl": "ftp://example.com/1.jpg"},
          {"id": "3", "title": "T", "joke": "J", "url": "HTTPS://example.com/a", "imageUrl": "http://example.com/1.jpg"}
        ]
        """#)

        XCTAssertEqual(jokes.map(\.url), [nil, nil, URL(string: "HTTPS://example.com/a")])
        XCTAssertEqual(jokes.map(\.imageURL), [nil, nil, URL(string: "http://example.com/1.jpg")])
    }

    func testQuotedJokeWrapsBareTextInQuotes() {
        var joke = Joke(id: "1", title: "", description: nil, author: nil, url: nil, imageURL: nil,
                        joke: "  A funny line.  ", content: nil, source: nil,
                        publishedAt: nil, createdAt: nil, updatedAt: nil)
        XCTAssertEqual(joke.quotedJoke, "“A funny line.”")

        joke.joke = "\"Already quoted.\""
        XCTAssertEqual(joke.quotedJoke, "\"Already quoted.\"")
    }

    func testBundledSampleHeadlinesDecode() throws {
        let jokes = JokeService.loadSampleJokes(bundle: Bundle.main)
        XCTAssertFalse(jokes.isEmpty)
        for joke in jokes {
            XCTAssertFalse(joke.title.isEmpty)
            XCTAssertFalse(joke.joke.isEmpty)
            XCTAssertNotNil(joke.url, "Sample headlines should link somewhere so Article Link can be tried")
        }
        XCTAssertEqual(Set(jokes.map(\.id)).count, jokes.count, "IDs should be unique")
    }
}
