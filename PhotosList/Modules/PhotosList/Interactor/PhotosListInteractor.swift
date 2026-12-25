//
//  PhotosListInteractor.swift
//  PhotosList
//
//  Created by Mohamed Hassan Nawar on 17/05/2022.
//

import Foundation

protocol PhotosListInteractorProtocol {
    func loadPhotos(query: String, page: Int) async throws -> PhotosPage
}

/// Loads photos from the remote service, saving them so the same search still works offline.
final class PhotosListInteractor: PhotosListInteractorProtocol {
    private let service: PhotosServiceProtocol
    private let cache: PhotosCacheProtocol

    init(service: PhotosServiceProtocol, cache: PhotosCacheProtocol) {
        self.service = service
        self.cache = cache
    }

    func loadPhotos(query: String, page: Int) async throws -> PhotosPage {
        do {
            let result = try await service.searchPhotos(query: query, page: page)
            await save(result, for: query)
            return result
        } catch NetworkError.offline where page == 1 {
            guard let saved = await cache.photos(for: query), !saved.isEmpty else { throw NetworkError.offline }
            return PhotosPage(photos: saved, page: 1, totalPages: 1, isOffline: true)
        }
    }

    private func save(_ result: PhotosPage, for query: String) async {
        if result.page == 1 {
            await cache.store(result.photos, for: query)
        } else {
            await cache.append(result.photos, for: query)
        }
    }
}
