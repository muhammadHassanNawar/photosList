//
//  PhotosListViewController.swift
//  PhotosList
//
//  Created by Mohamed Hassan Nawar on 17/05/2022.
//

import Combine
import UIKit

final class PhotosListViewController: UIViewController {
    // MARK: - Outlets & Properties
    @IBOutlet private weak var loadingView: UIActivityIndicatorView!
    @IBOutlet private weak var searchBar: UISearchBar!
    @IBOutlet private weak var noticeView: UIView!
    @IBOutlet private weak var noticeLabel: UILabel!
    @IBOutlet private weak var collectionView: UICollectionView!

    private let messageView = ScrollingMessageView()
    private let recentSearchesView = RecentSearchesView()
    private lazy var grid = PhotoGrid(collectionView: collectionView)
    private lazy var filterButton = UIBarButtonItem()
    private let viewModel: PhotosListViewModelProtocol
    private var state = PhotosListState.idle
    private var recentSearches: [PhotoSearch] = []
    private var cancellables = Set<AnyCancellable>()

    // MARK: - Lifecycle
    init(viewModel: PhotosListViewModelProtocol) {
        self.viewModel = viewModel
        super.init(nibName: "PhotosListViewController", bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("Use init(viewModel:)")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        title = Texts.searchTitle
        setupNavigationBar()
        setupSearchBar()
        setupGrid()
        setupOverlays()
        bindViewModel()
        viewModel.start()
    }

    // MARK: - Setup
    private func setupNavigationBar() {
        navigationItem.backButtonDisplayMode = .minimal
        let favorites = UIBarButtonItem(image: UIImage(systemName: "heart"), primaryAction: UIAction { [weak self] _ in
            self?.viewModel.showFavorites()
        })
        favorites.accessibilityLabel = Texts.favorites
        favorites.accessibilityIdentifier = "favorites"
        filterButton.accessibilityLabel = Texts.filters
        filterButton.accessibilityIdentifier = "filters"
        navigationItem.rightBarButtonItems = [filterButton, favorites]
        updateFilterButton()
    }

    private func setupSearchBar() {
        searchBar.delegate = self
        searchBar.placeholder = Texts.searchPlaceholder
        searchBar.returnKeyType = .search
        searchBar.autocapitalizationType = .none
    }

    private func setupGrid() {
        collectionView.keyboardDismissMode = .onDrag
        grid.onSelect = { [weak self] in self?.viewModel.didSelectPhoto(at: $0) }
        grid.onDisplay = { [weak self] in self?.viewModel.willDisplayPhoto(at: $0) }
        grid.onFooterButtonTap = { [weak self] in self?.viewModel.loadNextPage() }
    }

    private func setupOverlays() {
        messageView.messageView.onButtonTap = { [weak self] in self?.viewModel.retrySearch() }
        messageView.keyboardDismissMode = .onDrag
        recentSearchesView.onSelect = { [weak self] search in
            self?.searchBar.text = search.text
            self?.searchBar.resignFirstResponder()
            self?.viewModel.repeatSearch(search)
            self?.grid.scrollToTop()
        }
        recentSearchesView.onDelete = { [weak self] in self?.viewModel.deleteRecentSearch($0) }
        recentSearchesView.onDeleteAll = { [weak self] in self?.viewModel.deleteAllRecentSearches() }

        for overlay in [messageView, recentSearchesView] {
            overlay.backgroundColor = .systemBackground
            overlay.translatesAutoresizingMaskIntoConstraints = false
            view.insertSubview(overlay, belowSubview: loadingView)
            NSLayoutConstraint.activate([
                overlay.topAnchor.constraint(equalTo: collectionView.topAnchor),
                overlay.bottomAnchor.constraint(equalTo: collectionView.bottomAnchor),
                overlay.leadingAnchor.constraint(equalTo: collectionView.leadingAnchor),
                overlay.trailingAnchor.constraint(equalTo: collectionView.trailingAnchor)
            ])
        }
    }

    // MARK: - Binding
    private func bindViewModel() {
        viewModel.statePublisher
            .sink { [weak self] in self?.render($0) }
            .store(in: &cancellables)
        viewModel.recentSearchesPublisher
            .sink { [weak self] in self?.show($0) }
            .store(in: &cancellables)
        viewModel.noticePublisher
            .sink { [weak self] in self?.showAlert($0) }
            .store(in: &cancellables)
    }

    private func render(_ state: PhotosListState) {
        self.state = state
        state == .loading ? loadingView.startAnimating() : loadingView.stopAnimating()
        updateFilterButton()
        grid.footer = footer(for: state)
        showMessage(for: state)
        showNotice(for: state)
        updateRecentSearches()

        switch state {
        case .idle, .loading, .loaded, .empty, .failed:
            grid.show(viewModel.cellModels)
        case .loadingNextPage, .canLoadMore, .nextPageFailed:
            break
        }
    }

    private func footer(for state: PhotosListState) -> PhotoGrid.Footer {
        switch state {
        case .loadingNextPage: return .loading
        case .canLoadMore: return .message(.init(buttonTitle: Texts.loadMore))
        case .nextPageFailed(let error):
            return .message(.init(title: error.title, text: error.nextStep, buttonTitle: Texts.tryAgain))
        case .idle, .loading, .loaded, .empty, .failed: return .hidden
        }
    }

    private func showMessage(for state: PhotosListState) {
        let content: MessageView.Content?
        switch state {
        case .idle: content = .init(text: Texts.firstLaunch)
        case .empty(let text): content = .init(title: Texts.noResults(for: text), text: Texts.noResultsHint)
        case .failed(let error):
            content = .init(title: error.title, text: error.nextStep, buttonTitle: Texts.tryAgain)
        case .loading, .loaded, .loadingNextPage, .canLoadMore, .nextPageFailed: content = nil
        }
        messageView.isHidden = content == nil
        messageView.messageView.show(content ?? .init())
    }

    private func showNotice(for state: PhotosListState) {
        switch state {
        case .loaded(let reason?):
            noticeLabel.text = Texts.savedNotice(reason)
            noticeView.isHidden = false
        case .idle, .loading, .loaded(nil), .empty, .failed:
            noticeView.isHidden = true
        case .loadingNextPage, .canLoadMore, .nextPageFailed:
            break
        }
    }

    private func show(_ searches: [PhotoSearch]) {
        recentSearches = searches
        recentSearchesView.show(searches)
        updateRecentSearches()
    }

    private func updateRecentSearches() {
        recentSearchesView.isHidden = state != .idle || recentSearches.isEmpty
    }

    private func updateFilterButton() {
        let isActive = viewModel.filters.isActive
        let name = "line.3.horizontal.decrease.circle" + (isActive ? ".fill" : "")
        filterButton.image = UIImage(systemName: name)
        filterButton.accessibilityValue = viewModel.filters.summary
        filterButton.menu = FilterMenu.make(for: viewModel.filters) { [weak self] filters in
            self?.viewModel.apply(filters)
            self?.updateFilterButton()
            self?.grid.scrollToTop()
        }
    }

    private func showAlert(_ message: String) {
        let alert = UIAlertController(title: nil, message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: Texts.dismissAlert, style: .default))
        present(alert, animated: true)
    }
}

// MARK: - UISearchBarDelegate
extension PhotosListViewController: UISearchBarDelegate {
    func searchBarTextDidBeginEditing(_ searchBar: UISearchBar) {
        searchBar.setShowsCancelButton(true, animated: true)
    }

    func searchBarTextDidEndEditing(_ searchBar: UISearchBar) {
        searchBar.setShowsCancelButton(false, animated: true)
    }

    func searchBarSearchButtonClicked(_ searchBar: UISearchBar) {
        searchBar.resignFirstResponder()
        viewModel.search(for: searchBar.text ?? "")
        grid.scrollToTop()
    }

    func searchBarCancelButtonClicked(_ searchBar: UISearchBar) {
        searchBar.text = nil
        searchBar.resignFirstResponder()
        viewModel.cancelSearch()
    }
}
