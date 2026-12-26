//
//  PhotoDetailsModule.swift
//  PhotosList
//
//  Created by Mohamed Hassan Nawar on 18/05/2022.
//

import UIKit

/// Creates the photo screen and connects its layers.
@MainActor
enum PhotoDetailsModule {
    static func present(photos: [Photo], at index: Int, from presenter: UIViewController?, dependencies: AppDependencies) {
        // Ignores a second tap made while the photo is still appearing.
        guard let presenter, presenter.presentedViewController == nil,
              let screen = build(photos: photos, index: index, dependencies: dependencies) else { return }
        presenter.present(screen, animated: true)
    }

    private static func build(photos: [Photo], index: Int, dependencies: AppDependencies) -> UIViewController? {
        let wireframe = PhotoDetailsWireframe()
        guard let viewModel = PhotoDetailsViewModel(photos: photos, index: index, dependencies: .init(
            wireframe: wireframe,
            favorites: dependencies.favorites,
            pictures: dependencies.pictures,
            library: dependencies.library,
            tracker: dependencies.tracker
        )) else { return nil }
        let screen = PhotoDetailsViewController(viewModel: viewModel)
        let navigationController = UINavigationController(rootViewController: screen)
        // Full screen, so that the grid below appears again and shows removed favorites.
        navigationController.modalPresentationStyle = .fullScreen
        wireframe.viewController = navigationController
        return navigationController
    }
}
