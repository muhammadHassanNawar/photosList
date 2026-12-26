//
//  PhotoLibrarySaving.swift
//  PhotosList
//

import Foundation

enum PhotoLibraryError: Error {
    case denied
    case failed
}

/// Adds a picture to the user's photo library, asking only for permission to add.
protocol PhotoLibrarySaving: Sendable {
    /// - Throws: `PhotoLibraryError`.
    func save(_ picture: Data) async throws
}
