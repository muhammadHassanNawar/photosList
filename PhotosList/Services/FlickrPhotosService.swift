//
//  FlickrPhotosService.swift
//  PhotosList
//
//  Created by Mohamed Hassan Nawar on 17/05/2022.
//

import Foundation

/// Searches Flickr through `flickr.photos.search`. Requires an API key.
struct FlickrPhotosService: PhotosServiceProtocol {
    private let apiKey: String
    private let network: NetworkingInterface

    init(apiKey: String, network: NetworkingInterface) {
        self.apiKey = apiKey
        self.network = network
    }

    func searchPhotos(query: String, page: Int) async throws -> PhotosPage {
        let endpoint = Endpoint(
            url: URL(string: "https://api.flickr.com/services/rest")!,
            parameters: ["method": "flickr.photos.search",
                         "api_key": apiKey,
                         "format": "json",
                         "nojsoncallback": "1",
                         "extras": "url_l",
                         "per_page": "20",
                         "page": String(page),
                         "text": query]
        )
        let response: FlickrSearchResponse = try await network.request(endpoint)
        // Flickr reports failures with HTTP 200 and `"stat": "fail"`.
        guard response.stat == "ok" else {
            throw response.message.map(NetworkError.service) ?? NetworkError.invalidResponse
        }
        guard let result = response.photos else { throw NetworkError.invalidResponse }
        return PhotosPage(photos: result.photo.compactMap(\.photo), page: page, totalPages: result.pages)
    }
}

// MARK: - Response
private struct FlickrSearchResponse: Decodable {
    let stat: String
    let message: String?
    let photos: Page?

    struct Page: Decodable {
        let pages: Int
        let photo: [Item]
    }

    struct Item: Decodable {
        let id: String
        let secret: String
        let server: String
        let title: String?
        let largeURL: String?

        enum CodingKeys: String, CodingKey {
            case id, secret, server, title
            case largeURL = "url_l"
        }

        var photo: Photo? {
            // Small uploads have no large version; the default size always exists.
            let address = largeURL ?? "https://live.staticflickr.com/\(server)/\(id)_\(secret).jpg"
            guard let url = URL(string: address) else { return nil }
            return Photo(id: id, title: title ?? "", imageURL: url, attribution: nil)
        }
    }
}
