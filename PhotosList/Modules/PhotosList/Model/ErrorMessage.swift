//
//  ErrorMessage.swift
//  PhotosList
//

import Foundation

/// What to tell the user about a failure: what happened, and what to do next.
struct ErrorMessage: Equatable {
    let title: String
    let nextStep: String

    /// For a search with nothing to show.
    static func firstPage(_ error: Error) -> ErrorMessage {
        guard error as? NetworkError == .offline else { return ErrorMessage(error) }
        return ErrorMessage(
            title: NSLocalizedString("You are offline", comment: "Error title"),
            nextStep: NSLocalizedString("There are no saved photos for this search. Connect to the internet and try again.",
                                        comment: "Error next step, first page")
        )
    }

    /// For a later page, when photos are already on screen.
    static func nextPage(_ error: Error) -> ErrorMessage {
        guard error as? NetworkError == .offline else { return ErrorMessage(error) }
        return ErrorMessage(
            title: NSLocalizedString("You are offline", comment: "Error title"),
            nextStep: NSLocalizedString("Connect to the internet to load more photos.",
                                        comment: "Error next step, later page")
        )
    }

    private init(title: String, nextStep: String) {
        self.title = title
        self.nextStep = nextStep
    }

    private init(_ error: Error) {
        let tryLater = NSLocalizedString("Please wait a moment and try again.", comment: "Error next step")
        switch error as? NetworkError {
        case .timedOut:
            title = NSLocalizedString("This is taking too long", comment: "Error title")
            nextStep = NSLocalizedString("Check your connection and try again.", comment: "Error next step")
        case .unreachable:
            title = NSLocalizedString("The photo service cannot be reached", comment: "Error title")
            nextStep = tryLater
        case .insecureConnection:
            title = NSLocalizedString("The connection is not secure", comment: "Error title")
            nextStep = NSLocalizedString("Use another network and try again.", comment: "Error next step")
        case .rateLimited:
            title = NSLocalizedString("Too many searches", comment: "Error title")
            nextStep = NSLocalizedString("The photo service limits how often you can search. Please try again later.",
                                         comment: "Error next step")
        case .server:
            title = NSLocalizedString("The photo service has a problem", comment: "Error title")
            nextStep = tryLater
        case .service(let message):
            title = NSLocalizedString("The photo service refused this search", comment: "Error title")
            nextStep = message
        case .rejected:
            title = NSLocalizedString("The photo service refused this search", comment: "Error title")
            nextStep = NSLocalizedString("Try different words.", comment: "Error next step")
        case .offline, .invalidResponse, .unknown, nil:
            title = NSLocalizedString("Something went wrong", comment: "Error title")
            nextStep = tryLater
        }
    }
}
