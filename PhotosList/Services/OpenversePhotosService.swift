//
//  OpenversePhotosService.swift
//  PhotosList
//

import Foundation

/// Searches photos under Creative Commons licences through Openverse.
/// Anonymous use allows 20 photos a page, 240 photos a search and, since December 2026, 10 searches a day.
struct OpenversePhotosService: PhotosServiceProtocol {
    private static let address = URL(string: "https://api.openverse.org/v1/images/")!

    private let network: NetworkingInterface

    init(network: NetworkingInterface) {
        self.network = network
    }

    func searchPhotos(_ search: PhotoSearch, page: Int) async throws -> PhotosPage {
        var parameters = ["q": search.text, "page": String(page), "page_size": "20"]
        parameters.merge(Self.parameters(for: search.filters)) { _, new in new }
        let response: OpenverseResponse = try await network.request(Endpoint(url: Self.address, parameters: parameters))
        return PhotosPage(photos: response.results.map(\.photo), page: page, totalPages: response.pageCount)
    }

    private static func parameters(for filters: PhotoFilters) -> [String: String] {
        var parameters: [String: String] = [:]
        switch filters.license {
        case .any: break
        case .commercial: parameters["license_type"] = "commercial"
        case .publicDomain: parameters["license"] = "cc0,pdm"
        }
        switch filters.orientation {
        case .any: break
        case .landscape: parameters["aspect_ratio"] = "wide"
        case .portrait: parameters["aspect_ratio"] = "tall"
        case .square: parameters["aspect_ratio"] = "square"
        }
        if filters.size != .any {
            parameters["size"] = filters.size.rawValue
        }
        if filters.size == .large {
            // Openverse knows Flickr photos only at 1024 pixels, so large ones come from the other sources.
            parameters["extension"] = "jpg"
        } else {
            parameters["source"] = "flickr"
        }
        return parameters
    }
}

// MARK: - Response
private struct OpenverseResponse: Decodable, Sendable {
    let pageCount: Int
    let results: [Item]

    enum CodingKeys: String, CodingKey {
        case pageCount = "page_count"
        case results
    }

    struct Item: Decodable, Sendable {
        let id: String
        let title: String?
        let url: URL
        let thumbnail: String?
        let creator: String?
        let creatorURL: String?
        let pageURL: String?
        let license: String?
        let licenseVersion: String?
        let licenseURL: String?
        let attribution: String?

        enum CodingKeys: String, CodingKey {
            case id, title, url, thumbnail, creator, license, attribution
            case creatorURL = "creator_url"
            case pageURL = "foreign_landing_url"
            case licenseVersion = "license_version"
            case licenseURL = "license_url"
        }

        // Addresses are read as text, so that one malformed address does not fail the whole page.
        var photo: Photo {
            Photo(id: id,
                  title: title ?? "",
                  imageURL: url,
                  thumbnailURL: thumbnail.flatMap(URL.init(string:)),
                  creator: creator?.nonEmpty,
                  creatorURL: creatorURL.flatMap(URL.init(string:)),
                  pageURL: pageURL.flatMap(URL.init(string:)),
                  license: license.map {
                      License(name: Self.licenseName($0, version: licenseVersion),
                              url: licenseURL.flatMap(URL.init(string:)))
                  },
                  attribution: attribution)
        }

        private static func licenseName(_ code: String, version: String?) -> String {
            switch code {
            case "pdm": return "Public Domain Mark"
            case "cc0": return "CC0"
            default: return ["CC", code.uppercased(), version].compactMap { $0 }.joined(separator: " ")
            }
        }
    }
}
