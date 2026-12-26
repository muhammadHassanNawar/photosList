//
//  URLSessionAdapter.swift
//  PhotosList
//

import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

struct URLSessionAdapter: NetworkingInterface {
    private let session: URLSession

    init(session: URLSession = URLSessionAdapter.makeSession()) {
        self.session = session
    }

    func request<Response: Decodable & Sendable>(_ endpoint: Endpoint) async throws -> Response {
        let data = try await data(from: endpoint)
        do {
            return try JSONDecoder().decode(Response.self, from: data)
        } catch {
            throw NetworkError.invalidResponse
        }
    }

    private func data(from endpoint: Endpoint) async throws -> Data {
        guard let url = endpoint.requestURL else { throw NetworkError.unknown }
        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await session.data(from: url)
        } catch let error as URLError {
            throw error.code == .cancelled ? CancellationError() : NetworkError(error)
        }
        guard let statusCode = (response as? HTTPURLResponse)?.statusCode else { throw NetworkError.invalidResponse }
        guard 200..<300 ~= statusCode else { throw NetworkError(statusCode: statusCode) }
        return data
    }

    static func makeSession() -> URLSession {
        let configuration = URLSessionConfiguration.default
        configuration.timeoutIntervalForRequest = 20
        // Wikimedia asks every client to say what it is and where to find out more.
        configuration.httpAdditionalHeaders = [
            "User-Agent": "PhotosList/1.0 (https://github.com/muhammadHassanNawar/photosList)"
        ]
        return URLSession(configuration: configuration)
    }
}

extension Endpoint {
    /// Parameters are sorted, so equal endpoints always give the same address.
    var requestURL: URL? {
        guard var components = URLComponents(url: url, resolvingAgainstBaseURL: false) else { return nil }
        components.queryItems = parameters.sorted { $0.key < $1.key }.map { URLQueryItem(name: $0.key, value: $0.value) }
        // `URLComponents` leaves "+" as it is, and servers read that as a space: "C++" would become "C  ".
        components.percentEncodedQuery = components.percentEncodedQuery?.replacingOccurrences(of: "+", with: "%2B")
        return components.url
    }
}
