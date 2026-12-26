//
//  PhotosCache.swift
//  PhotosList
//
//  Created by Mohamed Hassan Nawar on 17/05/2022.
//

import Foundation

protocol PhotosCacheProtocol: Sendable {
    func photos(for search: PhotoSearch) async -> [Photo]?
    func store(_ photos: [Photo], for search: PhotoSearch) async
    func append(_ photos: [Photo], for search: PhotoSearch) async
}

/// Keeps the most recent searches on disk so that they can be repeated when the service cannot answer.
///
/// The file lives in the Caches directory, and both the number of searches and the photos
/// kept per search are capped, so it cannot grow without limit.
actor PhotosCache: PhotosCacheProtocol, DamageReporting {
    struct Entry: Codable, Sendable {
        let search: PhotoSearch
        var photos: [Photo]
    }

    private let file: VersionedFile<[Entry]>
    private let maxSearches: Int
    private let maxPhotosPerSearch: Int
    /// Most recently stored first. `nil` until the file has been read.
    private var loadedEntries: [Entry]?
    private var isDamaged = false

    init(fileURL: URL, maxSearches: Int = 20, maxPhotosPerSearch: Int = 100) {
        file = VersionedFile(url: fileURL, version: 2, upgrade: Self.upgrade)
        self.maxSearches = maxSearches
        self.maxPhotosPerSearch = maxPhotosPerSearch
    }

    func photos(for search: PhotoSearch) -> [Photo]? {
        let key = Self.key(for: search)
        return entries().first { $0.search == key }?.photos
    }

    func store(_ photos: [Photo], for search: PhotoSearch) {
        let key = Self.key(for: search)
        let newest = Entry(search: key, photos: Array(photos.prefix(maxPhotosPerSearch)))
        save(Array(([newest] + entries().filter { $0.search != key }).prefix(maxSearches)))
    }

    func append(_ photos: [Photo], for search: PhotoSearch) {
        let key = Self.key(for: search)
        var entries = entries()
        guard let index = entries.firstIndex(where: { $0.search == key }),
              entries[index].photos.count < maxPhotosPerSearch else { return }
        entries[index].photos = Array((entries[index].photos + photos).prefix(maxPhotosPerSearch))
        save(entries)
    }

    func wasDamaged() -> Bool {
        _ = entries()
        return isDamaged
    }

    private func entries() -> [Entry] {
        if let loadedEntries { return loadedEntries }
        var entries: [Entry] = []
        switch file.read() {
        case .missing: break
        case .value(let value): entries = value
        case .damaged: isDamaged = true
        }
        loadedEntries = entries
        return entries
    }

    private func save(_ entries: [Entry]) {
        loadedEntries = entries
        // Losing the cache only costs offline results, so a failed write is not reported.
        try? file.write(entries)
    }

    private static func key(for search: PhotoSearch) -> PhotoSearch {
        PhotoSearch(text: search.text.trimmingCharacters(in: .whitespacesAndNewlines).lowercased(), filters: search.filters)
    }

    /// Version 1 was a bare list of searches by text, before filters existed.
    private static func upgrade(from version: Int, data: Data) -> [Entry]? {
        struct Version1: Decodable {
            let query: String
            let photos: [Photo]
        }
        guard version == 1, let old = try? JSONDecoder().decode([Version1].self, from: data) else { return nil }
        return old.map { Entry(search: PhotoSearch(text: $0.query), photos: $0.photos) }
    }
}
