//
//  PhotoDetailsViewController.swift
//  PhotosList
//
//  Created by Mohamed Hassan Nawar on 18/05/2022.
//

import Combine
import UIKit

/// Shows one photo at a time with its credit. Swiping moves to the next one.
final class PhotoDetailsViewController: UIViewController {
    private let viewModel: PhotoDetailsViewModelProtocol
    private let pager = UIPageViewController(transitionStyle: .scroll, navigationOrientation: .horizontal,
                                             options: [.interPageSpacing: 20])
    private let creditView = PhotoCreditView()
    private var cancellables = Set<AnyCancellable>()

    private lazy var favoriteButton = makeButton(symbol: "heart", label: Texts.addFavorite, identifier: "favorite") {
        $0.toggleFavorite()
    }
    private lazy var shareButton = makeButton(symbol: "square.and.arrow.up", label: Texts.share, identifier: "share") {
        $0.share()
    }
    private lazy var saveButton = makeButton(symbol: "square.and.arrow.down", label: Texts.saveToPhotos,
                                             identifier: "save") {
        $0.save()
    }

    // MARK: - Lifecycle
    init(viewModel: PhotoDetailsViewModelProtocol) {
        self.viewModel = viewModel
        super.init(nibName: nil, bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("Use init(viewModel:)")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground
        setupNavigationBar()
        setupViews()
        bindViewModel()
    }

    // MARK: - Setup
    private func setupNavigationBar() {
        navigationItem.leftBarButtonItem = makeButton(symbol: "xmark", label: Texts.close, identifier: "close") {
            $0.dismiss()
        }
        navigationItem.rightBarButtonItems = [shareButton, saveButton, favoriteButton]
    }

    private func makeButton(symbol: String, label: String, identifier: String,
                            action: @escaping @MainActor (PhotoDetailsViewModelProtocol) -> Void) -> UIBarButtonItem {
        let button = UIBarButtonItem(image: UIImage(systemName: symbol), primaryAction: UIAction { [weak self] _ in
            guard let self else { return }
            action(viewModel)
        })
        button.accessibilityLabel = label
        button.accessibilityIdentifier = identifier
        return button
    }

    private func setupViews() {
        pager.dataSource = self
        pager.delegate = self
        pager.setViewControllers([makePicture(at: viewModel.currentIndex)], direction: .forward, animated: false)
        addChild(pager)
        creditView.onOpen = { [weak self] in self?.viewModel.open($0) }
        guard let pagerView = pager.view else { return }
        for subview in [pagerView, creditView] {
            subview.translatesAutoresizingMaskIntoConstraints = false
            view.addSubview(subview)
        }
        let safeArea = view.safeAreaLayoutGuide
        NSLayoutConstraint.activate([
            pagerView.topAnchor.constraint(equalTo: safeArea.topAnchor),
            pagerView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            pagerView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            creditView.topAnchor.constraint(equalTo: pagerView.bottomAnchor),
            creditView.leadingAnchor.constraint(equalTo: safeArea.leadingAnchor),
            creditView.trailingAnchor.constraint(equalTo: safeArea.trailingAnchor),
            creditView.bottomAnchor.constraint(equalTo: safeArea.bottomAnchor),
            // The photo always keeps at least half of the screen.
            creditView.heightAnchor.constraint(lessThanOrEqualTo: safeArea.heightAnchor, multiplier: 0.5)
        ])
        pager.didMove(toParent: self)
    }

    private func makePicture(at index: Int) -> UIViewController {
        ZoomablePictureViewController(index: index,
                                      title: viewModel.photoTitle(at: index),
                                      thumbnailURL: viewModel.thumbnailURL(at: index)) { [viewModel] in
            await viewModel.pictureURL(at: index)
        }
    }

    // MARK: - Binding
    private func bindViewModel() {
        viewModel.modelPublisher
            .sink { [weak self] in self?.render($0) }
            .store(in: &cancellables)
        viewModel.eventPublisher
            .sink { [weak self] in self?.handle($0) }
            .store(in: &cancellables)
    }

    private func render(_ model: PhotoDetailsModel) {
        creditView.show(model)
        favoriteButton.image = UIImage(systemName: model.isFavorite ? "heart.fill" : "heart")
        favoriteButton.accessibilityLabel = model.isFavorite ? Texts.removeFavorite : Texts.addFavorite
        shareButton.isEnabled = !model.isBusy
        saveButton.isEnabled = !model.isBusy
    }

    private func handle(_ event: PhotoDetailsEvent) {
        switch event {
        case .share(let file, let credit):
            let sheet = UIActivityViewController(activityItems: [file, credit], applicationActivities: nil)
            sheet.popoverPresentationController?.barButtonItem = shareButton
            present(sheet, animated: true)
        case .message(let text):
            showAlert(text)
        case .savingDenied:
            let openSettings = UIAlertAction(title: Texts.openSettings, style: .default) { [weak self] _ in
                guard let settings = URL(string: UIApplication.openSettingsURLString) else { return }
                self?.viewModel.open(settings)
            }
            showAlert(Texts.savingDenied, action: openSettings)
        }
    }

    private func showAlert(_ message: String, action: UIAlertAction? = nil) {
        let alert = UIAlertController(title: nil, message: message, preferredStyle: .alert)
        if let action { alert.addAction(action) }
        alert.addAction(UIAlertAction(title: Texts.dismissAlert, style: .cancel))
        present(alert, animated: true)
    }
}

// MARK: - UIPageViewControllerDataSource & UIPageViewControllerDelegate
extension PhotoDetailsViewController: UIPageViewControllerDataSource, UIPageViewControllerDelegate {
    func pageViewController(_ pageViewController: UIPageViewController,
                            viewControllerBefore viewController: UIViewController) -> UIViewController? {
        neighbor(of: viewController, offset: -1)
    }

    func pageViewController(_ pageViewController: UIPageViewController,
                            viewControllerAfter viewController: UIViewController) -> UIViewController? {
        neighbor(of: viewController, offset: 1)
    }

    func pageViewController(_ pageViewController: UIPageViewController, didFinishAnimating finished: Bool,
                            previousViewControllers: [UIViewController], transitionCompleted completed: Bool) {
        guard let picture = pager.viewControllers?.first as? ZoomablePictureViewController else { return }
        viewModel.didShowPhoto(at: picture.index)
    }

    private func neighbor(of viewController: UIViewController, offset: Int) -> UIViewController? {
        guard let picture = viewController as? ZoomablePictureViewController else { return nil }
        let index = picture.index + offset
        return (0..<viewModel.numberOfPhotos).contains(index) ? makePicture(at: index) : nil
    }
}
