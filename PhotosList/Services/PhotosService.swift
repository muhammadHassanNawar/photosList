//
//  PhotosService.swift
//  PhotosList
//

import Foundation

/// A remote source of photos that can be searched page by page. Pages start at 1.
protocol PhotosServiceProtocol: Sendable {
    func searchPhotos(_ search: PhotoSearch, page: Int) async throws -> PhotosPage
}

enum PhotosServiceFactory {
    /// Openverse first, and Wikimedia Commons once its daily limit is reached. Neither needs a key.
    ///
    /// Debug builds use Flickr instead when a developer sets a key in `Config/Secrets.xcconfig`.
    /// Release builds never contain that key.
    static func make(flickrAPIKey: String? = configuredFlickrKey, network: NetworkingInterface) -> PhotosServiceProtocol {
        if let key = flickrAPIKey?.trimmingCharacters(in: .whitespaces), !key.isEmpty {
            return FlickrPhotosService(apiKey: key, network: network)
        }
        return FallbackPhotosService(primary: OpenversePhotosService(network: network),
                                     backup: CommonsPhotosService(network: network))
    }

    static var configuredFlickrKey: String? {
        #if DEBUG
        return Bundle.main.object(forInfoDictionaryKey: "FlickrAPIKey") as? String
        #else
        return nil
        #endif
    }
}
