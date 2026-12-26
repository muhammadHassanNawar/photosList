//
//  FallbackPhotosService.swift
//  PhotosList
//

import Foundation

/// Moves a search to a backup service when the first one says that its limit is reached.
actor FallbackPhotosService: PhotosServiceProtocol {
    private let primary: PhotosServiceProtocol
    private let backup: PhotosServiceProtocol
    /// For each search that moved, how many pages came from the first service.
    private var pagesBeforeBackup: [PhotoSearch: Int] = [:]

    init(primary: PhotosServiceProtocol, backup: PhotosServiceProtocol) {
        self.primary = primary
        self.backup = backup
    }

    func searchPhotos(_ search: PhotoSearch, page: Int) async throws -> PhotosPage {
        if page == 1 {
            pagesBeforeBackup[search] = nil
        }
        if pagesBeforeBackup[search] == nil {
            do {
                return try await primary.searchPhotos(search, page: page)
            } catch NetworkError.rateLimited {
                pagesBeforeBackup[search] = page - 1
            }
        }
        // The backup starts at its own first page, and its pages follow those already shown.
        let offset = pagesBeforeBackup[search] ?? 0
        let result = try await backup.searchPhotos(search, page: page - offset)
        return PhotosPage(photos: result.photos, page: page, totalPages: result.totalPages + offset)
    }
}
