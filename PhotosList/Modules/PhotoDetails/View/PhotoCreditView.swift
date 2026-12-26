//
//  PhotoCreditView.swift
//  PhotosList
//

import UIKit

/// Title, author, licence and original page of a photo. Scrolls when large text does not fit.
final class PhotoCreditView: UIScrollView {
    var onOpen: ((URL) -> Void)?

    private let titleLabel = UILabel()
    private let authorButton = PhotoCreditView.makeButton(symbol: "person", identifier: "author")
    private let licenseButton = PhotoCreditView.makeButton(symbol: "checkmark.seal", identifier: "licence")
    private let pageButton = PhotoCreditView.makeButton(symbol: "link", identifier: "original-page")
    private var urls: [UIButton: URL] = [:]

    override init(frame: CGRect) {
        super.init(frame: frame)
        setup()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("Use init(frame:)")
    }

    func show(_ model: PhotoDetailsModel) {
        titleLabel.text = model.title
        show(model.author, in: authorButton, name: Texts.author)
        show(model.license, in: licenseButton, name: Texts.license)
        show(.init(text: Texts.originalPage, url: model.pageURL), in: pageButton, name: nil)
        pageButton.isHidden = model.pageURL == nil
    }

    private func show(_ link: PhotoDetailsModel.Link, in button: UIButton, name: String?) {
        let isLink = link.url != nil
        button.configuration?.title = link.text
        button.configuration?.baseForegroundColor = isLink ? .link : .label
        button.isUserInteractionEnabled = isLink
        button.accessibilityLabel = [name, link.text].compactMap { $0 }.joined(separator: ": ")
        button.accessibilityTraits = isLink ? .link : .staticText
        button.accessibilityHint = isLink ? Texts.opensInBrowser : nil
        urls[button] = link.url
    }

    private func setup() {
        titleLabel.font = .preferredFont(forTextStyle: .headline)
        titleLabel.adjustsFontForContentSizeCategory = true
        titleLabel.numberOfLines = 0
        titleLabel.accessibilityTraits = .header
        titleLabel.accessibilityIdentifier = "title"

        for button in [authorButton, licenseButton, pageButton] {
            button.addAction(UIAction { [weak self, weak button] _ in
                guard let button, let url = self?.urls[button] else { return }
                self?.onOpen?(url)
            }, for: .touchUpInside)
        }

        let stack = UIStackView(arrangedSubviews: [titleLabel, authorButton, licenseButton, pageButton])
        stack.axis = .vertical
        stack.alignment = .leading
        stack.translatesAutoresizingMaskIntoConstraints = false
        addSubview(stack)
        // As tall as its content, unless the screen gives it less.
        let height = frameLayoutGuide.heightAnchor.constraint(equalTo: contentLayoutGuide.heightAnchor)
        height.priority = .defaultLow
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: contentLayoutGuide.topAnchor, constant: 12),
            contentLayoutGuide.bottomAnchor.constraint(equalTo: stack.bottomAnchor, constant: 8),
            stack.leadingAnchor.constraint(equalTo: contentLayoutGuide.leadingAnchor, constant: 20),
            contentLayoutGuide.trailingAnchor.constraint(equalTo: stack.trailingAnchor, constant: 20),
            contentLayoutGuide.widthAnchor.constraint(equalTo: frameLayoutGuide.widthAnchor),
            height
        ])
    }

    private static func makeButton(symbol: String, identifier: String) -> UIButton {
        var configuration = UIButton.Configuration.plain()
        configuration.image = UIImage(systemName: symbol)
        configuration.imagePadding = 8
        configuration.contentInsets = NSDirectionalEdgeInsets(top: 10, leading: 0, bottom: 10, trailing: 0)
        configuration.titleLineBreakMode = .byWordWrapping
        configuration.preferredSymbolConfigurationForImage = UIImage.SymbolConfiguration(textStyle: .subheadline)
        configuration.titleTextAttributesTransformer = UIConfigurationTextAttributesTransformer { attributes in
            var attributes = attributes
            attributes.font = UIFont.preferredFont(forTextStyle: .subheadline)
            return attributes
        }
        let button = UIButton(configuration: configuration)
        button.contentHorizontalAlignment = .leading
        button.accessibilityIdentifier = identifier
        button.heightAnchor.constraint(greaterThanOrEqualToConstant: 44).isActive = true
        return button
    }
}
