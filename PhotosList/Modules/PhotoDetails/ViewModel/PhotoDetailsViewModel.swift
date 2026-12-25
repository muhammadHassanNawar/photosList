//
//  PhotoDetailsViewModel.swift
//  PhotosList
//
//  Created by Mohamed Hassan Nawar on 18/05/2022.
//

import Foundation

@MainActor
protocol PhotoDetailsViewModelProtocol {
    var imageURL: URL { get }
    var caption: String { get }
    func didPressDismiss()
}

@MainActor
final class PhotoDetailsViewModel: PhotoDetailsViewModelProtocol {
    private let photo: Photo
    private let wireframe: PhotoDetailsWireframeProtocol

    init(photo: Photo, wireframe: PhotoDetailsWireframeProtocol) {
        self.photo = photo
        self.wireframe = wireframe
    }

    var imageURL: URL { photo.imageURL }

    var caption: String { photo.attribution ?? photo.title }

    func didPressDismiss() {
        wireframe.dismiss()
    }
}
