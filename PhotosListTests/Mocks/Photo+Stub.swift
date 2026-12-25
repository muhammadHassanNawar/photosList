//
//  Photo+Stub.swift
//  PhotosListTests
//
//  Created by Mohamed Hassan Nawar on 18/05/2022.
//

import Foundation
@testable import PhotosList

extension Photo {
    static func stub(_ id: String, title: String = "Title", attribution: String? = nil) -> Photo {
        Photo(id: id, title: title, imageURL: URL(string: "https://example.com/\(id).jpg")!, attribution: attribution)
    }
}
