//
//  FavoritesStore.swift
//  PhotosList
//

import Foundation

protocol FavoritesStoring: DamageReporting {
    func favorites() async -> [Photo]
    func isFavorite(_ photo: Photo) async -> Bool
    func add(_ photo: Photo) async throws
    func remove(_ photo: Photo) async throws
    /// The saved picture, when it is on the device.
    func localPictureURL(for photo: Photo) async -> URL?
    /// Saves the pictures that could not be saved earlier, for example without a connection.
    func savePendingPictures() async
}

/// Favorites with their credit and picture, kept on the device so they open without a connection.
actor FavoritesStore: FavoritesStoring {
    private let file: VersionedFile<[Photo]>
    private let picturesDirectory: URL
    private let pictures: PictureLoading
    /// Most recently added first. `nil` until the file has been read.
    private var loadedPhotos: [Photo]?
    private var isDamaged = false

    init(directory: URL, pictures: PictureLoading) {
        file = VersionedFile(url: directory.appendingPathComponent("favorites.json"), version: 1)
        picturesDirectory = directory.appendingPathComponent("favorite-pictures", isDirectory: true)
        self.pictures = pictures
    }

    func favorites() -> [Photo] {
        if let loadedPhotos { return loadedPhotos }
        var photos: [Photo] = []
        switch file.read() {
        case .missing: break
        case .value(let value): photos = value
        case .damaged: isDamaged = true
        }
        loadedPhotos = photos
        return photos
    }

    func isFavorite(_ photo: Photo) -> Bool {
        favorites().contains { $0.id == photo.id }
    }

    func add(_ photo: Photo) async throws {
        guard !isFavorite(photo) else { return }
        try save([photo] + favorites())
        await savePicture(of: photo)
    }

    func remove(_ photo: Photo) throws {
        try save(favorites().filter { $0.id != photo.id })
        try? FileManager.default.removeItem(at: pictureURL(for: photo))
    }

    func localPictureURL(for photo: Photo) -> URL? {
        let url = pictureURL(for: photo)
        return FileManager.default.fileExists(atPath: url.path) ? url : nil
    }

    func savePendingPictures() async {
        for photo in favorites() where localPictureURL(for: photo) == nil {
            await savePicture(of: photo)
        }
    }

    func wasDamaged() -> Bool {
        _ = favorites()
        return isDamaged
    }

    private func savePicture(of photo: Photo) async {
        // A favorite without its picture is still useful, and the picture is tried again at the next launch.
        guard let data = try? await pictures.pictureData(at: photo.imageURL) else { return }
        // The user may have removed it while the picture was loading.
        guard isFavorite(photo) else { return }
        try? FileManager.default.createDirectory(at: picturesDirectory, withIntermediateDirectories: true)
        try? data.write(to: pictureURL(for: photo), options: .atomic)
    }

    private func save(_ photos: [Photo]) throws {
        try file.write(photos)
        loadedPhotos = photos
    }

    private func pictureURL(for photo: Photo) -> URL {
        // Identifiers come from the services, so anything that could change the path is replaced.
        let name = photo.id.map { $0.isLetter || $0.isNumber || $0 == "-" ? $0 : "_" }
        return picturesDirectory.appendingPathComponent(String(name) + ".jpg")
    }
}
