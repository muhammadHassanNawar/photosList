//
//  NetworkErrorTests.swift
//  PhotosListTests
//

import XCTest
@testable import PhotosList

final class NetworkErrorTests: XCTestCase {
    func testURLErrors_areSeparated() {
        let expected: [(URLError.Code, NetworkError)] = [
            (.notConnectedToInternet, .offline), (.networkConnectionLost, .offline),
            (.timedOut, .timedOut),
            (.cannotFindHost, .unreachable), (.cannotConnectToHost, .unreachable), (.dnsLookupFailed, .unreachable),
            (.secureConnectionFailed, .insecureConnection), (.serverCertificateUntrusted, .insecureConnection),
            (.badURL, .unknown)
        ]
        for (code, error) in expected {
            XCTAssertEqual(NetworkError(URLError(code)), error, "\(code)")
        }
    }

    func testStatusCodes_areSeparated() {
        XCTAssertEqual(NetworkError(statusCode: 429), .rateLimited)
        XCTAssertEqual(NetworkError(statusCode: 401), .rejected(statusCode: 401))
        XCTAssertEqual(NetworkError(statusCode: 500), .server(statusCode: 500))
        XCTAssertEqual(NetworkError(statusCode: 503), .server(statusCode: 503))
    }

    func testOfflineTexts_differForFirstAndNextPage() {
        let first = ErrorMessage.firstPage(NetworkError.offline)
        let next = ErrorMessage.nextPage(NetworkError.offline)

        XCTAssertTrue(first.nextStep.contains("no saved photos"))
        XCTAssertFalse(next.nextStep.contains("saved"), "Photos are on screen when the next page fails")
    }

    func testServiceMessage_isShownToTheUser() {
        XCTAssertEqual(ErrorMessage.firstPage(NetworkError.service(message: "Invalid API Key")).nextStep, "Invalid API Key")
    }
}
