//
//  PhotoCell.swift
//  PhotosList
//
//  Created by Mohamed Hassan Nawar on 17/05/2022.
//

import SDWebImage
import UIKit

final class PhotoCell: UITableViewCell {
    @IBOutlet private weak var photoImageView: UIImageView!
    @IBOutlet private weak var bannerImageView: UIImageView!

    override func awakeFromNib() {
        super.awakeFromNib()
        photoImageView.layer.cornerRadius = 12
        bannerImageView.layer.cornerRadius = 12
        photoImageView.sd_imageIndicator = SDWebImageActivityIndicator.medium
        isAccessibilityElement = true
        accessibilityTraits = [.image, .button]
    }

    override func prepareForReuse() {
        super.prepareForReuse()
        photoImageView.sd_cancelCurrentImageLoad()
        photoImageView.image = nil
    }

    func configure(with model: PhotoCellModel) {
        photoImageView.sd_setImage(with: model.imageURL)
        bannerImageView.isHidden = !model.showsBanner
        accessibilityLabel = model.title.isEmpty ? NSLocalizedString("Photo", comment: "Untitled photo") : model.title
    }
}
