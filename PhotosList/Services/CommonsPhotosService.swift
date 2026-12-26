//
//  CommonsPhotosService.swift
//  PhotosList
//

import Foundation

/// Searches photos on Wikimedia Commons, which needs no key.
struct CommonsPhotosService: PhotosServiceProtocol {
    private static let address = URL(string: "https://commons.wikimedia.org/w/api.php")!
    private static let pageSize = 20
    private static let busyCode = "cirrussearch-too-busy-error"

    private let network: NetworkingInterface
    /// The search often says that it is busy and then answers a moment later.
    private let retryDelays: [TimeInterval]

    init(network: NetworkingInterface, retryDelays: [TimeInterval] = [1, 2, 4]) {
        self.network = network
        self.retryDelays = retryDelays
    }

    func searchPhotos(_ search: PhotoSearch, page: Int) async throws -> PhotosPage {
        let endpoint = Endpoint(url: Self.address, parameters: Self.parameters(for: search, page: page))
        let response = try await answer(to: endpoint)
        let photos = (response.query?.pages ?? [])
            .sorted { $0.index < $1.index }
            .compactMap { $0.photo(matching: search.filters.orientation) }
        // Commons does not say how many pages there are, only whether another one follows.
        return PhotosPage(photos: photos, page: page, totalPages: response.next == nil ? page : page + 1)
    }

    private func answer(to endpoint: Endpoint) async throws -> CommonsResponse {
        for delay in retryDelays {
            let response: CommonsResponse = try await network.request(endpoint)
            guard response.error?.code == Self.busyCode else { return try checked(response) }
            try await Task.sleep(nanoseconds: UInt64(delay * 1_000_000_000))
        }
        return try checked(await network.request(endpoint))
    }

    /// Commons reports failures with HTTP 200.
    private func checked(_ response: CommonsResponse) throws -> CommonsResponse {
        guard let error = response.error else { return response }
        throw error.code == Self.busyCode ? NetworkError.server(statusCode: 503) : NetworkError.service(message: error.info)
    }

    private static func parameters(for search: PhotoSearch, page: Int) -> [String: String] {
        var terms = [search.text, "filetype:bitmap", "filemime:jpeg"]
        // Every file on Commons allows commercial use.
        if search.filters.license == .publicDomain {
            terms.append("haslicense:unrestricted")
        }
        switch search.filters.size {
        case .any: break
        case .small: terms.append("filew:<640")
        case .medium: terms.append("filew:640,1600")
        case .large: terms.append("filew:>1600")
        }
        return ["action": "query",
                "format": "json",
                "formatversion": "2",
                "generator": "search",
                "gsrsearch": terms.joined(separator: " "),
                "gsrnamespace": "6",
                "gsrlimit": String(pageSize),
                "gsroffset": String((page - 1) * pageSize),
                "prop": "imageinfo",
                "iiprop": "url|size|extmetadata",
                "iiurlwidth": "640",
                "iiextmetadatafilter": "ObjectName|Artist|LicenseShortName|LicenseUrl"]
    }
}

// MARK: - Response
private struct CommonsResponse: Decodable, Sendable {
    let error: Failure?
    let next: Next?
    /// Missing when nothing was found.
    let query: Query?

    enum CodingKeys: String, CodingKey {
        case error, query
        case next = "continue"
    }

    struct Failure: Decodable, Sendable {
        let code: String
        let info: String
    }

    struct Next: Decodable, Sendable {
        let gsroffset: Int
    }

    struct Query: Decodable, Sendable {
        let pages: [Page]
    }

    struct Page: Decodable, Sendable {
        let pageid: Int
        let title: String
        let index: Int
        let imageinfo: [ImageInfo]?

        func photo(matching orientation: PhotoFilters.Orientation) -> Photo? {
            guard let info = imageinfo?.first,
                  orientation.matches(width: info.width, height: info.height),
                  let original = URL(string: info.url) else { return nil }
            let metadata = info.extmetadata ?? [:]
            let artist = metadata["Artist"].map { HTMLText($0.value) }
            let large = info.responsiveUrls?["2"].flatMap(URL.init(string:))
            return Photo(id: "commons-\(pageid)",
                         title: metadata["ObjectName"].flatMap { HTMLText($0.value).text.nonEmpty } ?? fileTitle,
                         // Originals can be tens of megabytes; this one is 1280 pixels wide.
                         imageURL: large ?? original,
                         thumbnailURL: info.thumburl.flatMap(URL.init(string:)),
                         creator: artist?.text.nonEmpty,
                         creatorURL: artist?.firstLink,
                         pageURL: info.descriptionurl.flatMap(URL.init(string:)),
                         license: metadata["LicenseShortName"].map {
                             License(name: $0.value, url: metadata["LicenseUrl"].flatMap { URL(string: $0.value) })
                         },
                         attribution: nil)
        }

        /// "File:Everest, Himalayas.jpg" becomes "Everest, Himalayas".
        private var fileTitle: String {
            let name = title.split(separator: ":", maxSplits: 1).last.map(String.init) ?? title
            return (name as NSString).deletingPathExtension
        }
    }

    struct ImageInfo: Decodable, Sendable {
        let url: String
        let thumburl: String?
        let responsiveUrls: [String: String]?
        let descriptionurl: String?
        let width: Int
        let height: Int
        let extmetadata: [String: Metadata]?
    }

    struct Metadata: Decodable, Sendable {
        let value: String

        enum CodingKeys: String, CodingKey {
            case value
        }

        init(from decoder: Decoder) throws {
            // Some fields hold a number instead of text.
            let container = try decoder.container(keyedBy: CodingKeys.self)
            value = (try? container.decode(String.self, forKey: .value)) ?? ""
        }
    }
}
