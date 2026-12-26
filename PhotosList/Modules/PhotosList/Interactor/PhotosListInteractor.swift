//
//  PhotosListInteractor.swift
//  PhotosList
//
//  Created by Mohamed Hassan Nawar on 17/05/2022.
//

import Foundation

protocol PhotosListInteractorProtocol: Sendable {
    func loadPhotos(for search: PhotoSearch, page: Int) async throws -> PhotosPage
}

/// Loads photos from the remote service, saving them so the same search still works when it cannot answer.
actor PhotosListInteractor: PhotosListInteractorProtocol {
    private let service: PhotosServiceProtocol
    private let cache: PhotosCacheProtocol
    /// The last save in the queue. Each save waits for the one before it, so they keep their order.
    private var lastSave: Task<Void, Never>?

    init(service: PhotosServiceProtocol, cache: PhotosCacheProtocol) {
        self.service = service
        self.cache = cache
    }

    func loadPhotos(for search: PhotoSearch, page: Int) async throws -> PhotosPage {
        do {
            let result = try await service.searchPhotos(search, page: page)
            save(result, for: search)
            return result
        } catch let error as NetworkError where page == 1 {
            guard let reason = SavedReason(error) else { throw error }
            await waitForSaves()
            guard let saved = await cache.photos(for: search), !saved.isEmpty else { throw error }
            return PhotosPage(photos: saved, page: 1, totalPages: 1, savedReason: reason)
        }
    }

    /// Returns when every photo loaded so far has been saved.
    func waitForSaves() async {
        await lastSave?.value
    }

    private func save(_ result: PhotosPage, for search: PhotoSearch) {
        lastSave = Task { [cache, previous = lastSave] in
            await previous?.value
            if result.page == 1 {
                await cache.store(result.photos, for: search)
            } else {
                await cache.append(result.photos, for: search)
            }
        }
    }
}
