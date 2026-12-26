//
//  SearchUITests.swift
//  PhotosListUITests
//

import XCTest

@MainActor
final class SearchUITests: XCTestCase {
    override func setUp() async throws {
        continueAfterFailure = false
    }

    func testSearch_showsPhotosAndLoadsTheSecondPage() {
        let app = RecordedApp.launch()

        app.search(for: "mountain")

        XCTAssertTrue(app.photo(1).waitForExistence(timeout: 10))
        XCTAssertEqual(app.photo(1).label, "Blue mountains, by Test Author 1")
        app.scroll(to: app.photo(21))
        XCTAssertTrue(app.photo(21).exists, "Photo 21 is on the second page")
    }

    func testNothingFound_saysSo() {
        let app = RecordedApp.launch()

        app.search(for: "nothing")

        XCTAssertTrue(app.staticTexts["No photos found for “nothing”"].waitForExistence(timeout: 10))
    }

    func testFirstError_canBeRetried() {
        let app = RecordedApp.launch("firstPageFailsOnce")
        app.search(for: "mountain")
        XCTAssertTrue(app.staticTexts["The photo service has a problem"].waitForExistence(timeout: 10))

        app.buttons["Try again"].tap()

        XCTAssertTrue(app.photo(1).waitForExistence(timeout: 10))
    }

    func testFailedPage_canBeRetried() {
        let app = RecordedApp.launch("nextPageFailsOnce")
        app.search(for: "mountain")
        XCTAssertTrue(app.photo(1).waitForExistence(timeout: 10))
        let retry = app.buttons["Try again"]
        app.scroll(to: retry)

        retry.tap()
        app.scroll(to: app.photo(21))

        XCTAssertTrue(app.photo(21).exists)
    }

    func testOfflineLaunch_showsSavedPhotosWithTheReason() {
        var app = RecordedApp.launch()
        app.search(for: "mountain")
        XCTAssertTrue(app.photo(1).waitForExistence(timeout: 10))
        app.terminate()

        app = RecordedApp.launch("offline", keepsData: true)
        app.cells.staticTexts["mountain"].tap()

        XCTAssertTrue(app.staticTexts["Offline: showing saved photos"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.photo(1).exists)
    }

    func testRecentSearches_canBeRepeatedAndDeleted() {
        let app = RecordedApp.launch()
        app.search(for: "mountain")
        XCTAssertTrue(app.photo(1).waitForExistence(timeout: 10))
        app.searchFields.firstMatch.tap()
        app.buttons["Cancel"].firstMatch.tap()

        let recent = app.cells.staticTexts["mountain"]
        XCTAssertTrue(recent.waitForExistence(timeout: 10))
        recent.tap()
        XCTAssertTrue(app.photo(1).waitForExistence(timeout: 10))

        app.searchFields.firstMatch.tap()
        app.buttons["Cancel"].firstMatch.tap()
        XCTAssertTrue(app.buttons["Delete mountain"].waitForExistence(timeout: 10))
        app.buttons["Delete mountain"].tap()
        XCTAssertTrue(recent.waitForNonExistence(timeout: 10))
    }

    func testFilters_areAppliedAndReset() {
        let app = RecordedApp.launch()
        app.search(for: "mountain")
        XCTAssertTrue(app.photo(1).waitForExistence(timeout: 10))
        let filters = app.buttons["filters"]

        filters.tap()
        app.buttons["Orientation"].firstMatch.tap()
        app.buttons["Square"].tap()
        XCTAssertEqual(filters.value as? String, "Square")

        filters.tap()
        app.buttons["Reset filters"].tap()
        XCTAssertNotEqual(filters.value as? String, "Square")
    }
}
