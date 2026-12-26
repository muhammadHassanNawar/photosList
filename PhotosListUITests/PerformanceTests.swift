//
//  PerformanceTests.swift
//  PhotosListUITests
//

import XCTest

/// Measures launch, scrolling and memory. Skipped in the scheme because it is slow: run it by hand.
@MainActor
final class PerformanceTests: XCTestCase {
    private var options: XCTMeasureOptions {
        let options = XCTMeasureOptions()
        options.iterationCount = 5
        return options
    }

    func testLaunch() {
        measure(metrics: [XCTApplicationLaunchMetric()], options: options) {
            _ = RecordedApp.launch()
        }
    }

    func testScrolling_withSmallPictures() {
        measureScrolling(environment: [:])
    }

    /// The way version 1.1 loaded the list, for comparison.
    func testScrolling_withLargePictures() {
        measureScrolling(environment: ["UITEST_LARGE_PICTURES": "1"])
    }

    private func measureScrolling(environment: [String: String]) {
        let app = RecordedApp.launch(environment: environment)
        app.search(for: "mountain")
        XCTAssertTrue(app.photo(1).waitForExistence(timeout: 10))
        let grid = app.collectionViews.firstMatch
        let metrics: [XCTMetric] = [XCTMemoryMetric(application: app), XCTOSSignpostMetric.scrollingAndDecelerationMetric]
        measure(metrics: metrics, options: options) {
            grid.swipeUp(velocity: .fast)
            grid.swipeUp(velocity: .fast)
            grid.swipeDown(velocity: .fast)
            grid.swipeDown(velocity: .fast)
        }
    }
}
