//
//  ScrollingMessageView.swift
//  PhotosList
//

import UIKit

/// A message that fills the screen and scrolls when large text does not fit.
final class ScrollingMessageView: UIScrollView {
    let messageView = MessageView()

    override init(frame: CGRect) {
        super.init(frame: frame)
        messageView.translatesAutoresizingMaskIntoConstraints = false
        addSubview(messageView)
        NSLayoutConstraint.activate([
            messageView.topAnchor.constraint(equalTo: contentLayoutGuide.topAnchor),
            messageView.bottomAnchor.constraint(equalTo: contentLayoutGuide.bottomAnchor),
            messageView.leadingAnchor.constraint(equalTo: contentLayoutGuide.leadingAnchor),
            messageView.trailingAnchor.constraint(equalTo: contentLayoutGuide.trailingAnchor),
            messageView.widthAnchor.constraint(equalTo: frameLayoutGuide.widthAnchor),
            messageView.heightAnchor.constraint(greaterThanOrEqualTo: frameLayoutGuide.heightAnchor)
        ])
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("Use init(frame:)")
    }
}
