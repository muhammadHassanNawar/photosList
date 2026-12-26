//
//  EventTracking.swift
//  PhotosList
//

import Foundation

/// What happens in the app, for logs and reports. Never holds what the user searched for.
enum AppEvent: Equatable, Sendable {
    case searched(hasFilters: Bool)
    case openedPhoto
    case sharedPhoto
    case savedPhoto
    case addedFavorite
    case failed(reason: String)
    case foundDamagedData
}

protocol EventTracking: Sendable {
    func track(_ event: AppEvent)
}

extension AppEvent {
    /// Keeps the kind of failure and leaves out any text from the service, which could repeat the search.
    static func failed(_ error: Error) -> AppEvent {
        let reason: String
        switch error as? NetworkError {
        case .offline: reason = "offline"
        case .timedOut: reason = "timedOut"
        case .unreachable: reason = "unreachable"
        case .insecureConnection: reason = "insecureConnection"
        case .rateLimited: reason = "rateLimited"
        case .server(let code): reason = "server \(code)"
        case .rejected(let code): reason = "rejected \(code)"
        case .invalidResponse: reason = "invalidResponse"
        case .service: reason = "service"
        case .unknown, nil: reason = "unknown"
        }
        return .failed(reason: reason)
    }
}
