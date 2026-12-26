//
//  FavoritesViewModelTests.swift
//  PhotosListTests
//

import Combine
import XCTest
@testable import PhotosList

@MainActor
final class FavoritesViewModelTests: XCTestCase {
    func testFavorites_showTheirLocalPictureAndOpen() async throws {
        let directory = URL.temporaryTestDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let store = FavoritesStore(directory: directory, pictures: MockPictures())
        try await store.add(.stub("a"))
        let wireframe = MockListWireframe()
        let sut = FavoritesViewModel(store: store, wireframe: wireframe, tracker: MockTracker())
        var models: [PhotoCellModel]?
        let cancellable = sut.cellModelsPublisher.sink { models = $0 }

        sut.load()
        await sut.loadTask?.value
        sut.didSelectPhoto(at: 0)
        sut.didSelectPhoto(at: 5)

        XCTAssertEqual(models?.map(\.id), ["a"])
        XCTAssertEqual(models?.first?.pictureURL.isFileURL, true)
        XCTAssertEqual(wireframe.shown.count, 1)
        cancellable.cancel()
    }
}
