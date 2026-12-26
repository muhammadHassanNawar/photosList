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
    case loaded(savedReason: SavedReason?)
    case loadingNextPage
    /// Several pages in a row had nothing new. Loading goes on only when the user asks for it.
    case canLoadMore
    case empty(query: String)
    case failed(ErrorMessage)
    /// The photos already on screen are kept.
    case nextPageFailed(ErrorMessage)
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
    func retrySearch()
    func willDisplayPhoto(at index: Int)
    func loadNextPage()
    func didSelectPhoto(at index: Int)
}

@MainActor
final class PhotosListViewModel {
    private static let bannerInterval = 5
    /// How many pages without new photos are skipped before asking the user.
    private static let maxSkippedPages = 3

    private let interactor: PhotosListInteractorProtocol
    private let wireframe: PhotosListWireframeProtocol
    // A subject rather than `@Published`, which emits before the new value is stored.
    private let state = CurrentValueSubject<PhotosListState, Never>(.idle)
    private var photos: [Photo] = []
    private var query = ""
    private var lastPage: PhotosPage?
    private var skippedPages = 0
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
        skippedPages = 0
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
            didLoad(loadedPage)
        case .failure(let error):
            state.send(photos.isEmpty ? .failed(.firstPage(error)) : .nextPageFailed(.nextPage(error)))
        }
    }

    private func didLoad(_ loadedPage: PhotosPage) {
        lastPage = loadedPage
        let hasNewPhotos = appendNewPhotos(loadedPage.photos)
        if hasNewPhotos || !loadedPage.hasNextPage {
            skippedPages = 0
            state.send(photos.isEmpty ? .empty(query: query) : .loaded(savedReason: loadedPage.savedReason))
        } else if skippedPages < Self.maxSkippedPages {
            skippedPages += 1
            load(page: loadedPage.page + 1)
        } else {
            skippedPages = 0
            state.send(.canLoadMore)
        }
    }

    /// Results can shift between requests, so a later page may repeat photos from an earlier one.
    /// - Returns: `true` if at least one photo was new.
    private func appendNewPhotos(_ newPhotos: [Photo]) -> Bool {
        var knownIDs = Set(photos.map(\.id))
        let added = newPhotos.filter { knownIDs.insert($0.id).inserted }
        photos += added
        return !added.isEmpty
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

    func retrySearch() {
        search(for: query)
    }

    func willDisplayPhoto(at index: Int) {
        // After a failure, only the user's tap loads again.
        guard index == photos.count - 1, case .loaded = state.value else { return }
        loadNextPage()
    }

    func loadNextPage() {
        guard loadTask == nil, let lastPage, lastPage.hasNextPage else { return }
        state.send(photos.isEmpty ? .loading : .loadingNextPage)
        load(page: lastPage.page + 1)
    }

    func didSelectPhoto(at index: Int) {
        guard photos.indices.contains(index) else { return }
        wireframe.showDetails(of: photos[index])
    }
}
