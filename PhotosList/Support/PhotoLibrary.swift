//
//  PhotoLibrary.swift
//  PhotosList
//

import Photos

struct PhotoLibrary: PhotoLibrarySaving {
    func save(_ picture: Data) async throws {
        let status = await PHPhotoLibrary.requestAuthorization(for: .addOnly)
        guard status == .authorized || status == .limited else { throw PhotoLibraryError.denied }
        do {
            try await PHPhotoLibrary.shared().performChanges {
                PHAssetCreationRequest.forAsset().addResource(with: .photo, data: picture, options: nil)
            }
        } catch {
            throw PhotoLibraryError.failed
        }
    }
}
