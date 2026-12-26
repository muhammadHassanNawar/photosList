//
//  AppDependencies.swift
//  PhotosList
//

import Foundation

/// Everything the screens share. Created once, when the app starts.
struct AppDependencies: Sendable {
    let network: NetworkingInterface
    let pictures: PictureLoading
    let cache: PhotosCache
    let recentSearches: RecentSearchesStore
    let favorites: FavoritesStore
    let connectivity: ConnectivityMonitoring
    let library: PhotoLibrarySaving
    let tracker: EventTracking

    /// - Parameters:
    ///   - cacheDirectory: for what can be loaded again. The system may empty it.
    ///   - dataDirectory: for what the user made, such as favorites.
    init(network: NetworkingInterface,
         connectivity: ConnectivityMonitoring,
         cacheDirectory: URL,
         dataDirectory: URL) {
        let pictures = PictureLoader()
        self.network = network
        self.pictures = pictures
        self.connectivity = connectivity
        cache = PhotosCache(fileURL: cacheDirectory.appendingPathComponent("photo-searches.json"))
        recentSearches = RecentSearchesStore(fileURL: dataDirectory.appendingPathComponent("recent-searches.json"))
        favorites = FavoritesStore(directory: dataDirectory, pictures: pictures)
        library = PhotoLibrary()
        tracker = LogEventTracker()
    }

    static func forThisLaunch() -> AppDependencies {
        #if DEBUG
        if let recorded = RecordedLaunch.current { return recorded.dependencies() }
        #endif
        return AppDependencies(network: URLSessionAdapter(),
                               connectivity: PathConnectivityMonitor(),
                               cacheDirectory: directory(.cachesDirectory),
                               dataDirectory: directory(.applicationSupportDirectory))
    }

    private static func directory(_ directory: FileManager.SearchPathDirectory) -> URL {
        FileManager.default.urls(for: directory, in: .userDomainMask).first ?? FileManager.default.temporaryDirectory
    }
}
