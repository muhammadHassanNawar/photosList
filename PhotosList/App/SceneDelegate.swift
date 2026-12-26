//
//  SceneDelegate.swift
//  PhotosList
//

import UIKit

final class SceneDelegate: UIResponder, UIWindowSceneDelegate {
    var window: UIWindow?

    func scene(_ scene: UIScene,
               willConnectTo session: UISceneSession,
               options connectionOptions: UIScene.ConnectionOptions) {
        guard let windowScene = scene as? UIWindowScene else { return }
        let window = UIWindow(windowScene: windowScene)
        window.rootViewController = PhotosListModule.build(dependencies: .forThisLaunch())
        window.makeKeyAndVisible()
        self.window = window
    }
}
