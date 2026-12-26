//
//  PhotoGrid.swift
//  PhotosList
//

import UIKit

/// Shows photos in a grid whose columns follow the width of the window and the size of the text.
@MainActor
final class PhotoGrid: NSObject {
    enum Footer: Equatable {
        case hidden
        case loading
        case message(MessageView.Content)
    }

    var onSelect: ((Int) -> Void)?
    var onDisplay: ((Int) -> Void)?
    var onFooterButtonTap: (() -> Void)?

    var footer = Footer.hidden {
        didSet {
            guard footer != oldValue else { return }
            updateFooter()
        }
    }

    private static let spacing: CGFloat = 16
    private let collectionView: UICollectionView
    private lazy var dataSource = makeDataSource()

    init(collectionView: UICollectionView) {
        self.collectionView = collectionView
        super.init()
        collectionView.collectionViewLayout = makeLayout()
        collectionView.register(UINib(nibName: "PhotoCell", bundle: nil), forCellWithReuseIdentifier: PhotoCell.identifier)
        collectionView.register(GridFooterView.self,
                                forSupplementaryViewOfKind: UICollectionView.elementKindSectionFooter,
                                withReuseIdentifier: GridFooterView.identifier)
        collectionView.dataSource = dataSource
        collectionView.delegate = self
    }

    func show(_ models: [PhotoCellModel]) {
        var snapshot = NSDiffableDataSourceSnapshot<Int, PhotoCellModel>()
        snapshot.appendSections([0])
        snapshot.appendItems(models)
        dataSource.apply(snapshot, animatingDifferences: false)
    }

    func scrollToTop() {
        collectionView.setContentOffset(CGPoint(x: 0, y: -collectionView.adjustedContentInset.top), animated: false)
    }

    // MARK: - Layout
    static func columns(width: CGFloat, usesLargeText: Bool) -> Int {
        usesLargeText ? max(1, Int(width / 400)) : max(2, Int(width / 190))
    }

    private func makeLayout() -> UICollectionViewLayout {
        UICollectionViewCompositionalLayout { [weak self] _, environment in
            let traits = environment.traitCollection
            let columns = Self.columns(width: environment.container.effectiveContentSize.width,
                                       usesLargeText: traits.preferredContentSizeCategory.isAccessibilityCategory)
            let size = NSCollectionLayoutSize(widthDimension: .fractionalWidth(1), heightDimension: .estimated(240))
            let group = NSCollectionLayoutGroup.horizontal(layoutSize: size,
                                                           subitem: NSCollectionLayoutItem(layoutSize: size),
                                                           count: columns)
            group.interItemSpacing = .fixed(Self.spacing)
            let section = NSCollectionLayoutSection(group: group)
            section.interGroupSpacing = Self.spacing
            section.contentInsets = NSDirectionalEdgeInsets(top: 8, leading: 16, bottom: 16, trailing: 16)
            if let self, footer != .hidden {
                section.boundarySupplementaryItems = [Self.footerItem]
            }
            return section
        }
    }

    private static var footerItem: NSCollectionLayoutBoundarySupplementaryItem {
        NSCollectionLayoutBoundarySupplementaryItem(
            layoutSize: NSCollectionLayoutSize(widthDimension: .fractionalWidth(1), heightDimension: .estimated(60)),
            elementKind: UICollectionView.elementKindSectionFooter,
            alignment: .bottom
        )
    }

    // MARK: - Content
    private func makeDataSource() -> UICollectionViewDiffableDataSource<Int, PhotoCellModel> {
        let dataSource = UICollectionViewDiffableDataSource<Int, PhotoCellModel>(
            collectionView: collectionView
        ) { collectionView, indexPath, model in
            let cell = collectionView.dequeueReusableCell(withReuseIdentifier: PhotoCell.identifier, for: indexPath)
            (cell as? PhotoCell)?.configure(with: model)
            return cell
        }
        dataSource.supplementaryViewProvider = { [weak self] collectionView, kind, indexPath in
            let view = collectionView.dequeueReusableSupplementaryView(ofKind: kind,
                                                                       withReuseIdentifier: GridFooterView.identifier,
                                                                       for: indexPath)
            (view as? GridFooterView)?.onButtonTap = { self?.onFooterButtonTap?() }
            (view as? GridFooterView)?.show(self?.footer ?? .hidden)
            return view
        }
        return dataSource
    }

    private func updateFooter() {
        let kind = UICollectionView.elementKindSectionFooter
        for case let view as GridFooterView in collectionView.visibleSupplementaryViews(ofKind: kind) {
            view.show(footer)
        }
        collectionView.collectionViewLayout.invalidateLayout()
    }
}

// MARK: - UICollectionViewDelegate
extension PhotoGrid: UICollectionViewDelegate {
    func collectionView(_ collectionView: UICollectionView, willDisplay cell: UICollectionViewCell,
                        forItemAt indexPath: IndexPath) {
        onDisplay?(indexPath.item)
    }

    func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        onSelect?(indexPath.item)
    }
}
