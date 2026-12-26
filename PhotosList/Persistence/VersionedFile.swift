//
//  VersionedFile.swift
//  PhotosList
//

import Foundation

/// A JSON file that records the version of its format.
///
/// A file that cannot be read is moved aside, not deleted, so that nothing is lost for good.
struct VersionedFile<Value: Codable & Sendable>: Sendable {
    enum Content {
        case missing
        case value(Value)
        case damaged
    }

    private struct Envelope: Codable {
        let version: Int
        let value: Value
    }

    private struct VersionOnly: Decodable {
        let version: Int
    }

    let url: URL
    let version: Int
    /// Turns the content of an older file into today's value, or returns `nil` if it cannot.
    let upgrade: @Sendable (_ oldVersion: Int, Data) -> Value?

    init(url: URL, version: Int, upgrade: @escaping @Sendable (Int, Data) -> Value? = { _, _ in nil }) {
        self.url = url
        self.version = version
        self.upgrade = upgrade
    }

    func read() -> Content {
        guard let data = try? Data(contentsOf: url) else { return .missing }
        if let value = decode(data) { return .value(value) }
        moveAside()
        return .damaged
    }

    func write(_ value: Value) throws {
        let data = try JSONEncoder().encode(Envelope(version: version, value: value))
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try data.write(to: url, options: .atomic)
    }

    private func decode(_ data: Data) -> Value? {
        let decoder = JSONDecoder()
        // The first format had no version number.
        let storedVersion = (try? decoder.decode(VersionOnly.self, from: data))?.version ?? 1
        return storedVersion == version
            ? (try? decoder.decode(Envelope.self, from: data))?.value
            : upgrade(storedVersion, data)
    }

    private func moveAside() {
        let copy = url.deletingPathExtension().appendingPathExtension("damaged.json")
        try? FileManager.default.removeItem(at: copy)
        try? FileManager.default.moveItem(at: url, to: copy)
    }
}

/// Tells whether saved data could not be read, so that the user can be told once.
protocol DamageReporting: Sendable {
    func wasDamaged() async -> Bool
}
