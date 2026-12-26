//
//  FavoritesViewController.swift
//  PhotosList
//

import Combine
import UIKit

final class FavoritesViewController: UIViewController {
    private let viewModel: FavoritesViewModelProtocol
    private let collectionView = UICollectionView(frame: .zero, collectionViewLayout: UICollectionViewFlowLayout())
    private let messageView = ScrollingMessageView()
    private lazy var grid = PhotoGrid(collectionView: collectionView)
    private var cancellables = Set<AnyCancellable>()

    init(viewModel: FavoritesViewModelProtocol) {
        self.viewModel = viewModel
        super.init(nibName: nil, bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("Use init(viewModel:)")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        title = Texts.favorites
        view.backgroundColor = .systemBackground
        messageView.messageView.show(.init(title: Texts.noFavorites, text: Texts.noFavoritesHint))
        messageView.isHidden = true
        for subview in [collectionView, messageView] {
            subview.frame = view.bounds
            subview.autoresizingMask = [.flexibleWidth, .flexibleHeight]
            view.addSubview(subview)
        }
        grid.onSelect = { [weak self] in self?.viewModel.didSelectPhoto(at: $0) }
        viewModel.cellModelsPublisher
            .compactMap { $0 }
            .sink { [weak self] models in
                self?.grid.show(models)
                self?.messageView.isHidden = !models.isEmpty
            }
            .store(in: &cancellables)
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        // A photo may have been removed on its own screen.
        viewModel.load()
    }
}
