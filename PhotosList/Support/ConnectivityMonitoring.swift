//
//  ConnectivityMonitoring.swift
//  PhotosList
//

import Foundation

/// Reports when the device gets a connection again.
protocol ConnectivityMonitoring: Sendable {
    /// `true` when online. Starts with the current state.
    func statusUpdates() -> AsyncStream<Bool>
}
