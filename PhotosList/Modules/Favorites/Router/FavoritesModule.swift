//
//  FavoritesModule.swift
//  PhotosList
//

import UIKit

/// Creates the favorites screen and connects its layers.
@MainActor
enum FavoritesModule {
    static func build(dependencies: AppDependencies, navigationController: UINavigationController?) -> UIViewController {
        let wireframe = FavoritesWireframe(navigationController: navigationController, dependencies: dependencies)
        let viewModel = FavoritesViewModel(store: dependencies.favorites, wireframe: wireframe,
                                           tracker: dependencies.tracker)
        return FavoritesViewController(viewModel: viewModel)
    }
}

final class FavoritesWireframe: FavoritesWireframeProtocol {
    // Weak: the navigation controller already owns this wireframe through the screen's view model.
    private weak var navigationController: UINavigationController?
    private let dependencies: AppDependencies

    init(navigationController: UINavigationController?, dependencies: AppDependencies) {
        self.navigationController = navigationController
        self.dependencies = dependencies
    }

    func showDetails(of photos: [Photo], at index: Int) {
        PhotoDetailsModule.present(photos: photos, at: index, from: navigationController, dependencies: dependencies)
    }
}
