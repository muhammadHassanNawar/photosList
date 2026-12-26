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
    case empty(text: String)
    case failed(ErrorMessage)
    /// The photos already on screen are kept.
    case nextPageFailed(ErrorMessage)
}

@MainActor
protocol PhotosListWireframeProtocol {
    func showDetails(of photos: [Photo], at index: Int)
    func showFavorites()
}

@MainActor
protocol PhotosListViewModelProtocol: AnyObject {
    var statePublisher: AnyPublisher<PhotosListState, Never> { get }
    var recentSearchesPublisher: AnyPublisher<[PhotoSearch], Never> { get }
    /// Messages that need no answer, such as damaged saved data.
    var noticePublisher: AnyPublisher<String, Never> { get }
    var cellModels: [PhotoCellModel] { get }
    var filters: PhotoFilters { get }
    func start()
    func search(for text: String)
    func repeatSearch(_ search: PhotoSearch)
    func apply(_ filters: PhotoFilters)
    func cancelSearch()
    func retrySearch()
    func willDisplayPhoto(at index: Int)
    func loadNextPage()
    func didSelectPhoto(at index: Int)
    func showFavorites()
    func deleteRecentSearch(_ search: PhotoSearch)
    func deleteAllRecentSearches()
}

@MainActor
final class PhotosListViewModel {
    struct Dependencies {
        let interactor: PhotosListInteractorProtocol
        let wireframe: PhotosListWireframeProtocol
        let recentSearches: RecentSearchesStoring
        let connectivity: ConnectivityMonitoring
        let tracker: EventTracking
        /// Checked once at launch.
        let savedData: [DamageReporting]
    }

    /// How many pages without new photos are skipped before asking the user.
    private static let maxSkippedPages = 3

    private let dependencies: Dependencies
    // Subjects rather than `@Published`, which emits before the new value is stored.
    private let state = CurrentValueSubject<PhotosListState, Never>(.idle)
    private let recentSearches = CurrentValueSubject<[PhotoSearch], Never>([])
    private let notices = PassthroughSubject<String, Never>()
    private var photos: [Photo] = []
    private var currentSearch: PhotoSearch?
    private var lastPage: PhotosPage?
    private var skippedPages = 0
    private var connectivityTask: Task<Void, Never>?
    private(set) var filters = PhotoFilters()
    /// The request in progress. Readable so that tests can wait for it.
    private(set) var loadTask: Task<Void, Never>?
    /// The last change to the recent searches. Readable so that tests can wait for it.
    private(set) var recentSearchesTask: Task<Void, Never>?

    init(dependencies: Dependencies) {
        self.dependencies = dependencies
    }

    deinit {
        loadTask?.cancel()
        connectivityTask?.cancel()
    }

    // MARK: - Loading
    private func start(_ search: PhotoSearch) {
        reset()
        currentSearch = search
        filters = search.filters
        state.send(.loading)
        load(search, page: 1)
        dependencies.tracker.track(.searched(hasFilters: search.filters.isActive))
        changeRecentSearches { await $0.add(search) }
    }

    private func reset() {
        loadTask?.cancel()
        loadTask = nil
        lastPage = nil
        skippedPages = 0
        photos = []
        currentSearch = nil
    }

    private func load(_ search: PhotoSearch, page: Int) {
        loadTask = Task { [weak self, interactor = dependencies.interactor] in
            let result: Result<PhotosPage, Error>
            do {
                result = .success(try await interactor.loadPhotos(for: search, page: page))
            } catch {
                result = .failure(error)
            }
            // A newer search or a cancel makes this answer out of date.
            guard !Task.isCancelled else { return }
            self?.didLoad(result)
        }
    }

    private func didLoad(_ result: Result<PhotosPage, Error>) {
        loadTask = nil
        switch result {
        case .success(let page):
            didLoad(page)
        case .failure(let error):
            dependencies.tracker.track(.failed(error))
            state.send(photos.isEmpty ? .failed(.firstPage(error)) : .nextPageFailed(.nextPage(error)))
        }
    }

    private func didLoad(_ page: PhotosPage) {
        guard let currentSearch else { return }
        lastPage = page
        let newPhotos = photosNotShown(in: page.photos)
        photos += newPhotos
        if !newPhotos.isEmpty || !page.hasNextPage {
            skippedPages = 0
            state.send(photos.isEmpty ? .empty(text: currentSearch.text) : .loaded(savedReason: page.savedReason))
        } else if skippedPages < Self.maxSkippedPages {
            skippedPages += 1
            load(currentSearch, page: page.page + 1)
        } else {
            skippedPages = 0
            state.send(.canLoadMore)
        }
    }

    /// Results can shift between requests, so a later page may repeat photos from an earlier one.
    private func photosNotShown(in newPhotos: [Photo]) -> [Photo] {
        var knownIDs = Set(photos.map(\.id))
        return newPhotos.filter { knownIDs.insert($0.id).inserted }
    }

    // MARK: - Connection
    private func refreshWhenOnline() {
        connectivityTask = Task { [weak self, updates = dependencies.connectivity.statusUpdates()] in
            for await isOnline in updates where isOnline {
                self?.refreshSavedPhotos()
            }
        }
    }

    /// Replaces saved photos with new ones. Those that are not in the first page stay after it,
    /// so the list does not get shorter under the user's finger.
    private func refreshSavedPhotos() {
        guard case .loaded(savedReason: .some) = state.value, loadTask == nil, let search = currentSearch else { return }
        loadTask = Task { [weak self, interactor = dependencies.interactor] in
            let page = try? await interactor.loadPhotos(for: search, page: 1)
            guard !Task.isCancelled, let self else { return }
            loadTask = nil
            guard let page, page.savedReason == nil, !page.photos.isEmpty else { return }
            let saved = photos
            photos = page.photos
            photos += photosNotShown(in: saved)
            lastPage = page
            state.send(.loaded(savedReason: nil))
        }
    }

    // MARK: - Recent searches
    private func changeRecentSearches(_ change: @escaping @Sendable (RecentSearchesStoring) async -> Void) {
        recentSearchesTask = Task { [previous = recentSearchesTask, store = dependencies.recentSearches, recentSearches] in
            await previous?.value
            await change(store)
            recentSearches.send(await store.searches())
        }
    }

    private func reportDamagedData() async {
        var isDamaged = false
        for data in dependencies.savedData where await data.wasDamaged() {
            isDamaged = true
        }
        guard isDamaged else { return }
        dependencies.tracker.track(.foundDamagedData)
        notices.send(Texts.damagedData)
    }
}

// MARK: - PhotosListViewModelProtocol
extension PhotosListViewModel: PhotosListViewModelProtocol {
    var statePublisher: AnyPublisher<PhotosListState, Never> { state.eraseToAnyPublisher() }
    var recentSearchesPublisher: AnyPublisher<[PhotoSearch], Never> { recentSearches.eraseToAnyPublisher() }
    var noticePublisher: AnyPublisher<String, Never> { notices.eraseToAnyPublisher() }
    var cellModels: [PhotoCellModel] { photos.map { PhotoCellModel(photo: $0) } }

    func start() {
        refreshWhenOnline()
        changeRecentSearches { _ in }
        Task { await reportDamagedData() }
    }

    func search(for text: String) {
        let text = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }
        start(PhotoSearch(text: text, filters: filters))
    }

    func repeatSearch(_ search: PhotoSearch) {
        start(search)
    }

    func apply(_ filters: PhotoFilters) {
        guard filters != self.filters else { return }
        self.filters = filters
        guard let currentSearch else { return }
        start(PhotoSearch(text: currentSearch.text, filters: filters))
    }

    func cancelSearch() {
        reset()
        state.send(.idle)
    }

    func retrySearch() {
        guard let currentSearch else { return }
        start(currentSearch)
    }

    func willDisplayPhoto(at index: Int) {
        // After a failure, only the user's tap loads again.
        guard index == photos.count - 1, case .loaded = state.value else { return }
        loadNextPage()
    }

    func loadNextPage() {
        guard loadTask == nil, let currentSearch, let lastPage, lastPage.hasNextPage else { return }
        state.send(photos.isEmpty ? .loading : .loadingNextPage)
        load(currentSearch, page: lastPage.page + 1)
    }

    func didSelectPhoto(at index: Int) {
        guard photos.indices.contains(index) else { return }
        dependencies.tracker.track(.openedPhoto)
        dependencies.wireframe.showDetails(of: photos, at: index)
    }

    func showFavorites() {
        dependencies.wireframe.showFavorites()
    }

    func deleteRecentSearch(_ search: PhotoSearch) {
        changeRecentSearches { await $0.remove(search) }
    }

    func deleteAllRecentSearches() {
        changeRecentSearches { await $0.removeAll() }
    }
}
