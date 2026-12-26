//
//  HTMLText.swift
//  PhotosList
//

import Foundation

/// The plain text and the first link of a short piece of HTML, such as an author's name on Commons.
struct HTMLText {
    let text: String
    let firstLink: URL?

    /// In this order: "&amp;" comes last, so that "&amp;lt;" becomes "&lt;" and not "<".
    private static let entities = [("&quot;", "\""), ("&#039;", "'"), ("&#39;", "'"), ("&lt;", "<"), ("&gt;", ">"),
                                   ("&nbsp;", " "), ("&amp;", "&")]

    init(_ html: String) {
        var text = html.replacingOccurrences(of: "<[^>]+>", with: " ", options: .regularExpression)
        for (entity, character) in Self.entities {
            text = text.replacingOccurrences(of: entity, with: character)
        }
        self.text = text.split(whereSeparator: \.isWhitespace).joined(separator: " ")
        firstLink = Self.firstLink(in: html)
    }

    private static func firstLink(in html: String) -> URL? {
        guard let start = html.range(of: "href=\"")?.upperBound,
              let end = html[start...].firstIndex(of: "\"") else { return nil }
        let address = html[start..<end].replacingOccurrences(of: "&amp;", with: "&")
        let url = URL(string: address.hasPrefix("//") ? "https:" + address : address)
        return url?.scheme == "https" || url?.scheme == "http" ? url : nil
    }
}

extension String {
    var nonEmpty: String? { isEmpty ? nil : self }
}
