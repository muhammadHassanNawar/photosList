//
//  Photo.swift
//  PhotosList
//
//  Created by Mohamed Hassan Nawar on 17/05/2022.
//

import Foundation

struct Photo: Codable, Hashable, Sendable {
    let id: String
    let title: String
    /// The large picture, for the photo screen.
    let imageURL: URL
    /// A small picture, for the grid.
    var thumbnailURL: URL?
    var creator: String?
    var creatorURL: URL?
    /// The page where the photo was published.
    var pageURL: URL?
    var license: License?
    /// A ready-made credit line. Photos saved by version 1 have only this.
    var attribution: String?
}

struct License: Codable, Hashable, Sendable {
    /// Short name, such as "CC BY-SA 2.0".
    let name: String
    var url: URL?
}

extension Photo {
    /// One line with title, author, licence and page, to go with the picture wherever it is shared.
    var credit: String {
        let title = title.isEmpty ? nil : "“\(title)”"
        let named = [title, creator, license?.name].compactMap { $0 }
        let text = creator == nil && license == nil ? attribution ?? named.joined(separator: ", ")
            : named.joined(separator: ", ")
        return [text, pageURL?.absoluteString].compactMap { $0 }.filter { !$0.isEmpty }.joined(separator: "\n")
    }
}
