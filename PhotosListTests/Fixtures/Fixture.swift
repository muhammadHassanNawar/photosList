//
//  Fixture.swift
//  PhotosListTests
//
//  Created by Mohamed Hassan Nawar on 19/05/2022.
//

import Foundation

enum Fixture {
    private final class BundleToken {}

    static func data(_ name: String) throws -> Data {
        let url = Bundle(for: BundleToken.self).url(forResource: name, withExtension: "json")
        guard let url else { throw CocoaError(.fileNoSuchFile) }
        return try Data(contentsOf: url)
    }
}
