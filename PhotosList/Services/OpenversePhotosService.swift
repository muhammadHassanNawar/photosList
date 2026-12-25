//
//  OpenversePhotosService.swift
//  PhotosList
//

import Foundation

/// Searches the Flickr photos indexed by Openverse. Works anonymously, with 20 photos per page at most.
struct OpenversePhotosService: PhotosServiceProtocol {
    private let network: NetworkingInterface

    init(network: NetworkingInterface) {
        self.network = network
    }

    func searchPhotos(query: String, page: Int) async throws -> PhotosPage {
        let endpoint = Endpoint(
            url: URL(string: "https://api.openverse.org/v1/images/")!,
            parameters: ["q": query, "source": "flickr", "page": String(page), "page_size": "20"]
        )
        let response: OpenverseSearchResponse = try await network.request(endpoint)
        return PhotosPage(photos: response.results.map(\.photo), page: page, totalPages: response.pageCount)
    }
}

// MARK: - Response
private struct OpenverseSearchResponse: Decodable {
    let pageCount: Int
    let results: [Item]

    enum CodingKeys: String, CodingKey {
        case pageCount = "page_count"
        case results
    }

    struct Item: Decodable {
        let id: String
        let title: String?
        let url: URL
        let attribution: String?

        var photo: Photo {
            Photo(id: id, title: title ?? "", imageURL: url, attribution: attribution)
        }
    }
}
