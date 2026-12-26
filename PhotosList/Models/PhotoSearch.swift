//
//  PhotoSearch.swift
//  PhotosList
//

import Foundation

/// What the user asked for: words, narrowed by filters.
struct PhotoSearch: Codable, Hashable, Sendable {
    let text: String
    var filters = PhotoFilters()
}

struct PhotoFilters: Codable, Hashable, Sendable {
    enum License: String, Codable, CaseIterable, Sendable {
        case any, commercial, publicDomain
    }

    enum Orientation: String, Codable, CaseIterable, Sendable {
        case any, landscape, portrait, square
    }

    enum Size: String, Codable, CaseIterable, Sendable {
        case any, small, medium, large
    }

    var license = License.any
    var orientation = Orientation.any
    var size = Size.any

    var isActive: Bool { self != PhotoFilters() }
}

extension PhotoFilters.Orientation {
    /// For services that cannot filter by shape themselves.
    func matches(width: Int, height: Int) -> Bool {
        guard width > 0, height > 0 else { return self == .any }
        let ratio = Double(width) / Double(height)
        switch self {
        case .any: return true
        case .landscape: return ratio > 1.1
        case .portrait: return ratio < 0.9
        case .square: return 0.9...1.1 ~= ratio
        }
    }
}
