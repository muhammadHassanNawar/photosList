//
//  RecentSearchesStore.swift
//  PhotosList
//

import Foundation

protocol RecentSearchesStoring: DamageReporting {
    func searches() async -> [PhotoSearch]
    func add(_ search: PhotoSearch) async
    func remove(_ search: PhotoSearch) async
    func removeAll() async
}

/// The last searches the user made, most recent first.
actor RecentSearchesStore: RecentSearchesStoring {
    private let file: VersionedFile<[PhotoSearch]>
    private let limit: Int
    private var loadedSearches: [PhotoSearch]?
    private var isDamaged = false

    init(fileURL: URL, limit: Int = 10) {
        file = VersionedFile(url: fileURL, version: 1)
        self.limit = limit
    }

    func searches() -> [PhotoSearch] {
        if let loadedSearches { return loadedSearches }
        var searches: [PhotoSearch] = []
        switch file.read() {
        case .missing: break
        case .value(let value): searches = value
        case .damaged: isDamaged = true
        }
        loadedSearches = searches
        return searches
    }

    func add(_ search: PhotoSearch) {
        save(Array(([search] + others(than: search)).prefix(limit)))
    }

    func remove(_ search: PhotoSearch) {
        save(others(than: search))
    }

    func removeAll() {
        save([])
    }

    func wasDamaged() -> Bool {
        _ = searches()
        return isDamaged
    }

    /// "Cats" and "cats" are the same search to the user.
    private func others(than search: PhotoSearch) -> [PhotoSearch] {
        searches().filter { $0.text.lowercased() != search.text.lowercased() || $0.filters != search.filters }
    }

    private func save(_ searches: [PhotoSearch]) {
        loadedSearches = searches
        // Recent searches are a convenience, so a failed write is not reported.
        try? file.write(searches)
    }
}
