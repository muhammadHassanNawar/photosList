//
//  RecordedLaunch.swift
//  PhotosList
//

#if DEBUG
import Foundation

/// Replaces the network with recorded answers, for UI tests. Not part of release builds.
struct RecordedLaunch: Sendable {
    enum Scenario: String, Sendable {
        case online, offline, firstPageFailsOnce, nextPageFailsOnce
    }

    let fixtures: URL
    let scenario: Scenario

    static let current: RecordedLaunch? = {
        let environment = ProcessInfo.processInfo.environment
        guard let path = environment["UITEST_FIXTURES"] else { return nil }
        let launch = RecordedLaunch(fixtures: URL(fileURLWithPath: path, isDirectory: true),
                                    scenario: Scenario(rawValue: environment["UITEST_SCENARIO"] ?? "") ?? .online)
        if environment["UITEST_KEEPS_DATA"] == nil {
            try? FileManager.default.removeItem(at: dataDirectory)
        }
        return launch
    }()

    /// Performance tests compare small pictures with the large ones that version 1.1 loaded in the list.
    static var usesLargePicturesInGrid: Bool {
        ProcessInfo.processInfo.environment["UITEST_LARGE_PICTURES"] != nil
    }

    func dependencies() -> AppDependencies {
        AppDependencies(network: RecordedNetwork(fixtures: fixtures, scenario: scenario),
                        connectivity: SilentConnectivity(),
                        cacheDirectory: Self.dataDirectory,
                        dataDirectory: Self.dataDirectory)
    }

    private static let dataDirectory = FileManager.default.temporaryDirectory
        .appendingPathComponent("ui-tests", isDirectory: true)
}

private struct SilentConnectivity: ConnectivityMonitoring {
    func statusUpdates() -> AsyncStream<Bool> {
        AsyncStream { _ in }
    }
}

private actor RecordedNetwork: NetworkingInterface {
    private let fixtures: URL
    private let scenario: RecordedLaunch.Scenario
    private var hasFailed = false

    init(fixtures: URL, scenario: RecordedLaunch.Scenario) {
        self.fixtures = fixtures
        self.scenario = scenario
    }

    func request<Response: Decodable & Sendable>(_ endpoint: Endpoint) async throws -> Response {
        let page = endpoint.parameters["page"] ?? "1"
        try failIfNeeded(page: page)
        let name = endpoint.parameters["q"] == "nothing" ? "empty" : "page-\(page)"
        let json = try String(contentsOf: fixtures.appendingPathComponent(name + ".json"), encoding: .utf8)
            .replacingOccurrences(of: "{{fixtures}}", with: fixtures.absoluteString)
        return try JSONDecoder().decode(Response.self, from: Data(json.utf8))
    }

    private func failIfNeeded(page: String) throws {
        switch scenario {
        case .online: return
        case .offline: throw NetworkError.offline
        case .firstPageFailsOnce where page == "1" && !hasFailed: break
        case .nextPageFailsOnce where page == "2" && !hasFailed: break
        case .firstPageFailsOnce, .nextPageFailsOnce: return
        }
        hasFailed = true
        throw NetworkError.server(statusCode: 500)
    }
}
#endif
