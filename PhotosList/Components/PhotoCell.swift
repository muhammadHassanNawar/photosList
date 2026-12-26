//
//  PhotoCell.swift
//  PhotosList
//
//  Created by Mohamed Hassan Nawar on 17/05/2022.
//

import SDWebImage
import UIKit

final class PhotoCell: UICollectionViewCell {
    static let identifier = "PhotoCell"

    @IBOutlet private weak var pictureView: UIImageView! {
        didSet {
            pictureView.layer.cornerRadius = 12
            pictureView.layer.cornerCurve = .continuous
        }
    }
    @IBOutlet private weak var titleLabel: UILabel!
    @IBOutlet private weak var authorLabel: UILabel!

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        isAccessibilityElement = true
        accessibilityTraits = [.image, .button]
    }

    override func prepareForReuse() {
        super.prepareForReuse()
        pictureView.sd_cancelCurrentImageLoad()
        pictureView.image = nil
    }

    func configure(with model: PhotoCellModel) {
        titleLabel.text = model.title
        authorLabel.text = model.author
        accessibilityLabel = model.accessibilityLabel
        accessibilityIdentifier = "photo-\(model.id)"
        pictureView.sd_setImage(with: model.pictureURL, placeholderImage: nil, options: [], context: pictureContext)
    }

    private var pictureContext: [SDWebImageContextOption: Any]? {
        #if DEBUG
        if RecordedLaunch.usesLargePicturesInGrid { return nil }
        #endif
        // No cell is wider than this, so every column count can share the cached picture.
        let side = 400 * traitCollection.displayScale
        return PictureCache.context(pixelSize: CGSize(width: side, height: side))
    }
}
