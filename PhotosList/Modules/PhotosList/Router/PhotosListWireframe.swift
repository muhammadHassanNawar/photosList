//
//  PhotosListWireframe.swift
//  PhotosList
//
//  Created by Mohamed Hassan Nawar on 17/05/2022.
//

import UIKit

@MainActor
protocol PhotosListWireframeProtocol {
    func showDetails(of photo: Photo)
}

@MainActor
final class PhotosListWireframe: PhotosListWireframeProtocol {
    // Weak: the navigation controller already owns this wireframe through the screen's view model.
    weak var navigationController: UINavigationController?

    func showDetails(of photo: Photo) {
        // Ignores a second tap made while the details are still appearing.
        guard let navigationController, navigationController.presentedViewController == nil else { return }
        navigationController.present(PhotoDetailsModule.build(photo: photo), animated: true)
    }
}
