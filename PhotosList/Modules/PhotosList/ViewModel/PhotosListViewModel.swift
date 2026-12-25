//
//  PhotosListViewModel.swift
//  PhotosList
//
//  Created by Mohamed Hassan Nawar on 17/05/2022.
//

import Combine
import Foundation

enum PhotosListState: Equatable {
    case idle
    case loading
    case loaded(isOffline: Bool)
    case loadingNextPage
    case empty(query: String)
    case failed(message: String)
    /// The photos already on screen are kept.
    case nextPageFailed(message: String)
}

struct PhotoCellModel: Equatable {
    let imageURL: URL
    let title: String
    let showsBanner: Bool
}

@MainActor
protocol PhotosListViewModelProtocol: AnyObject {
    var statePublisher: AnyPublisher<PhotosListState, Never> { get }
    var numberOfPhotos: Int { get }
    func cellModel(at index: Int) -> PhotoCellModel?
    func search(for text: String)
    func cancelSearch()
    func willDisplayPhoto(at index: Int)
    func didSelectPhoto(at index: Int)
}

@MainActor
final class PhotosListViewModel {
    private static let bannerInterval = 5

    private let interactor: PhotosListInteractorProtocol
    private let wireframe: PhotosListWireframeProtocol
    // A subject rather than `@Published`, which emits before the new value is stored.
    private let state = CurrentValueSubject<PhotosListState, Never>(.idle)
    private var photos: [Photo] = []
    private var query = ""
    private var lastPage: PhotosPage?
    /// The request in progress. Readable so that tests can wait for it.
    private(set) var loadTask: Task<Void, Never>?

    init(interactor: PhotosListInteractorProtocol, wireframe: PhotosListWireframeProtocol) {
        self.interactor = interactor
        self.wireframe = wireframe
    }

    deinit {
        loadTask?.cancel()
    }

    // MARK: - Loading
    private func reset(query: String) {
        loadTask?.cancel()
        loadTask = nil
        lastPage = nil
        photos = []
        self.query = query
    }

    private func load(page: Int) {
        let query = query
        loadTask = Task { [weak self, interactor] in
            let result: Result<PhotosPage, Error>
            do {
                result = .success(try await interactor.loadPhotos(query: query, page: page))
            } catch {
                result = .failure(error)
            }
            // A newer search or a cancel makes this answer out of date.
            guard !Task.isCancelled else { return }
            self?.didLoad(result, page: page)
        }
    }

    private func didLoad(_ result: Result<PhotosPage, Error>, page: Int) {
        loadTask = nil
        switch result {
        case .success(let loadedPage):
            lastPage = loadedPage
            appendNewPhotos(loadedPage.photos)
            state.send(photos.isEmpty ? .empty(query: query) : .loaded(isOffline: loadedPage.isOffline))
        case .failure(let error):
            let message = error.localizedDescription
            state.send(page == 1 ? .failed(message: message) : .nextPageFailed(message: message))
        }
    }

    /// Results can shift between requests, so a later page may repeat photos from an earlier one.
    private func appendNewPhotos(_ newPhotos: [Photo]) {
        var knownIDs = Set(photos.map(\.id))
        photos += newPhotos.filter { knownIDs.insert($0.id).inserted }
    }
}

// MARK: - PhotosListViewModelProtocol
extension PhotosListViewModel: PhotosListViewModelProtocol {
    var statePublisher: AnyPublisher<PhotosListState, Never> { state.eraseToAnyPublisher() }

    var numberOfPhotos: Int { photos.count }

    func cellModel(at index: Int) -> PhotoCellModel? {
        guard photos.indices.contains(index) else { return nil }
        let photo = photos[index]
        return PhotoCellModel(imageURL: photo.imageURL,
                              title: photo.title,
                              showsBanner: (index + 1).isMultiple(of: Self.bannerInterval))
    }

    func search(for text: String) {
        let text = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }
        reset(query: text)
        state.send(.loading)
        load(page: 1)
    }

    func cancelSearch() {
        reset(query: "")
        state.send(.idle)
    }

    func willDisplayPhoto(at index: Int) {
        guard index == photos.count - 1, loadTask == nil, let lastPage, lastPage.hasNextPage else { return }
        state.send(.loadingNextPage)
        load(page: lastPage.page + 1)
    }

    func didSelectPhoto(at index: Int) {
        guard photos.indices.contains(index) else { return }
        wireframe.showDetails(of: photos[index])
    }
}
