import Foundation

/// One headline from The Mason Network: a news article paired with a
/// ChatGPT-written joke about it. Mirrors the `News` schema in `server/models/News.js`.
struct Joke: Identifiable, Equatable {
    var id: String
    var title: String
    var description: String?
    var author: String?
    var url: URL?
    var imageURL: URL?
    var joke: String
    var content: String?
    var source: String?
    var publishedAt: Date?
    var createdAt: Date?
    var updatedAt: Date?

    /// The joke as a quoted line, matching how the web client presents it.
    var quotedJoke: String {
        let text = joke.trimmingCharacters(in: .whitespacesAndNewlines)
        let quoteMarks: Set<Character> = ["\"", "“", "”"]
        if let first = text.first, quoteMarks.contains(first) { return text }
        return "“\(text)”"
    }
}

extension Joke: Decodable {
    private enum CodingKeys: String, CodingKey {
        case id
        case _id = "_id"
        case title, description, author, url
        case imageURL = "imageUrl"
        case joke, content, source, publishedAt, createdAt, updatedAt
    }

    init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        func text(_ key: CodingKeys) throws -> String? {
            try Self.clean(values.decodeIfPresent(String.self, forKey: key))
        }
        // Mongoose (Express `GET /jokes`) sends `_id` plus an `id` alias; AppSync sends `id`.
        id = try (text(.id) ?? text(._id)) ?? UUID().uuidString
        title = try text(.title) ?? ""
        description = try text(.description)
        author = try text(.author)
        url = Self.webURL(try text(.url))
        imageURL = Self.webURL(try text(.imageURL))
        joke = try text(.joke) ?? ""
        content = try text(.content)
        source = try text(.source)
        publishedAt = Self.parseDate(try text(.publishedAt))
        createdAt = Self.parseDate(try text(.createdAt))
        updatedAt = Self.parseDate(try text(.updatedAt))
    }

    /// The server stores the literal string "undefined" whenever a field was missing.
    static func clean(_ value: String?) -> String? {
        guard let value = value?.trimmingCharacters(in: .whitespacesAndNewlines),
              !value.isEmpty,
              value.lowercased() != "undefined",
              value.lowercased() != "null" else { return nil }
        return value
    }

    /// Only web links count. Anything else the server stored here (free text, relative
    /// paths, other schemes) would leave "Article Link" with nothing it can open.
    static func webURL(_ value: String?) -> URL? {
        guard let value = clean(value), let url = URL(string: value),
              let scheme = url.scheme?.lowercased(), ["http", "https"].contains(scheme) else { return nil }
        return url
    }

    private static let fractionalDateFormatter: ISO8601DateFormatter = {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return formatter
    }()
    private static let plainDateFormatter = ISO8601DateFormatter()

    /// Accepts both NewsAPI timestamps (`…:00Z`) and Mongoose ones (`…:00.123Z`).
    static func parseDate(_ value: String?) -> Date? {
        guard let value else { return nil }
        return fractionalDateFormatter.date(from: value) ?? plainDateFormatter.date(from: value)
    }
}
