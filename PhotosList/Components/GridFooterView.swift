//
//  GridFooterView.swift
//  PhotosList
//

import UIKit

/// The end of a grid: a spinner, or a message with a button.
final class GridFooterView: UICollectionReusableView {
    static let identifier = "GridFooterView"

    var onButtonTap: (() -> Void)? {
        get { messageView.onButtonTap }
        set { messageView.onButtonTap = newValue }
    }

    private let spinner = UIActivityIndicatorView(style: .medium)
    private let messageView = MessageView()

    override init(frame: CGRect) {
        super.init(frame: frame)
        let stack = UIStackView(arrangedSubviews: [spinner, messageView])
        stack.axis = .vertical
        stack.translatesAutoresizingMaskIntoConstraints = false
        addSubview(stack)
        // The layout asks for the height after a first guess, so the bottom gives way until then.
        let bottom = bottomAnchor.constraint(equalTo: stack.bottomAnchor)
        bottom.priority = .defaultHigh
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: topAnchor),
            stack.leadingAnchor.constraint(equalTo: leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: trailingAnchor),
            bottom,
            spinner.heightAnchor.constraint(equalToConstant: 60)
        ])
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("Use init(frame:)")
    }

    func show(_ footer: PhotoGrid.Footer) {
        spinner.stopAnimating()
        switch footer {
        case .hidden:
            messageView.isHidden = true
        case .loading:
            messageView.isHidden = true
            spinner.startAnimating()
        case .message(let content):
            messageView.isHidden = false
            messageView.show(content)
        }
    }
}
