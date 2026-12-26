//
//  PhotoUITests.swift
//  PhotosListUITests
//

import XCTest

@MainActor
final class PhotoUITests: XCTestCase {
    override func setUp() async throws {
        continueAfterFailure = false
    }

    func testPhoto_showsItsCreditAndSwipesToTheNext() {
        let app = RecordedApp.launch()
        app.search(for: "mountain")
        app.openFirstPhoto()

        XCTAssertEqual(app.staticTexts["title"].label, "Blue mountains")
        XCTAssertTrue(app.descendants(matching: .any)["author"].label.contains("Test Author 1"))
        XCTAssertTrue(app.descendants(matching: .any)["licence"].label.contains("CC BY 4.0"))
        XCTAssertTrue(app.descendants(matching: .any)["original-page"].exists)

        app.images["picture"].firstMatch.swipeLeft()

        let second = NSPredicate(format: "label == %@", "Red mountains")
        expectation(for: second, evaluatedWith: app.staticTexts["title"])
        waitForExpectations(timeout: 10)
    }

    func testPhoto_withoutAuthorOrLicence_saysSo() {
        let app = RecordedApp.launch()
        app.search(for: "mountain")
        app.scroll(to: app.photo(6))
        app.photo(6).tap()

        let author = app.descendants(matching: .any)["author"]
        XCTAssertTrue(author.waitForExistence(timeout: 10))
        XCTAssertTrue(author.label.contains("Unknown author"))
    }

    func testFavorite_isAvailableOfflineAndCanBeRemoved() {
        var app = RecordedApp.launch()
        app.search(for: "mountain")
        app.openFirstPhoto()
        app.buttons["favorite"].tap()
        XCTAssertTrue(app.buttons["Remove from favorites"].waitForExistence(timeout: 10))
        app.buttons["close"].tap()
        app.buttons["favorites"].tap()
        XCTAssertTrue(app.photo(1).waitForExistence(timeout: 10))
        app.terminate()

        app = RecordedApp.launch("offline", keepsData: true)
        app.buttons["favorites"].tap()
        app.openFirstPhoto()
        app.buttons["favorite"].tap()
        app.buttons["close"].tap()

        XCTAssertTrue(app.staticTexts["No favorites yet"].waitForExistence(timeout: 10))
    }

    func testShare_opensTheShareSheet() {
        let app = RecordedApp.launch()
        app.search(for: "mountain")
        app.openFirstPhoto()

        app.buttons["share"].tap()

        XCTAssertTrue(app.otherElements["ActivityListView"].waitForExistence(timeout: 15))
    }
}
