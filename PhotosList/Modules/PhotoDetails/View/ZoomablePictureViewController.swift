//
//  ZoomablePictureViewController.swift
//  PhotosList
//

import SDWebImage
import UIKit

/// One photo that can be zoomed with a pinch or a double tap.
final class ZoomablePictureViewController: UIViewController {
    let index: Int

    private let scrollView = UIScrollView()
    private let pictureView = UIImageView()
    private let messageLabel = UILabel()
    private let photoTitle: String
    private let thumbnailURL: URL?
    private let pictureURL: () async -> URL

    init(index: Int, title: String, thumbnailURL: URL?, pictureURL: @escaping () async -> URL) {
        self.index = index
        photoTitle = title
        self.thumbnailURL = thumbnailURL
        self.pictureURL = pictureURL
        super.init(nibName: nil, bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("Use init(index:title:thumbnailURL:pictureURL:)")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        setupViews()
        Task { await loadPicture() }
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        guard scrollView.bounds.size != view.bounds.size || pictureView.frame.isEmpty else { return }
        // A new size, such as after a rotation, starts without zoom.
        scrollView.zoomScale = 1
        scrollView.frame = view.bounds
        pictureView.frame = scrollView.bounds
        scrollView.contentSize = scrollView.bounds.size
    }

    private func setupViews() {
        scrollView.delegate = self
        scrollView.maximumZoomScale = 4
        scrollView.showsVerticalScrollIndicator = false
        scrollView.showsHorizontalScrollIndicator = false
        scrollView.contentInsetAdjustmentBehavior = .never
        view.addSubview(scrollView)

        pictureView.contentMode = .scaleAspectFit
        pictureView.isAccessibilityElement = true
        pictureView.accessibilityTraits = .image
        pictureView.accessibilityLabel = photoTitle
        pictureView.accessibilityHint = Texts.zoomHint
        pictureView.accessibilityIdentifier = "picture"
        scrollView.addSubview(pictureView)

        messageLabel.text = Texts.pictureFailed
        messageLabel.font = .preferredFont(forTextStyle: .body)
        messageLabel.adjustsFontForContentSizeCategory = true
        messageLabel.numberOfLines = 0
        messageLabel.textAlignment = .center
        messageLabel.isHidden = true
        messageLabel.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(messageLabel)
        NSLayoutConstraint.activate([
            messageLabel.centerYAnchor.constraint(equalTo: view.centerYAnchor),
            messageLabel.leadingAnchor.constraint(equalTo: view.layoutMarginsGuide.leadingAnchor),
            messageLabel.trailingAnchor.constraint(equalTo: view.layoutMarginsGuide.trailingAnchor)
        ])

        let doubleTap = UITapGestureRecognizer(target: self, action: #selector(didDoubleTap))
        doubleTap.numberOfTapsRequired = 2
        scrollView.addGestureRecognizer(doubleTap)
    }

    private func loadPicture() async {
        pictureView.sd_imageIndicator = SDWebImageActivityIndicator.large
        let small = SDImageCache.shared.imageFromDiskCache(forKey: thumbnailURL?.absoluteString)
        // Large enough for a zoomed photo, and far from the size of an original of 50 megapixels.
        let context = PictureCache.context(pixelSize: CGSize(width: 2400, height: 2400))
        pictureView.sd_setImage(with: await pictureURL(), placeholderImage: small, options: .retryFailed,
                                context: context, progress: nil) { [weak self] _, error, _, _ in
            guard let self else { return }
            // A cancelled load is not a failure, and a small picture is better than a message.
            messageLabel.isHidden = error == nil || pictureView.image != nil
        }
    }

    @objc private func didDoubleTap(_ recognizer: UITapGestureRecognizer) {
        guard scrollView.zoomScale == 1 else { return scrollView.setZoomScale(1, animated: true) }
        let point = recognizer.location(in: pictureView)
        let size = CGSize(width: scrollView.bounds.width / 2.5, height: scrollView.bounds.height / 2.5)
        let origin = CGPoint(x: point.x - size.width / 2, y: point.y - size.height / 2)
        scrollView.zoom(to: CGRect(origin: origin, size: size), animated: true)
    }
}

// MARK: - UIScrollViewDelegate
extension ZoomablePictureViewController: UIScrollViewDelegate {
    func viewForZooming(in scrollView: UIScrollView) -> UIView? {
        pictureView
    }
}
