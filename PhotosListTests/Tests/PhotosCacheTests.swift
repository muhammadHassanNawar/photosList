//
//  PhotosCacheTests.swift
//  PhotosListTests
//

import XCTest
@testable import PhotosList

final class PhotosCacheTests: XCTestCase {
    private var directory: URL!
    private var fileURL: URL!
    private let cats = PhotoSearch(text: "cats")

    override func setUp() {
        super.setUp()
        directory = .temporaryTestDirectory()
        fileURL = directory.appendingPathComponent("photo-searches.json")
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    }

    override func tearDown() {
        try? FileManager.default.removeItem(at: directory)
        super.tearDown()
    }

    func testPhotos_surviveRelaunch() async {
        await PhotosCache(fileURL: fileURL).store([.stub("a")], for: cats)

        let photos = await PhotosCache(fileURL: fileURL).photos(for: cats)

        XCTAssertEqual(photos, [.stub("a")])
    }

    func testSearches_withDifferentFilters_areSeparate() async {
        let sut = PhotosCache(fileURL: fileURL)
        let square = PhotoSearch(text: "cats", filters: PhotoFilters(orientation: .square))
        await sut.store([.stub("a")], for: cats)
        await sut.store([.stub("b")], for: square)

        let all = await sut.photos(for: cats)
        let filtered = await sut.photos(for: square)

        XCTAssertEqual(all?.map(\.id), ["a"])
        XCTAssertEqual(filtered?.map(\.id), ["b"])
    }

    func testOldestSearch_isDroppedWhenFull() async {
        let sut = PhotosCache(fileURL: fileURL, maxSearches: 2)
        for text in ["one", "two", "three"] {
            await sut.store([.stub(text)], for: PhotoSearch(text: text))
        }

        let oldest = await sut.photos(for: PhotoSearch(text: "one"))
        let newest = await sut.photos(for: PhotoSearch(text: "three"))

        XCTAssertNil(oldest)
        XCTAssertNotNil(newest)
    }

    func testPhotosPerSearch_areCapped() async {
        let sut = PhotosCache(fileURL: fileURL, maxPhotosPerSearch: 2)
        await sut.store([.stub("a")], for: cats)
        await sut.append([.stub("b"), .stub("c")], for: cats)

        let photos = await sut.photos(for: cats)

        XCTAssertEqual(photos?.map(\.id), ["a", "b"])
    }

    /// The fixture has the exact format written by version 1.1 of the app.
    func testFileFromTheFirstVersion_isUpgraded() async throws {
        try Fixture.data("PhotoSearches_Version1").write(to: fileURL)
        let sut = PhotosCache(fileURL: fileURL)

        let photos = await sut.photos(for: cats)
        let wasDamaged = await sut.wasDamaged()
        await sut.append([.stub("new")], for: cats)
        let afterRelaunch = await PhotosCache(fileURL: fileURL).photos(for: cats)

        XCTAssertEqual(photos?.map(\.title), ["Cat bliss"])
        XCTAssertEqual(photos?.first?.attribution?.hasPrefix("\"Cat bliss\" by"), true)
        XCTAssertFalse(wasDamaged)
        XCTAssertEqual(afterRelaunch?.count, 2)
    }

    func testDamagedFile_isKeptAsideAndReported() async throws {
        try Data("not json".utf8).write(to: fileURL)
        let sut = PhotosCache(fileURL: fileURL)

        let photos = await sut.photos(for: cats)
        let wasDamaged = await sut.wasDamaged()
        let copy = try String(contentsOf: directory.appendingPathComponent("photo-searches.damaged.json"), encoding: .utf8)

        XCTAssertNil(photos)
        XCTAssertTrue(wasDamaged)
        XCTAssertEqual(copy, "not json")
    }

    func testFileFromALaterVersion_isKeptAside() async throws {
        try Data(#"{"version": 99, "value": []}"#.utf8).write(to: fileURL)

        let wasDamaged = await PhotosCache(fileURL: fileURL).wasDamaged()

        XCTAssertTrue(wasDamaged)
    }
}
