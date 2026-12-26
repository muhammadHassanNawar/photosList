//
//  PhotosListWireframe.swift
//  PhotosList
//
//  Created by Mohamed Hassan Nawar on 17/05/2022.
//

import UIKit

final class PhotosListWireframe: PhotosListWireframeProtocol {
    // Weak: the navigation controller already owns this wireframe through the screen's view model.
    weak var navigationController: UINavigationController?

    private let dependencies: AppDependencies

    init(dependencies: AppDependencies) {
        self.dependencies = dependencies
    }

    func showDetails(of photos: [Photo], at index: Int) {
        PhotoDetailsModule.present(photos: photos, at: index, from: navigationController, dependencies: dependencies)
    }

    func showFavorites() {
        let favorites = FavoritesModule.build(dependencies: dependencies, navigationController: navigationController)
        navigationController?.pushViewController(favorites, animated: true)
    }
}
