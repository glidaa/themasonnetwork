import XCTest

/// Drives the real app in the simulator. It launches with `--uitest`, which keeps
/// the ticker still so the app can go idle between interactions.
final class MasonNetworkUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUpWithError() throws {
        continueAfterFailure = false
        app = XCUIApplication()
        app.launchArguments = ["--uitest"]
        app.launch()
    }

    private var headline: XCUIElement { app.staticTexts["jokeTitle"] }

    private func waitForHeadlines() {
        XCTAssertTrue(headline.waitForExistence(timeout: 10), "Headlines should load, if only the bundled samples")
    }

    func testArrowsStepThroughHeadlinesAndStopAtTheEnds() {
        waitForHeadlines()
        let firstHeadline = headline.label
        let previous = app.buttons["previousJoke"]
        let next = app.buttons["nextJoke"]

        XCTAssertFalse(previous.isEnabled, "There is nothing before the first headline")
        next.tap()
        XCTAssertNotEqual(headline.label, firstHeadline)
        XCTAssertTrue(previous.isEnabled)

        previous.tap()
        XCTAssertEqual(headline.label, firstHeadline)
    }

    func testSwipingTheCardStepsToTheNextHeadline() {
        waitForHeadlines()
        let firstHeadline = headline.label

        headline.swipeLeft()

        XCTAssertNotEqual(headline.label, firstHeadline)
    }

    func testTappingATickerCardShowsThatHeadline() {
        waitForHeadlines()
        let ticker = app.descendants(matching: .any)["headlineTicker"].firstMatch
        XCTAssertTrue(ticker.waitForExistence(timeout: 5))
        let secondCard = app.buttons["tickerCard.1"].firstMatch
        // The ticker starts at its first card, so the second card begins one card width in.
        let secondCardLeftEdge = ticker.coordinate(withNormalizedOffset: CGVector(dx: 0, dy: 0.5))
            .withOffset(CGVector(dx: 340, dy: 0))

        secondCardLeftEdge.tap()

        XCTAssertTrue(secondCard.label.hasPrefix(headline.label + ". "), "The card that was tapped should be the one shown")
    }

    func testArticleLinkOpensTheSourceArticleInSafari() {
        waitForHeadlines()

        app.buttons["openArticle"].tap()

        // SFSafariViewController presents the page in a sheet with a button to close it.
        let closeButton = app.buttons["Done"].firstMatch
        let closeButtonAlternateLabel = app.buttons["Close"].firstMatch
        let appeared = NSPredicate { _, _ in closeButton.exists || closeButtonAlternateLabel.exists }
        let expectation = expectation(for: appeared, evaluatedWith: nil)
        wait(for: [expectation], timeout: 15)
    }

    func testRetryKeepsHeadlinesOnScreenWhenTheServerIsStillUnreachable() throws {
        waitForHeadlines()
        let retry = app.buttons["retryButton"]
        guard retry.waitForExistence(timeout: 2) else {
            throw XCTSkip("A server answered, so there is no banner to retry from")
        }

        retry.tap()

        XCTAssertTrue(headline.waitForExistence(timeout: 10))
    }
}
