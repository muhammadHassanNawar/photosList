//
//  AccessibilityUITests.swift
//  PhotosListUITests
//

import XCTest

/// Runs the accessibility audit of the system on every main screen, in both languages and at the largest text size.
@MainActor
final class AccessibilityUITests: XCTestCase {
    private static let largestText = "UICTContentSizeCategoryAccessibilityXXXL"

    override func setUp() async throws {
        continueAfterFailure = true
        XCUIDevice.shared.orientation = .portrait
    }

    func testEnglish() throws {
        try auditEveryScreen(language: "en", name: "english")
    }

    func testArabic() throws {
        try auditEveryScreen(language: "ar", name: "arabic")
    }

    func testEnglish_largestText() throws {
        try auditEveryScreen(language: "en", textSize: Self.largestText, name: "english-large")
    }

    func testArabic_largestText() throws {
        try auditEveryScreen(language: "ar", textSize: Self.largestText, name: "arabic-large")
    }

    func testArabic_isRightToLeft() {
        let app = RecordedApp.launch(language: "ar")
        app.search(for: "mountain")

        XCTAssertTrue(app.photo(1).waitForExistence(timeout: 10))
        XCTAssertGreaterThan(app.photo(1).frame.minX, app.photo(2).frame.minX)
        XCTAssertLessThan(app.buttons["filters"].frame.minX, app.frame.midX)
    }

    private func auditEveryScreen(language: String, textSize: String? = nil, name: String) throws {
        var app = RecordedApp.launch(language: language, textSize: textSize)
        try audit(app, "\(name)-1-start")
        app.search(for: "mountain")
        XCTAssertTrue(app.photo(1).waitForExistence(timeout: 10))
        try audit(app, "\(name)-2-grid")
        app.openFirstPhoto()
        try audit(app, "\(name)-3-photo")
        app.buttons["favorite"].tap()
        app.buttons["close"].tap()
        app.buttons["favorites"].tap()
        XCTAssertTrue(app.photo(1).waitForExistence(timeout: 10))
        try audit(app, "\(name)-4-favorites")
        app.terminate()

        app = RecordedApp.launch(keepsData: true, language: language, textSize: textSize)
        XCTAssertTrue(app.cells.staticTexts["mountain"].waitForExistence(timeout: 10))
        try audit(app, "\(name)-5-recent")
        app.terminate()

        app = RecordedApp.launch("firstPageFailsOnce", language: language, textSize: textSize)
        app.search(for: "mountain")
        XCTAssertTrue(app.scrollViews.buttons.firstMatch.waitForExistence(timeout: 10))
        try audit(app, "\(name)-6-error")
    }

    private func audit(_ app: XCUIApplication, _ name: String) throws {
        Screenshot.save(app, name)
        try app.performAccessibilityAudit { issue in
            // The search field and bar buttons are drawn by the system, and grow in their own way.
            guard let element = issue.element else { return false }
            let bar = app.navigationBars.firstMatch.frame
            let isSystemBar = element.elementType == .searchField || bar.contains(element.frame)
            return isSystemBar && [.dynamicType, .textClipped, .contrast].contains(issue.auditType)
        }
    }
}
