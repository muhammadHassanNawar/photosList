//
//  RecentSearchesView.swift
//  PhotosList
//

import UIKit

/// The last searches: tap one to repeat it, or delete one or all.
final class RecentSearchesView: UIView {
    var onSelect: ((PhotoSearch) -> Void)?
    var onDelete: ((PhotoSearch) -> Void)?
    var onDeleteAll: (() -> Void)?

    private let tableView = UITableView(frame: .zero, style: .plain)
    private var searches: [PhotoSearch] = []

    override init(frame: CGRect) {
        super.init(frame: frame)
        setup()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("Use init(frame:)")
    }

    func show(_ searches: [PhotoSearch]) {
        self.searches = searches
        tableView.reloadData()
    }

    private func setup() {
        tableView.dataSource = self
        tableView.delegate = self
        tableView.keyboardDismissMode = .onDrag
        tableView.cellLayoutMarginsFollowReadableWidth = true
        tableView.register(UITableViewCell.self, forCellReuseIdentifier: "search")
        tableView.frame = bounds
        tableView.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        addSubview(tableView)
    }

    private func makeHeader() -> UIView {
        let title = UILabel()
        title.text = Texts.recentSearches
        title.font = .preferredFont(forTextStyle: .headline)
        title.adjustsFontForContentSizeCategory = true
        title.numberOfLines = 0
        title.accessibilityTraits = .header

        var configuration = UIButton.Configuration.plain()
        configuration.title = Texts.clearAll
        configuration.baseForegroundColor = .label
        let action = UIAction { [weak self] _ in self?.onDeleteAll?() }
        let button = UIButton(configuration: configuration, primaryAction: action)
        button.accessibilityIdentifier = "clear-recent-searches"
        button.setContentCompressionResistancePriority(.required, for: .horizontal)

        let isLarge = traitCollection.preferredContentSizeCategory.isAccessibilityCategory
        let stack = UIStackView(arrangedSubviews: [title, button])
        stack.axis = isLarge ? .vertical : .horizontal
        stack.alignment = isLarge ? .leading : .center
        stack.translatesAutoresizingMaskIntoConstraints = false

        let header = UITableViewHeaderFooterView()
        header.contentView.addSubview(stack)
        let margins = header.contentView.readableContentGuide
        let bottom = header.contentView.bottomAnchor.constraint(equalTo: stack.bottomAnchor)
        bottom.priority = .defaultHigh
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: header.contentView.topAnchor),
            stack.leadingAnchor.constraint(equalTo: margins.leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: margins.trailingAnchor),
            bottom,
            button.heightAnchor.constraint(greaterThanOrEqualToConstant: 44)
        ])
        return header
    }

    private func makeDeleteButton(for search: PhotoSearch) -> UIButton {
        let action = UIAction(image: UIImage(systemName: "xmark")) { [weak self] _ in self?.onDelete?(search) }
        let button = UIButton(type: .system, primaryAction: action)
        button.tintColor = .secondaryLabel
        button.accessibilityLabel = Texts.deleteRecentSearch(search.text)
        button.frame.size = CGSize(width: 44, height: 44)
        return button
    }
}

// MARK: - UITableViewDataSource & UITableViewDelegate
extension RecentSearchesView: UITableViewDataSource, UITableViewDelegate {
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        searches.count
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "search", for: indexPath)
        let search = searches[indexPath.row]
        var content = cell.defaultContentConfiguration()
        content.text = search.text
        content.secondaryText = search.filters.summary
        content.secondaryTextProperties.color = .secondaryLabel
        content.image = UIImage(systemName: "clock.arrow.circlepath")
        content.imageProperties.tintColor = .secondaryLabel
        cell.contentConfiguration = content
        cell.accessoryView = makeDeleteButton(for: search)
        cell.accessibilityTraits = .button
        return cell
    }

    func tableView(_ tableView: UITableView, viewForHeaderInSection section: Int) -> UIView? {
        makeHeader()
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        onSelect?(searches[indexPath.row])
    }
}
