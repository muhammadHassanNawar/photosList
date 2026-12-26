//
//  StubURLProtocol.swift
//  PhotosListTests
//

import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

/// Answers the requests of a `URLSession` without a network. Each test uses its own host.
final class StubURLProtocol: URLProtocol, @unchecked Sendable {
    enum Answer: Sendable {
        case response(status: Int, body: Data)
        case failure(URLError.Code)
        /// Never answers, so that a cancel can be tested.
        case silence
    }

    nonisolated(unsafe) private static var answers: [String: Answer] = [:]
    private static let lock = NSLock()

    static func session(host: String, answer: Answer) -> URLSession {
        lock.lock()
        answers[host] = answer
        lock.unlock()
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [StubURLProtocol.self]
        return URLSession(configuration: configuration)
    }

    override static func canInit(with request: URLRequest) -> Bool { true }

    override static func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        Self.lock.lock()
        let answer = request.url?.host.flatMap { Self.answers[$0] }
        Self.lock.unlock()
        switch answer {
        case .response(let status, let body):
            guard let url = request.url,
                  let response = HTTPURLResponse(url: url, statusCode: status, httpVersion: nil,
                                                 headerFields: nil) else { return }
            client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
            client?.urlProtocol(self, didLoad: body)
            client?.urlProtocolDidFinishLoading(self)
        case .failure(let code):
            client?.urlProtocol(self, didFailWithError: URLError(code))
        case .silence, nil:
            break
        }
    }

    override func stopLoading() {}
}
