//
//  AppDelegate.swift
//  PhotosList
//
//  Created by Mohamed Hassan Nawar on 17/05/2022.
//

import UIKit

@main
final class AppDelegate: UIResponder, UIApplicationDelegate {
    private let metrics = MetricsReporter()

    func application(_ application: UIApplication,
                     didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        PictureCache.configure()
        metrics.start()
        return true
    }
}
