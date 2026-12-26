//
//  Screenshot.swift
//  PhotosListUITests
//

import XCTest

/// Attaches a screenshot to the test report, and keeps a copy in `build/screenshots` when tests run from a checkout.
@MainActor
enum Screenshot {
    static func save(_ app: XCUIApplication, _ name: String) {
        let screenshot = app.screenshot()
        XCTContext.runActivity(named: name) { activity in
            let attachment = XCTAttachment(screenshot: screenshot)
            attachment.name = name
            attachment.lifetime = .keepAlways
            activity.add(attachment)
        }
        let directory = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("build/screenshots", isDirectory: true)
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let device = UIDevice.current.userInterfaceIdiom == .pad ? "ipad" : "iphone"
        try? screenshot.pngRepresentation.write(to: directory.appendingPathComponent("\(device)-\(name).png"))
    }
}
