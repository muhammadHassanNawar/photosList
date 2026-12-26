//
//  NetworkingInterface.swift
//  PhotosList
//
//  Created by Mohamed Hassan Nawar on 17/05/2022.
//

import Foundation

/// Describes a GET request that returns JSON.
struct Endpoint: Equatable, Sendable {
    let url: URL
    let parameters: [String: String]
}

/// Hides the HTTP client from the rest of the app.
protocol NetworkingInterface: Sendable {
    /// - Throws: `NetworkError`, or `CancellationError` when the surrounding task is cancelled.
    func request<Response: Decodable & Sendable>(_ endpoint: Endpoint) async throws -> Response
}
