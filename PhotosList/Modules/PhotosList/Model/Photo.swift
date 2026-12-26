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
    /// Set when these photos were saved by an earlier search, with the reason new ones are missing.
    var savedReason: SavedReason?

    var hasNextPage: Bool { page < totalPages }
}

/// A temporary failure for which saved photos are shown instead of an error.
enum SavedReason: Equatable {
    case offline
    case timedOut
    case unreachable
    case serverProblem
    case rateLimited

    /// `nil` when saved photos would hide something the user has to know, such as a wrong key.
    init?(_ error: NetworkError) {
        switch error {
        case .offline: self = .offline
        case .timedOut: self = .timedOut
        case .unreachable: self = .unreachable
        case .server: self = .serverProblem
        case .rateLimited: self = .rateLimited
        case .insecureConnection, .rejected, .invalidResponse, .service, .unknown: return nil
        }
    }
}
