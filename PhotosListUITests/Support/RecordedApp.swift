//
//  RecordedApp.swift
//  PhotosListUITests
//

import XCTest

/// Starts the app with recorded answers and local pictures, so no test needs a network.
@MainActor
enum RecordedApp {
    static func launch(_ scenario: String = "online",
                       keepsData: Bool = false,
                       language: String = "en",
                       textSize: String? = nil,
                       environment: [String: String] = [:]) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchEnvironment = environment
        app.launchEnvironment["UITEST_FIXTURES"] = Bundle(for: SearchUITests.self).resourcePath
        app.launchEnvironment["UITEST_SCENARIO"] = scenario
        app.launchEnvironment["UITEST_KEEPS_DATA"] = keepsData ? "1" : nil
        app.launchArguments = ["-AppleLanguages", "(\(language))", "-AppleLocale", language]
        if let textSize {
            app.launchArguments += ["-UIPreferredContentSizeCategoryName", textSize]
        }
        app.launch()
        return app
    }
}

@MainActor
extension XCUIApplication {
    func search(for text: String) {
        let field = searchFields.firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: 10))
        field.tap()
        field.typeText(text + "\n")
    }

    /// The cell of a recorded photo.
    func photo(_ number: Int) -> XCUIElement {
        cells["photo-\(number)"]
    }

    func scroll(to element: XCUIElement, swipes: Int = 15) {
        for _ in 0..<swipes where !(element.exists && element.isHittable) {
            swipeUp()
        }
    }

    func openFirstPhoto() {
        XCTAssertTrue(photo(1).waitForExistence(timeout: 10))
        photo(1).tap()
        XCTAssertTrue(buttons["close"].waitForExistence(timeout: 10))
    }
}
