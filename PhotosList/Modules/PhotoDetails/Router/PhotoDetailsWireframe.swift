//
//  PhotoDetailsWireframe.swift
//  PhotosList
//
//  Created by Mohamed Hassan Nawar on 18/05/2022.
//

import UIKit

@MainActor
protocol PhotoDetailsWireframeProtocol {
    func dismiss()
}

@MainActor
final class PhotoDetailsWireframe: PhotoDetailsWireframeProtocol {
    // Weak: the view controller already owns this wireframe through its view model.
    weak var viewController: UIViewController?

    func dismiss() {
        viewController?.dismiss(animated: true)
    }
}
