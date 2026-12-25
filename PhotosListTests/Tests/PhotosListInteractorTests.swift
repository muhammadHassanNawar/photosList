//
//  PhotosListInteractorTests.swift
//  PhotosListTests
//

import XCTest
@testable import PhotosList

final class PhotosListInteractorTests: XCTestCase {
    private var service: MockPhotosService!
    private var cache: PhotosCache!
    private var fileURL: URL!
    private var sut: PhotosListInteractor!

    override func setUp() {
        super.setUp()
        fileURL = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        service = MockPhotosService()
        cache = PhotosCache(fileURL: fileURL)
        sut = PhotosListInteractor(service: service, cache: cache)
    }

    override func tearDown() {
        try? FileManager.default.removeItem(at: fileURL)
        super.tearDown()
    }

    func testOffline_returnsPhotosSavedByEarlierPages() async throws {
        try await load(page: 1, ids: "a")
        try await load(page: 2, ids: "b")
        service.result = .failure(NetworkError.offline)

        let result = try await sut.loadPhotos(query: "Cats ", page: 1)

        XCTAssertEqual(result.photos.map(\.id), ["a", "b"])
        XCTAssertTrue(result.isOffline)
        XCTAssertFalse(result.hasNextPage)
    }

    func testOffline_withoutSavedPhotos_fails() async {
        service.result = .failure(NetworkError.offline)
        await assertFails(with: .offline, page: 1)
    }

    func testOffline_onLaterPage_failsInsteadOfRepeatingSavedPhotos() async throws {
        try await load(page: 1, ids: "a")
        service.result = .failure(NetworkError.offline)
        await assertFails(with: .offline, page: 2)
    }

    func testOtherErrors_areNotHiddenBySavedPhotos() async throws {
        try await load(page: 1, ids: "a")
        service.result = .failure(NetworkError.rateLimited)
        await assertFails(with: .rateLimited, page: 1)
    }

    private func load(page: Int, ids: String...) async throws {
        service.result = .success(PhotosPage(photos: ids.map { .stub($0) }, page: page, totalPages: 2))
        _ = try await sut.loadPhotos(query: "cats", page: page)
    }

    private func assertFails(with expected: NetworkError, page: Int, line: UInt = #line) async {
        do {
            _ = try await sut.loadPhotos(query: "cats", page: page)
            XCTFail("Expected an error", line: line)
        } catch {
            XCTAssertEqual(error as? NetworkError, expected, line: line)
        }
    }
}
