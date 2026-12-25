//
//  PhotosCache.swift
//  PhotosList
//
//  Created by Mohamed Hassan Nawar on 17/05/2022.
//

import Foundation

protocol PhotosCacheProtocol {
    func photos(for query: String) async -> [Photo]?
    func store(_ photos: [Photo], for query: String) async
    func append(_ photos: [Photo], for query: String) async
}

/// Keeps the most recent searches on disk so that they can be repeated offline.
///
/// The file lives in the Caches directory, and both the number of searches and the photos
/// kept per search are capped, so it cannot grow without limit.
actor PhotosCache: PhotosCacheProtocol {
    private struct Entry: Codable {
        let query: String
        var photos: [Photo]
    }

    private let fileURL: URL
    private let maxSearches: Int
    private let maxPhotosPerSearch: Int
    /// Most recently stored first.
    private lazy var entries: [Entry] = loadEntries()

    init(fileURL: URL = PhotosCache.defaultFileURL, maxSearches: Int = 20, maxPhotosPerSearch: Int = 100) {
        self.fileURL = fileURL
        self.maxSearches = maxSearches
        self.maxPhotosPerSearch = maxPhotosPerSearch
    }

    func photos(for query: String) -> [Photo]? {
        let key = Self.key(for: query)
        return entries.first { $0.query == key }?.photos
    }

    func store(_ photos: [Photo], for query: String) {
        let key = Self.key(for: query)
        entries.removeAll { $0.query == key }
        entries.insert(Entry(query: key, photos: Array(photos.prefix(maxPhotosPerSearch))), at: 0)
        entries = Array(entries.prefix(maxSearches))
        save()
    }

    func append(_ photos: [Photo], for query: String) {
        let key = Self.key(for: query)
        guard let index = entries.firstIndex(where: { $0.query == key }),
              entries[index].photos.count < maxPhotosPerSearch else { return }
        entries[index].photos = Array((entries[index].photos + photos).prefix(maxPhotosPerSearch))
        save()
    }

    private func loadEntries() -> [Entry] {
        guard let data = try? Data(contentsOf: fileURL) else { return [] }
        return (try? JSONDecoder().decode([Entry].self, from: data)) ?? []
    }

    private func save() {
        // Losing the cache only costs offline results, so a failed write is not reported.
        guard let data = try? JSONEncoder().encode(entries) else { return }
        try? data.write(to: fileURL, options: .atomic)
    }

    private static func key(for query: String) -> String {
        query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    }

    static var defaultFileURL: URL {
        let directory = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
        return directory.appendingPathComponent("photo-searches.json")
    }
}
