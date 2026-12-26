//
//  URLSessionAdapterTests.swift
//  PhotosListTests
//

import XCTest
@testable import PhotosList

final class URLSessionAdapterTests: XCTestCase {
    private struct Greeting: Codable, Equatable, Sendable {
        let text: String
    }

    func testAnswer_isDecoded() async throws {
        let greeting: Greeting = try await Self.request(.response(status: 200, body: Data(#"{"text": "hi"}"#.utf8)))

        XCTAssertEqual(greeting, Greeting(text: "hi"))
    }

    func testEachFailure_isSeparate() async {
        let expected: [(StubURLProtocol.Answer, NetworkError)] = [
            (.failure(.notConnectedToInternet), .offline),
            (.failure(.timedOut), .timedOut),
            (.failure(.cannotFindHost), .unreachable),
            (.failure(.serverCertificateUntrusted), .insecureConnection),
            (.response(status: 429, body: Data()), .rateLimited),
            (.response(status: 403, body: Data()), .rejected(statusCode: 403)),
            (.response(status: 502, body: Data()), .server(statusCode: 502)),
            (.response(status: 200, body: Data("<html>".utf8)), .invalidResponse)
        ]
        for (answer, error) in expected {
            do {
                let _: Greeting = try await Self.request(answer)
                XCTFail("Expected \(error)")
            } catch let thrown {
                XCTAssertEqual(thrown as? NetworkError, error)
            }
        }
    }

    func testCancel_staysACancel() async {
        let task = Task { () -> Greeting in try await URLSessionAdapterTests.request(.silence) }
        try? await Task.sleep(nanoseconds: 100_000_000)
        task.cancel()

        do {
            _ = try await task.value
            XCTFail("Expected a cancellation")
        } catch {
            XCTAssertTrue(error is CancellationError, "\(error)")
        }
    }

    func testSpecialCharacters_reachTheServiceUnchanged() {
        let endpoint = Endpoint(url: URL(string: "https://example.com/search")!, parameters: ["q": "C++ & قطط", "a": "1"])

        let address = endpoint.requestURL?.absoluteString

        XCTAssertEqual(address, "https://example.com/search?a=1&q=C%2B%2B%20%26%20%D9%82%D8%B7%D8%B7")
    }

    private static func request(_ answer: StubURLProtocol.Answer) async throws -> Greeting {
        let host = "\(UUID().uuidString.lowercased()).example.com"
        let adapter = URLSessionAdapter(session: StubURLProtocol.session(host: host, answer: answer))
        let url = try XCTUnwrap(URL(string: "https://\(host)/"))
        return try await adapter.request(Endpoint(url: url, parameters: [:]))
    }
}
