//
//  RecentSearchesStoreTests.swift
//  PhotosListTests
//

import XCTest
@testable import PhotosList

final class RecentSearchesStoreTests: XCTestCase {
    private var directory: URL!
    private var fileURL: URL { directory.appendingPathComponent("recents.json") }

    override func setUp() {
        super.setUp()
        directory = .temporaryTestDirectory()
    }

    override func tearDown() {
        try? FileManager.default.removeItem(at: directory)
        super.tearDown()
    }

    func testRepeatedSearch_movesToTheTop() async {
        let sut = RecentSearchesStore(fileURL: fileURL)
        for text in ["cats", "dogs", "Cats"] { await sut.add(PhotoSearch(text: text)) }

        let searches = await sut.searches()

        XCTAssertEqual(searches.map(\.text), ["Cats", "dogs"])
    }

    func testSearches_areLimitedAndSurviveRelaunch() async {
        let sut = RecentSearchesStore(fileURL: fileURL, limit: 2)
        for text in ["a", "b", "c"] { await sut.add(PhotoSearch(text: text)) }

        let searches = await RecentSearchesStore(fileURL: fileURL).searches()

        XCTAssertEqual(searches.map(\.text), ["c", "b"])
    }
}
