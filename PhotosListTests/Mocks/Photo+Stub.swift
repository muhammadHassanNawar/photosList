//
//  Photo+Stub.swift
//  PhotosListTests
//
//  Created by Mohamed Hassan Nawar on 18/05/2022.
//

import Foundation
@testable import PhotosList

extension Photo {
    static func stub(_ id: String, title: String = "Title", creator: String? = "Author") -> Photo {
        Photo(id: id,
              title: title,
              imageURL: URL(string: "https://example.com")!.appendingPathComponent(id + ".jpg"),
              thumbnailURL: URL(string: "https://example.com/\(id)-small.jpg"),
              creator: creator,
              license: License(name: "CC BY 2.0"))
    }
}

extension PhotosPage {
    static func stub(_ page: Int, of total: Int, ids: [String], savedReason: SavedReason? = nil) -> PhotosPage {
        PhotosPage(photos: ids.map { .stub($0) }, page: page, totalPages: total, savedReason: savedReason)
    }
}

extension URL {
    /// A place for one test's files.
    static func temporaryTestDirectory() -> URL {
        FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
    }
}
