//
//  FavoritesStoreTests.swift
//  PhotosListTests
//

import XCTest
@testable import PhotosList

final class FavoritesStoreTests: XCTestCase {
    private var directory: URL!
    private var pictures: MockPictures!
    private var sut: FavoritesStore!

    override func setUp() {
        super.setUp()
        directory = .temporaryTestDirectory()
        pictures = MockPictures()
        sut = FavoritesStore(directory: directory, pictures: pictures)
    }

    override func tearDown() {
        try? FileManager.default.removeItem(at: directory)
        super.tearDown()
    }

    func testFavorite_keepsItsCreditAndPictureAfterRelaunch() async throws {
        try await sut.add(.stub("a"))

        let relaunched = FavoritesStore(directory: directory, pictures: pictures)
        let favorites = await relaunched.favorites()
        let url = await relaunched.localPictureURL(for: .stub("a"))

        XCTAssertEqual(favorites, [.stub("a")])
        XCTAssertEqual(try Data(contentsOf: XCTUnwrap(url)), Data("picture".utf8))
    }

    func testRemovingAFavorite_deletesItsPicture() async throws {
        try await sut.add(.stub("a"))

        try await sut.remove(.stub("a"))

        let favorites = await sut.favorites()
        let url = await sut.localPictureURL(for: .stub("a"))
        XCTAssertEqual(favorites, [])
        XCTAssertNil(url)
    }

    func testFavoriteAddedOffline_getsItsPictureLater() async throws {
        await pictures.set(.failure(NetworkError.offline))
        try await sut.add(.stub("a"))
        let before = await sut.localPictureURL(for: .stub("a"))
        await pictures.set(.success(Data("picture".utf8)))

        await sut.savePendingPictures()

        let after = await sut.localPictureURL(for: .stub("a"))
        XCTAssertNil(before)
        XCTAssertNotNil(after)
    }

    func testIdentifiers_cannotLeaveTheDirectory() async throws {
        try await sut.add(.stub("../../evil"))

        let url = await sut.localPictureURL(for: .stub("../../evil"))

        XCTAssertEqual(url?.lastPathComponent, "______evil.jpg")
    }
}
