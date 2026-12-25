//
//  PhotosCacheTests.swift
//  PhotosListTests
//

import XCTest
@testable import PhotosList

final class PhotosCacheTests: XCTestCase {
    private var fileURL: URL!

    override func setUp() {
        super.setUp()
        fileURL = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    }

    override func tearDown() {
        try? FileManager.default.removeItem(at: fileURL)
        super.tearDown()
    }

    func testPhotos_surviveRelaunch() async {
        await PhotosCache(fileURL: fileURL).store([.stub("a")], for: "cats")

        let photos = await PhotosCache(fileURL: fileURL).photos(for: "cats")

        XCTAssertEqual(photos, [.stub("a")])
    }

    func testOldestSearch_isDroppedWhenFull() async {
        let sut = PhotosCache(fileURL: fileURL, maxSearches: 2)
        for query in ["one", "two", "three"] {
            await sut.store([.stub(query)], for: query)
        }

        let oldest = await sut.photos(for: "one")
        let newest = await sut.photos(for: "three")

        XCTAssertNil(oldest)
        XCTAssertNotNil(newest)
    }

    func testPhotosPerSearch_areCapped() async {
        let sut = PhotosCache(fileURL: fileURL, maxPhotosPerSearch: 2)
        await sut.store([.stub("a")], for: "cats")
        await sut.append([.stub("b"), .stub("c")], for: "cats")

        let photos = await sut.photos(for: "cats")

        XCTAssertEqual(photos?.map(\.id), ["a", "b"])
    }

    func testCorruptFile_isTreatedAsEmpty() async throws {
        try Data("not json".utf8).write(to: fileURL)

        let photos = await PhotosCache(fileURL: fileURL).photos(for: "cats")

        XCTAssertNil(photos)
    }
}
