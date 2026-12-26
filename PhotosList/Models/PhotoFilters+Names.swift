//
//  PhotoFilters+Names.swift
//  PhotosList
//

import Foundation

extension PhotoFilters.License {
    var name: String {
        switch self {
        case .any: return Texts.any
        case .commercial: return Texts.commercial
        case .publicDomain: return Texts.publicDomain
        }
    }
}

extension PhotoFilters.Orientation {
    var name: String {
        switch self {
        case .any: return Texts.any
        case .landscape: return Texts.landscape
        case .portrait: return Texts.portrait
        case .square: return Texts.square
        }
    }
}

extension PhotoFilters.Size {
    var name: String {
        switch self {
        case .any: return Texts.any
        case .small: return Texts.small
        case .medium: return Texts.medium
        case .large: return Texts.large
        }
    }
}

extension PhotoFilters {
    /// The active filters in one line, or `nil` when there are none.
    var summary: String? {
        [license == .any ? nil : license.name,
         orientation == .any ? nil : orientation.name,
         size == .any ? nil : size.name].compactMap { $0 }.joined(separator: " · ").nonEmpty
    }
}
