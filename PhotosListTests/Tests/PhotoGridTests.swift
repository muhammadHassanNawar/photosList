//
//  PhotoGridTests.swift
//  PhotosListTests
//

import UIKit
import XCTest
@testable import PhotosList

@MainActor
final class PhotoGridTests: XCTestCase {
    func testColumns_followTheWidth() {
        let widths: [(CGFloat, Int)] = [(320, 2), (375, 2), (440, 2), (694, 3), (874, 4), (1024, 5), (1366, 7)]
        for (width, columns) in widths {
            XCTAssertEqual(PhotoGrid.columns(width: width, usesLargeText: false), columns, "\(width)")
        }
    }

    func testColumns_withLargeText_leaveRoomForTheWords() {
        XCTAssertEqual(PhotoGrid.columns(width: 375, usesLargeText: true), 1)
        XCTAssertEqual(PhotoGrid.columns(width: 1024, usesLargeText: true), 2)
    }
}
