//
//  PhotoDetailsViewModel.swift
//  PhotosList
//
//  Created by Mohamed Hassan Nawar on 18/05/2022.
//

import Combine
import Foundation

/// The photo on screen, with everything a licence asks to show.
struct PhotoDetailsModel: Equatable {
    struct Link: Equatable {
        let text: String
        /// `nil` when the service gave no address: the text is then shown without a link.
        let url: URL?
    }

    let title: String
    let author: Link
    let license: Link
    let pageURL: URL?
    var isFavorite: Bool
    /// Sharing or saving is in progress.
    var isBusy: Bool
}

enum PhotoDetailsEvent: Equatable {
    case share(file: URL, credit: String)
    case message(String)
    /// The user can fix this only in Settings.
    case savingDenied
}

@MainActor
protocol PhotoDetailsWireframeProtocol {
    func dismiss()
    func open(_ url: URL)
}

@MainActor
protocol PhotoDetailsViewModelProtocol: AnyObject {
    var modelPublisher: AnyPublisher<PhotoDetailsModel, Never> { get }
    var eventPublisher: AnyPublisher<PhotoDetailsEvent, Never> { get }
    var numberOfPhotos: Int { get }
    var currentIndex: Int { get }
    func photoTitle(at index: Int) -> String
    func thumbnailURL(at index: Int) -> URL?
    func pictureURL(at index: Int) async -> URL
    func didShowPhoto(at index: Int)
    func toggleFavorite()
    func share()
    func save()
    func open(_ url: URL)
    func dismiss()
}

@MainActor
final class PhotoDetailsViewModel {
    struct Dependencies {
        let wireframe: PhotoDetailsWireframeProtocol
        let favorites: FavoritesStoring
        let pictures: PictureLoading
        let library: PhotoLibrarySaving
        let tracker: EventTracking
    }

    private let photos: [Photo]
    private let dependencies: Dependencies
    private let model: CurrentValueSubject<PhotoDetailsModel, Never>
    private let events = PassthroughSubject<PhotoDetailsEvent, Never>()
    private(set) var currentIndex: Int
    /// The work in progress. Readable so that tests can wait for it.
    private(set) var task: Task<Void, Never>?
    private(set) var favoriteTask: Task<Void, Never>?

    init?(photos: [Photo], index: Int, dependencies: Dependencies) {
        guard photos.indices.contains(index) else { return nil }
        self.photos = photos
        self.dependencies = dependencies
        currentIndex = index
        model = CurrentValueSubject(Self.model(for: photos[index]))
        updateFavorite()
    }

    private var photo: Photo { photos[currentIndex] }

    private static func model(for photo: Photo) -> PhotoDetailsModel {
        PhotoDetailsModel(
            title: photo.title.nonEmpty ?? Texts.untitled,
            author: .init(text: photo.creator ?? photo.attribution ?? Texts.unknownAuthor, url: photo.creatorURL),
            license: .init(text: photo.license?.name ?? Texts.unknownLicense, url: photo.license?.url),
            pageURL: photo.pageURL,
            isFavorite: false,
            isBusy: false
        )
    }

    private func updateFavorite() {
        let photo = photo
        favoriteTask = Task { [weak self, favorites = dependencies.favorites] in
            let isFavorite = await favorites.isFavorite(photo)
            // The user may have moved to another photo meanwhile.
            guard let self, self.photo.id == photo.id else { return }
            model.value.isFavorite = isFavorite
        }
    }

    private func pictureData() async throws -> Data {
        try await dependencies.pictures.pictureData(at: await pictureURL(at: currentIndex))
    }

    /// Runs one share or save at a time.
    private func perform(_ work: @escaping @MainActor (PhotoDetailsViewModel) async -> Void) {
        guard !model.value.isBusy else { return }
        model.value.isBusy = true
        task = Task { [weak self] in
            guard let self else { return }
            await work(self)
            model.value.isBusy = false
        }
    }
}

// MARK: - PhotoDetailsViewModelProtocol
extension PhotoDetailsViewModel: PhotoDetailsViewModelProtocol {
    var modelPublisher: AnyPublisher<PhotoDetailsModel, Never> { model.removeDuplicates().eraseToAnyPublisher() }
    var eventPublisher: AnyPublisher<PhotoDetailsEvent, Never> { events.eraseToAnyPublisher() }
    var numberOfPhotos: Int { photos.count }

    func photoTitle(at index: Int) -> String {
        PhotoCellModel(photo: photos[index]).accessibilityLabel
    }

    func thumbnailURL(at index: Int) -> URL? {
        photos[index].thumbnailURL
    }

    func pictureURL(at index: Int) async -> URL {
        await dependencies.favorites.localPictureURL(for: photos[index]) ?? photos[index].imageURL
    }

    func didShowPhoto(at index: Int) {
        guard photos.indices.contains(index), index != currentIndex else { return }
        currentIndex = index
        var newModel = Self.model(for: photo)
        newModel.isBusy = model.value.isBusy
        model.send(newModel)
        updateFavorite()
    }

    func toggleFavorite() {
        let photo = photo
        let shouldAdd = !model.value.isFavorite
        model.value.isFavorite = shouldAdd
        favoriteTask = Task { [weak self, previous = favoriteTask, dependencies] in
            await previous?.value
            do {
                if shouldAdd {
                    try await dependencies.favorites.add(photo)
                    dependencies.tracker.track(.addedFavorite)
                } else {
                    try await dependencies.favorites.remove(photo)
                }
            } catch {
                self?.events.send(.message(Texts.favoriteFailed))
                self?.updateFavorite()
            }
        }
    }

    func share() {
        let photo = photo
        perform { viewModel in
            do {
                let data = try await viewModel.pictureData()
                let file = FileManager.default.temporaryDirectory.appendingPathComponent("photo.jpg")
                try data.write(to: file, options: .atomic)
                viewModel.events.send(.share(file: file, credit: photo.credit))
                viewModel.dependencies.tracker.track(.sharedPhoto)
            } catch {
                viewModel.events.send(.message(Texts.sharingFailed))
            }
        }
    }

    func save() {
        perform { viewModel in
            do {
                try await viewModel.dependencies.library.save(try await viewModel.pictureData())
                viewModel.events.send(.message(Texts.savedToPhotos))
                viewModel.dependencies.tracker.track(.savedPhoto)
            } catch PhotoLibraryError.denied {
                viewModel.events.send(.savingDenied)
            } catch {
                viewModel.events.send(.message(Texts.savingFailed))
            }
        }
    }

    func open(_ url: URL) {
        dependencies.wireframe.open(url)
    }

    func dismiss() {
        dependencies.wireframe.dismiss()
    }
}
