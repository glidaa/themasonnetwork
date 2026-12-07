import CoreGraphics
import Foundation

/// Tracks how far a marquee has scrolled, in points, so the scrolling can be
/// paused, nudged by a drag and looped without any animation state.
final class MarqueeClock {
    /// Longest step taken in one go. A bigger gap (the app was in the background,
    /// a drag paused the timeline) doesn't turn into a visible jump.
    private static let maxStep: TimeInterval = 0.05

    private let speed: CGFloat
    /// How far the strip has scrolled. Always inside `0..<loopLength`.
    private(set) var distance: CGFloat = 0
    private var lastTick: Date?

    /// - Parameter speed: Points scrolled per second.
    init(speed: CGFloat) {
        self.speed = speed
    }

    /// Scrolls by the time elapsed since the previous call.
    func advance(to date: Date, loopLength: CGFloat) {
        defer { lastTick = date }
        guard let lastTick else { return }
        let step = min(date.timeIntervalSince(lastTick), Self.maxStep)
        shift(by: CGFloat(step) * speed, loopLength: loopLength)
    }

    /// Moves the strip by `delta` points. Positive values scroll the content left.
    func shift(by delta: CGFloat, loopLength: CGFloat) {
        distance = Self.normalize(distance + delta, loopLength: loopLength)
    }

    /// Folds a position back into `0..<loopLength` so the loop repeats seamlessly.
    static func normalize(_ value: CGFloat, loopLength: CGFloat) -> CGFloat {
        guard loopLength > 0 else { return max(0, value) }
        let remainder = value.truncatingRemainder(dividingBy: loopLength)
        return remainder < 0 ? remainder + loopLength : remainder
    }
}
