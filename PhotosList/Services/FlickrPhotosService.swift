//
//  FlickrPhotosService.swift
//  PhotosList
//
//  Created by Mohamed Hassan Nawar on 17/05/2022.
//

import Foundation

/// Searches Flickr through `flickr.photos.search`. For developers only, because it needs an API key.
/// The size filter is not supported here.
struct FlickrPhotosService: PhotosServiceProtocol {
    private static let address = URL(string: "https://api.flickr.com/services/rest")!

    private let apiKey: String
    private let network: NetworkingInterface

    init(apiKey: String, network: NetworkingInterface) {
        self.apiKey = apiKey
        self.network = network
    }

    func searchPhotos(_ search: PhotoSearch, page: Int) async throws -> PhotosPage {
        var parameters = ["method": "flickr.photos.search",
                          "api_key": apiKey,
                          "format": "json",
                          "nojsoncallback": "1",
                          "extras": "url_l,url_z,owner_name,license",
                          "per_page": "20",
                          "page": String(page),
                          "text": search.text]
        switch search.filters.license {
        case .any: break
        case .commercial: parameters["license"] = "4,5,6,9,10,11,12,13"
        case .publicDomain: parameters["license"] = "9,10"
        }
        let response: FlickrResponse = try await network.request(Endpoint(url: Self.address, parameters: parameters))
        // Flickr reports failures with HTTP 200 and `"stat": "fail"`.
        guard response.stat == "ok" else {
            throw response.message.map(NetworkError.service) ?? NetworkError.invalidResponse
        }
        guard let result = response.photos else { throw NetworkError.invalidResponse }
        let photos = result.photo.compactMap { $0.photo(matching: search.filters.orientation) }
        return PhotosPage(photos: photos, page: page, totalPages: result.pages)
    }
}

// MARK: - Response
private struct FlickrResponse: Decodable, Sendable {
    let stat: String
    let message: String?
    let photos: Page?

    struct Page: Decodable, Sendable {
        let pages: Int
        let photo: [Item]
    }

    struct Item: Decodable, Sendable {
        let id: String
        let owner: String?
        let ownername: String?
        let secret: String
        let server: String
        let title: String?
        let license: String?
        let largeURL: String?
        let mediumURL: String?
        let width: Int?
        let height: Int?

        enum CodingKeys: String, CodingKey {
            case id, owner, ownername, secret, server, title, license
            case largeURL = "url_l"
            case mediumURL = "url_z"
            case width = "width_z"
            case height = "height_z"
        }

        func photo(matching orientation: PhotoFilters.Orientation) -> Photo? {
            guard orientation.matches(width: width ?? 0, height: height ?? 0) else { return nil }
            // Small uploads have no large version; the default size always exists.
            let standard = "https://live.staticflickr.com/\(server)/\(id)_\(secret).jpg"
            guard let url = URL(string: largeURL ?? standard) else { return nil }
            return Photo(id: id,
                         title: title ?? "",
                         imageURL: url,
                         thumbnailURL: URL(string: mediumURL ?? standard),
                         creator: ownername?.nonEmpty,
                         creatorURL: owner.flatMap { URL(string: "https://www.flickr.com/people/\($0)") },
                         pageURL: owner.flatMap { URL(string: "https://www.flickr.com/photos/\($0)/\(id)") },
                         license: license.flatMap { Self.licenses[$0] },
                         attribution: nil)
        }

        /// See https://www.flickr.com/services/api/flickr.photos.licenses.getInfo.html
        private static let licenses: [String: License] = {
            var licenses = ["0": License(name: "All rights reserved"),
                            "7": License(name: "No known copyright restrictions",
                                         url: URL(string: "https://www.flickr.com/commons/usage/")),
                            "9": License(name: "CC0", url: URL(string: "https://creativecommons.org/publicdomain/zero/1.0/")),
                            "10": License(name: "Public Domain Mark",
                                          url: URL(string: "https://creativecommons.org/publicdomain/mark/1.0/"))]
            let version2 = ["1": "by-nc-sa", "2": "by-nc", "3": "by-nc-nd", "4": "by", "5": "by-sa", "6": "by-nd"]
            let version4 = ["11": "by", "12": "by-sa", "13": "by-nd", "14": "by-nc", "15": "by-nc-sa", "16": "by-nc-nd"]
            for (codes, version) in [(version2, "2.0"), (version4, "4.0")] {
                for (id, code) in codes {
                    licenses[id] = License(name: "CC \(code.uppercased()) \(version)",
                                           url: URL(string: "https://creativecommons.org/licenses/\(code)/\(version)/"))
                }
            }
            return licenses
        }()
    }
}
