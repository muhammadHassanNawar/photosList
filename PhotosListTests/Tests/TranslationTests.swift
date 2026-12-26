//
//  TranslationTests.swift
//  PhotosListTests
//

import XCTest
@testable import PhotosList

final class TranslationTests: XCTestCase {
    func testEveryText_hasAnArabicTranslation() throws {
        let english = try strings(for: "en")
        let arabic = try strings(for: "ar")

        XCTAssertGreaterThan(arabic.count, 60)
        XCTAssertEqual(Set(english.keys).subtracting(arabic.keys), [])
        for (key, translation) in arabic {
            XCTAssertNotEqual(key, translation)
            let placeholders = key.components(separatedBy: "%").count
            XCTAssertEqual(placeholders, translation.components(separatedBy: "%").count, key)
        }
    }

    private func strings(for language: String) throws -> [String: String] {
        let path = try XCTUnwrap(Bundle.main.path(forResource: "Localizable", ofType: "strings", inDirectory: nil,
                                                  forLocalization: language))
        return try XCTUnwrap(NSDictionary(contentsOfFile: path) as? [String: String])
    }
}
