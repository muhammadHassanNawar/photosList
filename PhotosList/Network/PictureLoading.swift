//
//  PictureLoading.swift
//  PhotosList
//

import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

/// Loads the original bytes of a picture, to save or share it unchanged.
protocol PictureLoading: Sendable {
    func pictureData(at url: URL) async throws -> Data
}

struct PictureLoader: PictureLoading {
    private let session: URLSession

    init(session: URLSession = URLSessionAdapter.makeSession()) {
        self.session = session
    }

    func pictureData(at url: URL) async throws -> Data {
        if url.isFileURL { return try Data(contentsOf: url) }
        let (data, response) = try await session.data(from: url)
        if let statusCode = (response as? HTTPURLResponse)?.statusCode, !(200..<300 ~= statusCode) {
            throw NetworkError(statusCode: statusCode)
        }
        return data
    }
}
