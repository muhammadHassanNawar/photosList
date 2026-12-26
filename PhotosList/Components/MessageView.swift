//
//  MessageView.swift
//  PhotosList
//

import UIKit

/// A centred title and text, with a button when there is something to do about it.
final class MessageView: UIView {
    struct Content: Equatable {
        var title: String?
        var text: String?
        var buttonTitle: String?
    }

    var onButtonTap: (() -> Void)?

    private let titleLabel = MessageView.makeLabel(style: .headline, color: .label)
    private let textLabel = MessageView.makeLabel(style: .body, color: .secondaryLabel)
    private let button = UIButton(configuration: .bordered())

    override init(frame: CGRect) {
        super.init(frame: frame)
        setup()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("Use init(frame:)")
    }

    func show(_ content: Content) {
        titleLabel.text = content.title
        titleLabel.isHidden = content.title == nil
        textLabel.text = content.text
        textLabel.isHidden = content.text == nil
        button.configuration?.title = content.buttonTitle
        button.isHidden = content.buttonTitle == nil
    }

    private func setup() {
        titleLabel.accessibilityTraits = .header
        button.configuration?.titleAlignment = .center
        button.addAction(UIAction { [weak self] _ in self?.onButtonTap?() }, for: .touchUpInside)

        let stack = UIStackView(arrangedSubviews: [titleLabel, textLabel, button])
        stack.axis = .vertical
        stack.alignment = .center
        stack.spacing = 12
        stack.translatesAutoresizingMaskIntoConstraints = false
        addSubview(stack)
        // The bottom gives way while the view still has no size.
        let bottom = layoutMarginsGuide.bottomAnchor.constraint(greaterThanOrEqualTo: stack.bottomAnchor, constant: 12)
        bottom.priority = .defaultHigh
        NSLayoutConstraint.activate([
            stack.centerYAnchor.constraint(equalTo: centerYAnchor),
            stack.topAnchor.constraint(greaterThanOrEqualTo: layoutMarginsGuide.topAnchor, constant: 12),
            stack.centerXAnchor.constraint(equalTo: centerXAnchor),
            stack.leadingAnchor.constraint(greaterThanOrEqualTo: layoutMarginsGuide.leadingAnchor, constant: 8),
            layoutMarginsGuide.trailingAnchor.constraint(greaterThanOrEqualTo: stack.trailingAnchor, constant: 8),
            button.heightAnchor.constraint(greaterThanOrEqualToConstant: 44),
            stack.widthAnchor.constraint(lessThanOrEqualToConstant: 520),
            bottom
        ])
    }

    private static func makeLabel(style: UIFont.TextStyle, color: UIColor) -> UILabel {
        let label = UILabel()
        label.font = .preferredFont(forTextStyle: style)
        label.adjustsFontForContentSizeCategory = true
        label.textColor = color
        label.textAlignment = .center
        label.numberOfLines = 0
        return label
    }
}
