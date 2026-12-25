//
//  Photo.swift
//  PhotosList
//
//  Created by Mohamed Hassan Nawar on 17/05/2022.
//

import Foundation

struct Photo: Codable, Equatable {
    let id: String
    let title: String
    let imageURL: URL
    /// Credit line required by the photo's licence, when the source provides one.
    let attribution: String?
}

struct PhotosPage: Equatable {
    let photos: [Photo]
    let page: Int
    let totalPages: Int
    /// `true` when the photos were saved by an earlier search because there is no connection.
    var isOffline = false

    var hasNextPage: Bool { page < totalPages }
}
