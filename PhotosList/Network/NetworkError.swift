//
//  NetworkError.swift
//  PhotosList
//

import Foundation

enum NetworkError: Error, Equatable {
    case offline
    case rateLimited
    case server(statusCode: Int)
    case invalidResponse
    /// The service answered, but refused the request.
    case service(message: String)
    case unknown

    init(_ error: URLError) {
        switch error.code {
        case .notConnectedToInternet, .networkConnectionLost, .dataNotAllowed, .internationalRoamingOff:
            self = .offline
        default:
            self = .unknown
        }
    }

    init(statusCode: Int) {
        self = statusCode == 429 ? .rateLimited : .server(statusCode: statusCode)
    }
}

extension NetworkError: LocalizedError {
    var errorDescription: String? {
        switch self {
        case .offline:
            return NSLocalizedString("You appear to be offline, and there are no saved results for this search.",
                                     comment: "Offline error")
        case .rateLimited:
            return NSLocalizedString("Too many searches in a short time. Please wait a moment and try again.",
                                     comment: "Rate limit error")
        case .server, .invalidResponse, .unknown:
            return NSLocalizedString("Something went wrong while loading photos. Please try again.",
                                     comment: "Generic error")
        case .service(let message):
            return message
        }
    }
}
