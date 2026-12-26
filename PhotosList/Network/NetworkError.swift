//
//  NetworkError.swift
//  PhotosList
//

import Foundation

enum NetworkError: Error, Equatable, Sendable {
    case offline
    case timedOut
    /// The connection works, but the server could not be found or did not answer.
    case unreachable
    case insecureConnection
    case rateLimited
    /// A failure on the server's side (5xx).
    case server(statusCode: Int)
    /// The server refused this request (4xx), so repeating it cannot help.
    case rejected(statusCode: Int)
    case invalidResponse
    /// The service answered, but refused the request with a reason.
    case service(message: String)
    case unknown

    init(_ error: URLError) {
        switch error.code {
        case .notConnectedToInternet, .networkConnectionLost, .dataNotAllowed, .internationalRoamingOff, .callIsActive:
            self = .offline
        case .timedOut:
            self = .timedOut
        case .cannotFindHost, .cannotConnectToHost, .dnsLookupFailed:
            self = .unreachable
        case .secureConnectionFailed, .serverCertificateUntrusted, .serverCertificateHasBadDate,
             .serverCertificateNotYetValid, .serverCertificateHasUnknownRoot, .clientCertificateRejected,
             .clientCertificateRequired, .appTransportSecurityRequiresSecureConnection:
            self = .insecureConnection
        case .badServerResponse, .cannotParseResponse, .cannotDecodeRawData, .cannotDecodeContentData:
            self = .invalidResponse
        default:
            self = .unknown
        }
    }

    init(statusCode: Int) {
        switch statusCode {
        case 429: self = .rateLimited
        case 400..<500: self = .rejected(statusCode: statusCode)
        default: self = .server(statusCode: statusCode)
        }
    }
}
