//
//  Mocks.swift
//  PhotosListTests
//
//  Created by Mohamed Hassan Nawar on 18/05/2022.
//

import Foundation
@testable import PhotosList

/// Answers each request with the result registered for its page.
final class MockInteractor: PhotosListInteractorProtocol {
    var results: [Int: Result<PhotosPage, Error>] = [:]
    private(set) var requests: [(query: String, page: Int)] = []

    func loadPhotos(query: String, page: Int) async throws -> PhotosPage {
        requests.append((query, page))
        guard let result = results[page] else { throw NetworkError.unknown }
        return try result.get()
    }
}

/// Holds every request until the test answers it, so that answers can arrive in any order.
@MainActor
final class SuspendingInteractor: PhotosListInteractorProtocol {
    private var pending: [String: CheckedContinuation<PhotosPage, Error>] = [:]

    func loadPhotos(query: String, page: Int) async throws -> PhotosPage {
        try await withCheckedThrowingContinuation { pending[query] = $0 }
    }

    func waitForRequest(_ query: String) async {
        while pending[query] == nil { await Task.yield() }
    }

    func answer(_ query: String, with page: PhotosPage) {
        pending.removeValue(forKey: query)?.resume(returning: page)
    }
}

final class MockPhotosListWireframe: PhotosListWireframeProtocol {
    private(set) var shownPhotos: [Photo] = []

    func showDetails(of photo: Photo) {
        shownPhotos.append(photo)
    }
}

final class MockPhotoDetailsWireframe: PhotoDetailsWireframeProtocol {
    private(set) var dismissCount = 0

    func dismiss() {
        dismissCount += 1
    }
}

final class MockPhotosService: PhotosServiceProtocol {
    var result: Result<PhotosPage, Error> = .failure(NetworkError.unknown)

    func searchPhotos(query: String, page: Int) async throws -> PhotosPage {
        try result.get()
    }
}

/// Decodes canned JSON, like the real adapter does with a response body.
final class MockNetwork: NetworkingInterface {
    private let data: Data
    private(set) var endpoint: Endpoint?

    init(data: Data) {
        self.data = data
    }

    func request<Response: Decodable>(_ endpoint: Endpoint) async throws -> Response {
        self.endpoint = endpoint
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

    func photos(for query: String) -> [Photo]? { nil }

    func store(_ photos: [Photo], for query: String) async {
        await waitUntilOpen()
        log.append("store " + photos.map(\.id).joined())
    }

    func append(_ photos: [Photo], for query: String) async {
        await waitUntilOpen()
        log.append("append " + photos.map(\.id).joined())
    }

    private func waitUntilOpen() async {
        guard !isOpen else { return }
        await withCheckedContinuation { waiting.append($0) }
    }
}
