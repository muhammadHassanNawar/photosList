//
//  PhotoDetailsViewModelTests.swift
//  PhotosListTests
//

import XCTest
@testable import PhotosList

@MainActor
final class PhotoDetailsViewModelTests: XCTestCase {
    func testCaption_prefersAttributionOverTitle() {
        let wireframe = MockPhotoDetailsWireframe()
        let credited = PhotoDetailsViewModel(photo: .stub("a", attribution: "By someone"), wireframe: wireframe)
        let uncredited = PhotoDetailsViewModel(photo: .stub("a", title: "A cat"), wireframe: wireframe)

        XCTAssertEqual(credited.caption, "By someone")
        XCTAssertEqual(uncredited.caption, "A cat")
    }

    func testDismiss_isForwardedToTheWireframe() {
        let wireframe = MockPhotoDetailsWireframe()

        PhotoDetailsViewModel(photo: .stub("a"), wireframe: wireframe).didPressDismiss()

        XCTAssertEqual(wireframe.dismissCount, 1)
    }
}
