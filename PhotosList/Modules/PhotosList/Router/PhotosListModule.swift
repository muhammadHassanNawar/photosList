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
    static func build() -> UIViewController {
        let interactor = PhotosListInteractor(service: PhotosServiceFactory.make(), cache: PhotosCache())
        let wireframe = PhotosListWireframe()
        let viewModel = PhotosListViewModel(interactor: interactor, wireframe: wireframe)
        let viewController = PhotosListViewController(viewModel: viewModel)
        let navigationController = UINavigationController(rootViewController: viewController)
        wireframe.navigationController = navigationController
        return navigationController
    }
}
