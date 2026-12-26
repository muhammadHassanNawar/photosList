//
//  PathConnectivityMonitor.swift
//  PhotosList
//

import Network

struct PathConnectivityMonitor: ConnectivityMonitoring {
    func statusUpdates() -> AsyncStream<Bool> {
        AsyncStream { continuation in
            let monitor = NWPathMonitor()
            monitor.pathUpdateHandler = { continuation.yield($0.status == .satisfied) }
            continuation.onTermination = { _ in monitor.cancel() }
            monitor.start(queue: DispatchQueue(label: "connectivity"))
        }
    }
}
