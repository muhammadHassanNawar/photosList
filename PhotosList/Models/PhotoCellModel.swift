//
//  PhotoCellModel.swift
//  PhotosList
//

import Foundation

/// What a cell of the photo grid shows.
struct PhotoCellModel: Hashable, Sendable {
    let id: String
    let pictureURL: URL
    let title: String
    let author: String

    /// - Parameter localPictureURL: a copy on the device, used instead of the network when there is one.
    init(photo: Photo, localPictureURL: URL? = nil) {
        id = photo.id
        pictureURL = localPictureURL ?? photo.thumbnailURL ?? photo.imageURL
        title = photo.title.nonEmpty ?? Texts.untitled
        author = photo.creator ?? photo.attribution ?? Texts.unknownAuthor
    }

    var accessibilityLabel: String { Texts.photo(titled: title, by: author) }
}
