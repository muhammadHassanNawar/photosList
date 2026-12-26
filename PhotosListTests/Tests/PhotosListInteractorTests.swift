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
        await service.set(.failure(NetworkError.offline))

        let result = try await sut.loadPhotos(for: PhotoSearch(text: "Cats "), page: 1)

        XCTAssertEqual(result.photos.map(\.id), ["a", "b"])
        XCTAssertEqual(result.savedReason, .offline)
        XCTAssertFalse(result.hasNextPage)
    }

    func testTemporaryFailures_showSavedPhotosWithTheirReason() async throws {
        try await load(page: 1, ids: "a")

        for (error, reason) in Self.temporaryFailures {
            await service.set(.failure(error))
            let result = try await sut.loadPhotos(for: PhotoSearch(text: "cats"), page: 1)
            XCTAssertEqual(result.photos.map(\.id), ["a"], "\(error)")
            XCTAssertEqual(result.savedReason, reason, "\(error)")
        }
    }

    func testTemporaryFailures_withoutSavedPhotos_keepTheirError() async {
        for (error, _) in Self.temporaryFailures {
            await service.set(.failure(error))
            await assertFails(with: error, page: 1)
        }
    }

    func testTemporaryFailure_onLaterPage_doesNotRepeatSavedPhotos() async throws {
        try await load(page: 1, ids: "a")
        await service.set(.failure(NetworkError.offline))
        await assertFails(with: .offline, page: 2)
    }

    func testFailuresTheUserMustSee_areNotHiddenBySavedPhotos() async throws {
        try await load(page: 1, ids: "a")
        let failures: [NetworkError] = [
            .service(message: "Invalid API Key"), .rejected(statusCode: 401), .insecureConnection, .invalidResponse
        ]
        for error in failures {
            await service.set(.failure(error))
            await assertFails(with: error, page: 1)
        }
    }

    func testCancel_staysACancel() async throws {
        try await load(page: 1, ids: "a")
        await service.set(.failure(CancellationError()))
        do {
            _ = try await sut.loadPhotos(for: PhotoSearch(text: "cats"), page: 1)
            XCTFail("Expected a cancellation")
        } catch {
            XCTAssertTrue(error is CancellationError)
        }
    }

    // MARK: - Saving
    func testPhotos_areReturnedBeforeTheyAreSaved() async throws {
        let cache = GatedCache()
        let sut = PhotosListInteractor(service: service, cache: cache)
        await service.set(.success(.stub(1, of: 1, ids: ["a"])))

        let result = try await sut.loadPhotos(for: PhotoSearch(text: "cats"), page: 1)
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
            await service.set(.success(.stub(page, of: 3, ids: [id])))
            _ = try await sut.loadPhotos(for: PhotoSearch(text: "cats"), page: page)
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
        await service.set(.success(.stub(page, of: 2, ids: ids)))
        _ = try await sut.loadPhotos(for: PhotoSearch(text: "cats"), page: page)
    }

    private func assertFails(with expected: NetworkError, page: Int, line: UInt = #line) async {
        do {
            _ = try await sut.loadPhotos(for: PhotoSearch(text: "cats"), page: page)
            XCTFail("Expected an error", line: line)
        } catch {
            XCTAssertEqual(error as? NetworkError, expected, line: line)
        }
    }
}
