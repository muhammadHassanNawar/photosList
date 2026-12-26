//
//  PhotosListModule.swift
//  PhotosList
//
//  Created by Mohamed Hassan Nawar on 17/05/2022.
//

import UIKit

/// Creates the search screen and connects its layers.
@MainActor
enum PhotosListModule {
    static func build(dependencies: AppDependencies) -> UIViewController {
        let interactor = PhotosListInteractor(service: PhotosServiceFactory.make(network: dependencies.network),
                                              cache: dependencies.cache)
        let wireframe = PhotosListWireframe(dependencies: dependencies)
        let viewModel = PhotosListViewModel(dependencies: .init(
            interactor: interactor,
            wireframe: wireframe,
            recentSearches: dependencies.recentSearches,
            connectivity: dependencies.connectivity,
            tracker: dependencies.tracker,
            savedData: [dependencies.cache, dependencies.recentSearches, dependencies.favorites]
        ))
        let viewController = PhotosListViewController(viewModel: viewModel)
        let navigationController = UINavigationController(rootViewController: viewController)
        wireframe.navigationController = navigationController
        Task { await dependencies.favorites.savePendingPictures() }
        return navigationController
    }
}
