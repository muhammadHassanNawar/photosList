//
//  Mocks.swift
//  PhotosListTests
//
//  Created by Mohamed Hassan Nawar on 18/05/2022.
//

import Combine
import Foundation
@testable import PhotosList

// Used from the main actor by the view models, and never shared between tests.

@MainActor
final class MockListWireframe: PhotosListWireframeProtocol, FavoritesWireframeProtocol {
    private(set) var shown: [(ids: [String], index: Int)] = []
    private(set) var favoritesCount = 0

    func showDetails(of photos: [Photo], at index: Int) {
        shown.append((photos.map(\.id), index))
    }

    func showFavorites() {
        favoritesCount += 1
    }
}

@MainActor
final class MockDetailsWireframe: PhotoDetailsWireframeProtocol {
    private(set) var dismissCount = 0
    private(set) var openedURLs: [URL] = []

    func dismiss() {
        dismissCount += 1
    }

    func open(_ url: URL) {
        openedURLs.append(url)
    }
}

/// Answers each request with the result registered for its page.
actor MockInteractor: PhotosListInteractorProtocol {
    private var results: [Int: Result<PhotosPage, Error>] = [:]
    private(set) var searches: [PhotoSearch] = []
    private(set) var pages: [Int] = []

    func set(_ results: [Int: Result<PhotosPage, Error>]) {
        self.results.merge(results) { _, new in new }
    }

    func loadPhotos(for search: PhotoSearch, page: Int) async throws -> PhotosPage {
        searches.append(search)
        pages.append(page)
        guard let result = results[page] else { throw NetworkError.unknown }
        return try result.get()
    }
}

/// Holds every request until the test answers it, so that answers can arrive in any order.
actor SuspendingInteractor: PhotosListInteractorProtocol {
    private var pending: [String: CheckedContinuation<PhotosPage, Error>] = [:]

    func loadPhotos(for search: PhotoSearch, page: Int) async throws -> PhotosPage {
        try await withCheckedThrowingContinuation { pending[search.text] = $0 }
    }

    func waitForRequest(_ text: String) async {
        while pending[text] == nil { await Task.yield() }
    }

    func answer(_ text: String, with page: PhotosPage) {
        pending.removeValue(forKey: text)?.resume(returning: page)
    }
}

actor MockPhotosService: PhotosServiceProtocol {
    private var result: Result<PhotosPage, Error> = .failure(NetworkError.unknown)
    private(set) var pages: [Int] = []

    func set(_ result: Result<PhotosPage, Error>) {
        self.result = result
    }

    func searchPhotos(_ search: PhotoSearch, page: Int) async throws -> PhotosPage {
        pages.append(page)
        return try result.get()
    }
}

/// Decodes recorded answers in order, repeating the last one, and remembers what was asked.
actor MockNetwork: NetworkingInterface {
    private var answers: [Data]
    private(set) var endpoints: [Endpoint] = []

    init(_ answers: Data...) {
        self.answers = answers
    }

    func request<Response: Decodable & Sendable>(_ endpoint: Endpoint) async throws -> Response {
        endpoints.append(endpoint)
        let data = answers.count > 1 ? answers.removeFirst() : answers[0]
        return try JSONDecoder().decode(Response.self, from: data)
    }
}

/// Holds every save until it is opened, and records the order in which they happen.
actor GatedCache: PhotosCacheProtocol {
    private(set) var log: [String] = []
    private var isOpen = false
    private var waiting: [CheckedContinuation<Void, Never>] = []

    func open() {
        isOpen = true
        waiting.forEach { $0.resume() }
        waiting = []
    }

    func photos(for search: PhotoSearch) -> [Photo]? { nil }

    func store(_ photos: [Photo], for search: PhotoSearch) async {
        await waitUntilOpen()
        log.append("store " + photos.map(\.id).joined())
    }

    func append(_ photos: [Photo], for search: PhotoSearch) async {
        await waitUntilOpen()
        log.append("append " + photos.map(\.id).joined())
    }

    private func waitUntilOpen() async {
        guard !isOpen else { return }
        await withCheckedContinuation { waiting.append($0) }
    }
}

actor MockPictures: PictureLoading {
    private var result: Result<Data, Error> = .success(Data("picture".utf8))
    private(set) var requestedURLs: [URL] = []

    func set(_ result: Result<Data, Error>) {
        self.result = result
    }

    func pictureData(at url: URL) async throws -> Data {
        requestedURLs.append(url)
        return try result.get()
    }
}

actor MockPhotoLibrary: PhotoLibrarySaving {
    private var error: PhotoLibraryError?
    private(set) var saved: [Data] = []

    func fail(with error: PhotoLibraryError) {
        self.error = error
    }

    func save(_ picture: Data) async throws {
        if let error { throw error }
        saved.append(picture)
    }
}

struct MockConnectivity: ConnectivityMonitoring {
    let stream: AsyncStream<Bool>
    let continuation: AsyncStream<Bool>.Continuation

    init() {
        (stream, continuation) = AsyncStream.makeStream()
    }

    func statusUpdates() -> AsyncStream<Bool> { stream }
}

struct MockDamage: DamageReporting {
    let isDamaged: Bool

    func wasDamaged() async -> Bool { isDamaged }
}

final class MockTracker: EventTracking, @unchecked Sendable {
    private let lock = NSLock()
    private var recorded: [AppEvent] = []

    var events: [AppEvent] {
        lock.lock()
        defer { lock.unlock() }
        return recorded
    }

    func track(_ event: AppEvent) {
        lock.lock()
        defer { lock.unlock() }
        recorded.append(event)
    }
}
