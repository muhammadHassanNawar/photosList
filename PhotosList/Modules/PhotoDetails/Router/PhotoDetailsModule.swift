//
//  PhotoDetailsModule.swift
//  PhotosList
//
//  Created by Mohamed Hassan Nawar on 18/05/2022.
//

import UIKit

/// Creates the photo details screen and connects its layers.
@MainActor
enum PhotoDetailsModule {
    static func build(photo: Photo) -> UIViewController {
        let wireframe = PhotoDetailsWireframe()
        let viewModel = PhotoDetailsViewModel(photo: photo, wireframe: wireframe)
        let viewController = PhotoDetailsViewController(viewModel: viewModel)
        wireframe.viewController = viewController
        return viewController
    }
}
