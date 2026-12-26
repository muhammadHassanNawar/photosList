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
    @IBOutlet private weak var photosTableView: UITableView!

    private let messageView = MessageView()
    private let nextPageIndicator = UIActivityIndicatorView(style: .medium)
    private let nextPageMessageView = MessageView()
    private let viewModel: PhotosListViewModelProtocol
    private var cancellables = Set<AnyCancellable>()

    // MARK: - Lifecycle
    init(viewModel: PhotosListViewModelProtocol) {
        self.viewModel = viewModel
        super.init(nibName: String(describing: Self.self), bundle: Bundle(for: Self.self))
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("Use init(viewModel:)")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        title = NSLocalizedString("Photos Search", comment: "Search screen title")
        setupSearchBar()
        setupTableView()
        bindViewModel()
    }

    // MARK: - Setup
    private func setupSearchBar() {
        searchBar.delegate = self
        searchBar.placeholder = NSLocalizedString("Search photos", comment: "Search field placeholder")
        searchBar.searchBarStyle = .minimal
        searchBar.returnKeyType = .search
        searchBar.autocapitalizationType = .none
    }

    private func setupTableView() {
        photosTableView.dataSource = self
        photosTableView.delegate = self
        photosTableView.keyboardDismissMode = .onDrag
        photosTableView.separatorStyle = .none
        photosTableView.register(PhotoCell.self)

        messageView.onButtonTap = { [weak self] in self?.viewModel.retrySearch() }
        photosTableView.backgroundView = messageView
        nextPageMessageView.onButtonTap = { [weak self] in self?.viewModel.loadNextPage() }
    }

    // MARK: - Binding
    private func bindViewModel() {
        viewModel.statePublisher
            .sink { [weak self] in self?.render($0) }
            .store(in: &cancellables)
    }

    private func render(_ state: PhotosListState) {
        setAnimating(loadingView, state == .loading)
        setAnimating(nextPageIndicator, state == .loadingNextPage)
        showFooter(for: state)

        switch state {
        case .idle:
            showPhotos(message: .init(text: Text.firstLaunch))
        case .loading:
            showPhotos()
        case .loaded(let savedReason):
            showPhotos(savedReason: savedReason)
        case .empty(let query):
            showPhotos(message: .init(text: Text.noResults(for: query)))
        case .failed(let error):
            showPhotos(message: .init(title: error.title, text: error.nextStep, buttonTitle: Text.tryAgain))
        case .loadingNextPage, .canLoadMore, .nextPageFailed:
            break
        }
    }

    private func showPhotos(message: MessageView.Content = .init(), savedReason: SavedReason? = nil) {
        messageView.show(message)
        navigationItem.prompt = savedReason.map(Text.savedNotice)
        photosTableView.reloadData()
    }

    private func showFooter(for state: PhotosListState) {
        switch state {
        case .loadingNextPage:
            setFooter(nextPageIndicator, height: 60)
        case .canLoadMore:
            showFooterMessage(.init(buttonTitle: Text.loadMore))
        case .nextPageFailed(let error):
            showFooterMessage(.init(title: error.title, text: error.nextStep, buttonTitle: Text.tryAgain))
        case .idle, .loading, .loaded, .empty, .failed:
            photosTableView.tableFooterView = nil
        }
    }

    private func showFooterMessage(_ content: MessageView.Content) {
        nextPageMessageView.show(content)
        let size = nextPageMessageView.systemLayoutSizeFitting(
            CGSize(width: photosTableView.bounds.width, height: UIView.layoutFittingCompressedSize.height),
            withHorizontalFittingPriority: .required,
            verticalFittingPriority: .fittingSizeLevel
        )
        setFooter(nextPageMessageView, height: size.height)
    }

    /// The table reads a footer's height only when the footer is set.
    private func setFooter(_ view: UIView, height: CGFloat) {
        view.frame.size = CGSize(width: photosTableView.bounds.width, height: height)
        photosTableView.tableFooterView = view
    }

    private func setAnimating(_ indicator: UIActivityIndicatorView, _ isAnimating: Bool) {
        isAnimating ? indicator.startAnimating() : indicator.stopAnimating()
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
        scrollToTop()
    }

    func searchBarCancelButtonClicked(_ searchBar: UISearchBar) {
        searchBar.text = nil
        searchBar.resignFirstResponder()
        viewModel.cancelSearch()
    }

    private func scrollToTop() {
        photosTableView.setContentOffset(CGPoint(x: 0, y: -photosTableView.adjustedContentInset.top), animated: false)
    }
}

// MARK: - UITableViewDataSource & UITableViewDelegate
extension PhotosListViewController: UITableViewDataSource, UITableViewDelegate {
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        viewModel.numberOfPhotos
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell: PhotoCell = tableView.dequeueReusableCell(for: indexPath)
        if let model = viewModel.cellModel(at: indexPath.row) {
            cell.configure(with: model)
        }
        return cell
    }

    func tableView(_ tableView: UITableView, willDisplay cell: UITableViewCell, forRowAt indexPath: IndexPath) {
        viewModel.willDisplayPhoto(at: indexPath.row)
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        viewModel.didSelectPhoto(at: indexPath.row)
    }
}

// MARK: - Texts
private enum Text {
    static let firstLaunch = NSLocalizedString("Search for something to see photos of it.", comment: "First launch")
    static let tryAgain = NSLocalizedString("Try again", comment: "Button after a failure")
    static let loadMore = NSLocalizedString("Load more", comment: "Button at the end of the list")

    static func noResults(for query: String) -> String {
        let format = NSLocalizedString("No photos found for “%@”.", comment: "No results, with the search text")
        return String(format: format, query)
    }

    static func savedNotice(_ reason: SavedReason) -> String {
        switch reason {
        case .offline: return NSLocalizedString("Offline: showing saved photos", comment: "Saved photos notice")
        case .timedOut: return NSLocalizedString("Slow connection: showing saved photos", comment: "Saved photos notice")
        case .unreachable, .serverProblem:
            return NSLocalizedString("Service unavailable: showing saved photos", comment: "Saved photos notice")
        case .rateLimited:
            return NSLocalizedString("Search limit reached: showing saved photos", comment: "Saved photos notice")
        }
    }
}
