//
//  PictureCache.swift
//  PhotosList
//

import SDWebImage
import UIKit

/// The shared settings of SDWebImage.
@MainActor
enum PictureCache {
    static func configure() {
        // Without a limit, decoded pictures stay in memory until the system asks for it back.
        SDImageCache.shared.config.maxMemoryCost = 80 * 1024 * 1024
        SDImageCache.shared.config.maxDiskSize = 200 * 1024 * 1024
        SDWebImageDownloader.shared.setValue("PhotosList/1.0 (https://github.com/muhammadHassanNawar/photosList)",
                                             forHTTPHeaderField: "User-Agent")
    }

    /// Decodes a picture at the size it is shown, not at the size it was published.
    static func context(pixelSize: CGSize) -> [SDWebImageContextOption: Any] {
        [.imageThumbnailPixelSize: NSValue(cgSize: pixelSize)]
    }
}
