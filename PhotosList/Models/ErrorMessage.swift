//
//  ErrorMessage.swift
//  PhotosList
//

import Foundation

/// What to tell the user about a failure: what happened, and what to do next.
struct ErrorMessage: Equatable, Sendable {
    let title: String
    let nextStep: String

    /// For a search with nothing to show.
    static func firstPage(_ error: Error) -> ErrorMessage {
        guard error as? NetworkError == .offline else { return ErrorMessage(error) }
        return ErrorMessage(title: Texts.offlineTitle, nextStep: Texts.offlineFirstPage)
    }

    /// For a later page, when photos are already on screen.
    static func nextPage(_ error: Error) -> ErrorMessage {
        guard error as? NetworkError == .offline else { return ErrorMessage(error) }
        return ErrorMessage(title: Texts.offlineTitle, nextStep: Texts.offlineNextPage)
    }

    private init(title: String, nextStep: String) {
        self.title = title
        self.nextStep = nextStep
    }

    private init(_ error: Error) {
        switch error as? NetworkError {
        case .timedOut: self.init(title: Texts.timedOutTitle, nextStep: Texts.timedOutStep)
        case .unreachable: self.init(title: Texts.unreachableTitle, nextStep: Texts.tryLater)
        case .insecureConnection: self.init(title: Texts.insecureTitle, nextStep: Texts.insecureStep)
        case .rateLimited: self.init(title: Texts.rateLimitedTitle, nextStep: Texts.rateLimitedStep)
        case .server: self.init(title: Texts.serverTitle, nextStep: Texts.tryLater)
        case .service(let message): self.init(title: Texts.refusedTitle, nextStep: message)
        case .rejected: self.init(title: Texts.refusedTitle, nextStep: Texts.refusedStep)
        case .offline, .invalidResponse, .unknown, nil: self.init(title: Texts.unknownTitle, nextStep: Texts.tryLater)
        }
    }
}
