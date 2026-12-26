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

    // MARK: - Saved photos
    func testOffline_returnsPhotosSavedByEarlierPages() async throws {
        try await load(page: 1, ids: "a")
        try await load(page: 2, ids: "b")
        service.result = .failure(NetworkError.offline)

        let result = try await sut.loadPhotos(query: "Cats ", page: 1)

        XCTAssertEqual(result.photos.map(\.id), ["a", "b"])
        XCTAssertEqual(result.savedReason, .offline)
        XCTAssertFalse(result.hasNextPage)
    }

    func testTemporaryFailures_showSavedPhotosWithTheirReason() async throws {
        try await load(page: 1, ids: "a")

        for (error, reason) in Self.temporaryFailures {
            service.result = .failure(error)
            let result = try await sut.loadPhotos(query: "cats", page: 1)
            XCTAssertEqual(result.photos.map(\.id), ["a"], "\(error)")
            XCTAssertEqual(result.savedReason, reason, "\(error)")
        }
    }

    func testTemporaryFailures_withoutSavedPhotos_keepTheirError() async {
        for (error, _) in Self.temporaryFailures {
            service.result = .failure(error)
            await assertFails(with: error, page: 1)
        }
    }

    func testTemporaryFailure_onLaterPage_doesNotRepeatSavedPhotos() async throws {
        try await load(page: 1, ids: "a")
        service.result = .failure(NetworkError.offline)
        await assertFails(with: .offline, page: 2)
    }

    func testFailuresTheUserMustSee_areNotHiddenBySavedPhotos() async throws {
        try await load(page: 1, ids: "a")
        let failures: [NetworkError] = [
            .service(message: "Invalid API Key"), .rejected(statusCode: 401), .insecureConnection, .invalidResponse
        ]
        for error in failures {
            service.result = .failure(error)
            await assertFails(with: error, page: 1)
        }
    }

    func testCancel_staysACancel() async throws {
        try await load(page: 1, ids: "a")
        service.result = .failure(CancellationError())
        do {
            _ = try await sut.loadPhotos(query: "cats", page: 1)
            XCTFail("Expected a cancellation")
        } catch {
            XCTAssertTrue(error is CancellationError)
        }
    }

    // MARK: - Saving
    func testPhotos_areReturnedBeforeTheyAreSaved() async throws {
        let cache = GatedCache()
        let sut = PhotosListInteractor(service: service, cache: cache)
        service.result = .success(PhotosPage(photos: [.stub("a")], page: 1, totalPages: 1))

        let result = try await sut.loadPhotos(query: "cats", page: 1)
        let savedBeforeOpening = await cache.log
        await cache.open()
        await sut.waitForSaves()
        let savedAfterOpening = await cache.log

        XCTAssertEqual(result.photos.map(\.id), ["a"])
        XCTAssertEqual(savedBeforeOpening, [])
        XCTAssertEqual(savedAfterOpening, ["store a"])
    }

    func testSaves_keepTheOrderOfThePages() async throws {
        let cache = GatedCache()
        let sut = PhotosListInteractor(service: service, cache: cache)
        for (page, id) in [(1, "a"), (2, "b"), (3, "c")] {
            service.result = .success(PhotosPage(photos: [.stub(id)], page: page, totalPages: 3))
            _ = try await sut.loadPhotos(query: "cats", page: page)
        }

        await cache.open()
        await sut.waitForSaves()
        let log = await cache.log

        XCTAssertEqual(log, ["store a", "append b", "append c"])
    }

    // MARK: - Helpers
    private static let temporaryFailures: [(NetworkError, SavedReason)] = [
        (.offline, .offline),
        (NetworkError(URLError(.timedOut)), .timedOut),
        (NetworkError(URLError(.cannotConnectToHost)), .unreachable),
        (NetworkError(statusCode: 500), .serverProblem),
        (NetworkError(statusCode: 429), .rateLimited)
    ]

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
