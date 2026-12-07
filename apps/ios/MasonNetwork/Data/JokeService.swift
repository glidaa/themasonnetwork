import Foundation

enum JokeServiceError: LocalizedError, Equatable {
    /// `MASON_BACKEND_URL` is empty, so there is nowhere to load headlines from.
    case notConfigured
    case badStatus(Int)
    case invalidResponse
}

/// Reads headlines from the Express server in `server/`.
struct JokeService {
    /// Route registered in `server/routes/jokes.js`.
    private static let path = "jokes"

    /// Short timeouts keep the fallback to sample headlines quick when nothing is listening.
    private static let session: URLSession = {
        let configuration = URLSessionConfiguration.default
        configuration.timeoutIntervalForRequest = 10
        configuration.waitsForConnectivity = false
        return URLSession(configuration: configuration)
    }()

    let baseURL: URL?
    let session: URLSession

    init(baseURL: URL? = BackendConfiguration.baseURL, session: URLSession = JokeService.session) {
        self.baseURL = baseURL
        self.session = session
    }

    func fetchJokes() async throws -> [Joke] {
        guard let baseURL else { throw JokeServiceError.notConfigured }
        let (data, response) = try await session.data(from: baseURL.appendingPathComponent(Self.path))
        guard let http = response as? HTTPURLResponse else { throw JokeServiceError.invalidResponse }
        guard (200..<300).contains(http.statusCode) else { throw JokeServiceError.badStatus(http.statusCode) }
        return try JSONDecoder().decode([Joke].self, from: data)
    }

    /// Headlines bundled with the app, shown whenever the server can't be reached.
    static func loadSampleJokes(bundle: Bundle = .main) -> [Joke] {
        guard let url = bundle.url(forResource: "SampleJokes", withExtension: "json"),
              let data = try? Data(contentsOf: url) else { return [] }
        return (try? JSONDecoder().decode([Joke].self, from: data)) ?? []
    }
}

/// Where the app looks for the server. Set through the `MASON_BACKEND_URL` build
/// setting, which is written into `Info.plist` as `MasonNetworkBackendURL`.
enum BackendConfiguration {
    static var baseURL: URL? {
        let raw = Bundle.main.object(forInfoDictionaryKey: "MasonNetworkBackendURL") as? String
        return Joke.clean(raw).flatMap { URL(string: $0) }
    }
}
