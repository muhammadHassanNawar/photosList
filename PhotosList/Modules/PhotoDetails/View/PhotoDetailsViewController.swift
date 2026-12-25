//
//  PhotoDetailsViewController.swift
//  PhotosList
//
//  Created by Mohamed Hassan Nawar on 18/05/2022.
//

import SDWebImage
import UIKit

final class PhotoDetailsViewController: UIViewController {
    // MARK: - Outlets & Properties
    @IBOutlet private weak var photoImageView: UIImageView!
    @IBOutlet private weak var captionLabel: UILabel!
    @IBOutlet private weak var closeButton: UIButton!

    private let viewModel: PhotoDetailsViewModelProtocol

    // MARK: - Lifecycle
    init(viewModel: PhotoDetailsViewModelProtocol) {
        self.viewModel = viewModel
        super.init(nibName: String(describing: Self.self), bundle: Bundle(for: Self.self))
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("Use init(viewModel:)")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        closeButton.accessibilityLabel = NSLocalizedString("Close", comment: "Close photo details")
        captionLabel.text = viewModel.caption
        loadPhoto()
    }

    private func loadPhoto() {
        photoImageView.sd_imageIndicator = SDWebImageActivityIndicator.large
        photoImageView.sd_setImage(with: viewModel.imageURL) { [weak self] _, error, _, _ in
            guard error != nil else { return }
            self?.captionLabel.text = NSLocalizedString("This photo could not be loaded.", comment: "Image error")
        }
    }

    // MARK: - Actions
    @IBAction private func didTapClose(_ sender: UIButton) {
        viewModel.didPressDismiss()
    }
}
