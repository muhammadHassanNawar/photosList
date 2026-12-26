//
//  LayoutUITests.swift
//  PhotosListUITests
//

import XCTest

@MainActor
final class LayoutUITests: XCTestCase {
    override func tearDown() async throws {
        XCUIDevice.shared.orientation = .portrait
    }

    func testGrid_hasMoreColumnsInLandscape() {
        XCUIDevice.shared.orientation = .portrait
        let app = RecordedApp.launch()
        app.search(for: "mountain")
        XCTAssertTrue(app.photo(1).waitForExistence(timeout: 10))
        let portrait = columns(in: app)
        Screenshot.save(app, "layout-portrait")

        XCUIDevice.shared.orientation = .landscapeLeft
        let isWide = NSPredicate { _, _ in app.frame.width > app.frame.height }
        expectation(for: isWide, evaluatedWith: nil)
        waitForExpectations(timeout: 10)

        XCTAssertGreaterThan(columns(in: app), portrait)
        Screenshot.save(app, "layout-landscape")
        app.photo(1).tap()
        XCTAssertTrue(app.buttons["close"].waitForExistence(timeout: 10))
        Screenshot.save(app, "layout-landscape-photo")
    }

    /// Photos next to the first one start at the same height.
    private func columns(in app: XCUIApplication) -> Int {
        let top = app.photo(1).frame.minY
        return (1...12).prefix { app.photo($0).exists && abs(app.photo($0).frame.minY - top) < 1 }.count
    }
}
