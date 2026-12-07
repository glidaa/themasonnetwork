import SwiftUI

/// Auto-scrolling strip of headline cards. It loops seamlessly, pauses while
/// the user is dragging it or when Reduce Motion is on, and tapping a card
/// selects that headline.
struct NewsTickerView: View {
    /// Cards are a fixed width so one loop of the strip has a known length.
    static let cardWidth: CGFloat = 304
    static let spacing: CGFloat = 16

    /// Points per second. Roughly the pace of the ticker on the website.
    private static let speed: CGFloat = 40
    /// Very long strips cost frame rate; the joke card still steps through every headline.
    private static let maxCards = 60

    let jokes: [Joke]
    @Binding var currentIndex: Int

    @State private var clock = MarqueeClock(speed: NewsTickerView.speed)
    @State private var dragOffset: CGFloat = 0
    @State private var isDragging = false
    @State private var dragAxis: Axis?
    @ScaledMetric(relativeTo: .footnote) private var cardHeight = 150
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// With `--uitest` the strip stays still so XCUITest can drive a quiet app.
    private static let isPausedForUITesting = ProcessInfo.processInfo.arguments.contains("--uitest")

    private var visibleJokes: ArraySlice<Joke> { jokes.prefix(Self.maxCards) }
    private var loopLength: CGFloat { CGFloat(visibleJokes.count) * (Self.cardWidth + Self.spacing) }
    private var isAutoScrolling: Bool { !(isDragging || reduceMotion || Self.isPausedForUITesting) }

    var body: some View {
        GeometryReader { proxy in
            TimelineView(.animation(minimumInterval: nil, paused: !isAutoScrolling)) { timeline in
                clock.advance(to: timeline.date, loopLength: loopLength)
                return TickerStrip(
                    jokes: Array(visibleJokes),
                    currentIndex: currentIndex,
                    cardHeight: cardHeight,
                    copyCount: copyCount(for: proxy.size.width),
                    onSelect: { currentIndex = $0 }
                )
                .equatable()
                .padding(.vertical, 8)
                .offset(x: dragOffset - clock.distance)
            }
            .frame(width: proxy.size.width, height: cardHeight + 16, alignment: .leading)
        }
        .frame(height: cardHeight + 16)
        .clipped()
        .simultaneousGesture(dragToScroll)
        // A container in its own right, so this identifier doesn't replace the cards' own.
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("headlineTicker")
    }

    /// Enough copies of the strip that the viewport is always covered as it loops.
    private func copyCount(for viewportWidth: CGFloat) -> Int {
        guard loopLength > 0 else { return 1 }
        return max(2, 1 + Int((viewportWidth / loopLength).rounded(.up)))
    }

    private var dragToScroll: some Gesture {
        DragGesture(minimumDistance: 0)
            .onChanged { value in
                if !isDragging {
                    isDragging = true
                    dragAxis = nil
                }
                if dragAxis == nil {
                    let translation = value.translation
                    if max(abs(translation.width), abs(translation.height)) > 12 {
                        dragAxis = abs(translation.width) > abs(translation.height) ? .horizontal : .vertical
                    }
                }
                // Only follow the finger for sideways drags, so vertical page scrolls stay smooth.
                dragOffset = dragAxis == .horizontal ? value.translation.width : 0
            }
            .onEnded { value in
                if dragAxis == .horizontal { clock.shift(by: -value.translation.width, loopLength: loopLength) }
                dragOffset = 0
                isDragging = false
                dragAxis = nil
            }
    }
}

/// The cards themselves, kept separate from the per-frame offset so SwiftUI can
/// skip re-rendering them while the strip scrolls.
private struct TickerStrip: View, Equatable {
    let jokes: [Joke]
    let currentIndex: Int
    let cardHeight: CGFloat
    let copyCount: Int
    let onSelect: (Int) -> Void

    static func == (lhs: TickerStrip, rhs: TickerStrip) -> Bool {
        lhs.jokes == rhs.jokes
            && lhs.currentIndex == rhs.currentIndex
            && lhs.cardHeight == rhs.cardHeight
            && lhs.copyCount == rhs.copyCount
    }

    var body: some View {
        HStack(alignment: .top, spacing: NewsTickerView.spacing) {
            // The strip is laid out more than once so it can loop; only the first copy is
            // real as far as VoiceOver is concerned.
            ForEach(0..<copyCount, id: \.self) { copy in
                HStack(alignment: .top, spacing: NewsTickerView.spacing) {
                    ForEach(jokes.indices, id: \.self) { index in
                        TickerCardView(joke: jokes[index], index: index, height: cardHeight, isSelected: index == currentIndex) {
                            onSelect(index)
                        }
                        .accessibilityHidden(copy > 0)
                    }
                }
            }
        }
        .fixedSize(horizontal: true, vertical: false)
    }
}
