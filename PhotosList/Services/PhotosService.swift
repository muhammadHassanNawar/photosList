//
//  PhotosService.swift
//  PhotosList
//

import Foundation

/// A remote source of photos that can be searched page by page. Pages start at 1.
protocol PhotosServiceProtocol {
    func searchPhotos(query: String, page: Int) async throws -> PhotosPage
}

enum PhotosServiceFactory {
    /// Uses Flickr when a key is configured (see `Config/Secrets.example.xcconfig`),
    /// and otherwise Openverse, which needs no key.
    static func make(flickrAPIKey: String? = Bundle.main.object(forInfoDictionaryKey: "FlickrAPIKey") as? String,
                     network: NetworkingInterface = AlamofireAdapter()) -> PhotosServiceProtocol {
        guard let key = flickrAPIKey?.trimmingCharacters(in: .whitespaces), !key.isEmpty else {
            return OpenversePhotosService(network: network)
        }
        return FlickrPhotosService(apiKey: key, network: network)
    }
}
