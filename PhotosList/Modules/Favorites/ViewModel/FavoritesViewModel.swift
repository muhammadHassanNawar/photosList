//
//  FavoritesViewModel.swift
//  PhotosList
//

import Combine
import Foundation

@MainActor
protocol FavoritesWireframeProtocol {
    func showDetails(of photos: [Photo], at index: Int)
}

@MainActor
protocol FavoritesViewModelProtocol: AnyObject {
    /// `nil` until the favorites have been read.
    var cellModelsPublisher: AnyPublisher<[PhotoCellModel]?, Never> { get }
    func load()
    func didSelectPhoto(at index: Int)
}

@MainActor
final class FavoritesViewModel: FavoritesViewModelProtocol {
    private let store: FavoritesStoring
    private let wireframe: FavoritesWireframeProtocol
    private let tracker: EventTracking
    private let cellModels = CurrentValueSubject<[PhotoCellModel]?, Never>(nil)
    private var photos: [Photo] = []
    /// Readable so that tests can wait for it.
    private(set) var loadTask: Task<Void, Never>?

    init(store: FavoritesStoring, wireframe: FavoritesWireframeProtocol, tracker: EventTracking) {
        self.store = store
        self.wireframe = wireframe
        self.tracker = tracker
    }

    var cellModelsPublisher: AnyPublisher<[PhotoCellModel]?, Never> { cellModels.eraseToAnyPublisher() }

    func load() {
        loadTask = Task { [weak self, store] in
            let photos = await store.favorites()
            var models: [PhotoCellModel] = []
            for photo in photos {
                models.append(PhotoCellModel(photo: photo, localPictureURL: await store.localPictureURL(for: photo)))
            }
            self?.photos = photos
            self?.cellModels.send(models)
        }
    }

    func didSelectPhoto(at index: Int) {
        guard photos.indices.contains(index) else { return }
        tracker.track(.openedPhoto)
        wireframe.showDetails(of: photos, at: index)
    }
}
