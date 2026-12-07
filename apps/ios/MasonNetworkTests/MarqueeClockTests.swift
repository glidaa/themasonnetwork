import XCTest
@testable import MasonNetwork

final class MarqueeClockTests: XCTestCase {
    private let start = Date(timeIntervalSince1970: 1_800_000_000)

    func testStandsStillUntilTheFirstTick() {
        let clock = MarqueeClock(speed: 40)
        clock.advance(to: start, loopLength: 1000)
        XCTAssertEqual(clock.distance, 0, accuracy: 0.001)
    }

    func testAdvancesBySpeedOverElapsedTime() {
        let clock = MarqueeClock(speed: 40)
        clock.advance(to: start, loopLength: 1000)
        clock.advance(to: start.addingTimeInterval(0.05), loopLength: 1000)
        XCTAssertEqual(clock.distance, 40 * 0.05, accuracy: 0.001)
    }

    func testLongGapsDoNotCauseAJump() {
        let clock = MarqueeClock(speed: 40)
        clock.advance(to: start, loopLength: 1000)
        // For example the app was in the background between ticks.
        clock.advance(to: start.addingTimeInterval(60), loopLength: 1000)
        XCTAssertLessThanOrEqual(clock.distance, 40 * 0.05 + 0.001)
    }

    func testDistanceWrapsAroundAfterOneLoop() {
        let clock = MarqueeClock(speed: 40)
        clock.advance(to: start, loopLength: 1000)
        clock.shift(by: 999, loopLength: 1000)
        clock.advance(to: start.addingTimeInterval(0.05), loopLength: 1000)
        XCTAssertEqual(clock.distance, 1, accuracy: 0.001)
    }

    func testDraggingBackwardsFromTheStartWrapsToTheEnd() {
        let clock = MarqueeClock(speed: 40)
        clock.shift(by: -10, loopLength: 1000)
        XCTAssertEqual(clock.distance, 990, accuracy: 0.001)
    }

    func testNormalizeKeepsPositionsInsideOneLoop() {
        XCTAssertEqual(MarqueeClock.normalize(1250, loopLength: 1000), 250)
        XCTAssertEqual(MarqueeClock.normalize(-50, loopLength: 1000), 950)
        XCTAssertEqual(MarqueeClock.normalize(1000, loopLength: 1000), 0)
    }

    func testNormalizePassesThroughWhenThereIsNoLoop() {
        XCTAssertEqual(MarqueeClock.normalize(250, loopLength: 0), 250)
        XCTAssertEqual(MarqueeClock.normalize(-50, loopLength: 0), 0)
    }
}
