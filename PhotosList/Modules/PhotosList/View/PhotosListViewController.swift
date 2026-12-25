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

    private let messageLabel = UILabel()
    private let nextPageIndicator = UIActivityIndicatorView(style: .medium)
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

        nextPageIndicator.frame.size.height = 60
        photosTableView.tableFooterView = nextPageIndicator

        messageLabel.font = .preferredFont(forTextStyle: .body)
        messageLabel.adjustsFontForContentSizeCategory = true
        messageLabel.textColor = .secondaryLabel
        messageLabel.textAlignment = .center
        messageLabel.numberOfLines = 0
        photosTableView.backgroundView = messageLabel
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

        switch state {
        case .idle:
            showPhotos(message: NSLocalizedString("Search for something to see photos of it.", comment: "First launch"))
        case .loading:
            showPhotos()
        case .loaded(let isOffline):
            showPhotos(isOffline: isOffline)
        case .empty(let query):
            let format = NSLocalizedString("No photos found for “%@”.", comment: "No results, with the search text")
            showPhotos(message: String(format: format, query))
        case .failed(let message):
            showPhotos(message: message)
        case .loadingNextPage:
            break
        case .nextPageFailed(let message):
            // No reload here: it would display the last row again and retry in a loop.
            showMessageAlert(message)
        }
    }

    private func showPhotos(message: String? = nil, isOffline: Bool = false) {
        messageLabel.text = message
        navigationItem.prompt = isOffline
            ? NSLocalizedString("Offline: showing saved results", comment: "Offline notice")
            : nil
        photosTableView.reloadData()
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
