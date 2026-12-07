import Foundation
import Observation

@MainActor
@Observable
final class HomeViewModel {
    private let service: JokeService
    private var hasLoaded = false

    private(set) var jokes: [Joke] = []
    private(set) var currentIndex = 0
    private(set) var isShowingSamples = false
    /// Explains, in a banner under the header, why live headlines aren't showing.
    private(set) var notice: String?

    init(service: JokeService = JokeService()) {
        self.service = service
    }

    var currentJoke: Joke? {
        jokes.indices.contains(currentIndex) ? jokes[currentIndex] : nil
    }

    func loadIfNeeded() async {
        guard !hasLoaded else { return }
        await refresh()
    }

    func refresh() async {
        do {
            jokes = try await service.fetchJokes()
            currentIndex = 0
            isShowingSamples = false
            notice = nil
            hasLoaded = true
        } catch {
            handle(error)
        }
    }

    func show(_ index: Int) {
        guard jokes.indices.contains(index) else { return }
        currentIndex = index
    }

    func showNext() { show(currentIndex + 1) }

    func showPrevious() { show(currentIndex - 1) }

    private func handle(_ error: Error) {
        if error is CancellationError || (error as? URLError)?.code == .cancelled { return }
        hasLoaded = true
        // A failed refresh leaves headlines that already came from the server on screen.
        if !isShowingSamples && !jokes.isEmpty {
            notice = "Couldn't refresh. Showing the last headlines that loaded."
            return
        }
        jokes = JokeService.loadSampleJokes()
        currentIndex = 0
        isShowingSamples = true
        notice = Self.sampleNotice(for: error)
    }

    nonisolated static func sampleNotice(for error: Error) -> String {
        switch error {
        case JokeServiceError.notConfigured:
            "No server is configured yet, so these are sample headlines."
        case JokeServiceError.badStatus(let statusCode):
            "The server returned an error (\(statusCode)), so these are sample headlines."
        case is DecodingError:
            "The server sent headlines in an unexpected format, so these are sample headlines."
        default:
            "Couldn't reach the server, so these are sample headlines."
        }
    }
}
