//
//  PhotoDetailsViewModelTests.swift
//  PhotosListTests
//

import Combine
import XCTest
@testable import PhotosList

@MainActor
final class PhotoDetailsViewModelTests: XCTestCase {
    private var directory: URL!
    private var wireframe: MockDetailsWireframe!
    private var pictures: MockPictures!
    private var library: MockPhotoLibrary!
    private var favorites: FavoritesStore!
    private var tracker: MockTracker!
    private var model: PhotoDetailsModel?
    private var events: [PhotoDetailsEvent] = []
    private var cancellables = Set<AnyCancellable>()

    override func setUp() async throws {
        directory = .temporaryTestDirectory()
        wireframe = MockDetailsWireframe()
        pictures = MockPictures()
        library = MockPhotoLibrary()
        tracker = MockTracker()
        favorites = FavoritesStore(directory: directory, pictures: pictures)
        events = []
    }

    override func tearDown() async throws {
        cancellables = []
        try? FileManager.default.removeItem(at: directory)
    }

    // MARK: - Credit
    func testCredit_showsTitleAuthorAndLicenceWithTheirLinks() throws {
        let photo = Photo(id: "a", title: "Mountains", imageURL: URL(string: "https://example.com/a.jpg")!,
                          creator: "Ana", creatorURL: URL(string: "https://example.com/ana"),
                          pageURL: URL(string: "https://example.com/page"),
                          license: License(name: "CC BY 2.0", url: URL(string: "https://example.com/by")))
        _ = try makeSUT([photo])

        XCTAssertEqual(model?.title, "Mountains")
        XCTAssertEqual(model?.author, .init(text: "Ana", url: photo.creatorURL))
        XCTAssertEqual(model?.license, .init(text: "CC BY 2.0", url: photo.license?.url))
        XCTAssertEqual(model?.pageURL, photo.pageURL)
        XCTAssertEqual(photo.credit, "“Mountains”, Ana, CC BY 2.0\nhttps://example.com/page")
    }

    func testCredit_withMissingData_saysSo() throws {
        let photo = Photo(id: "a", title: "", imageURL: URL(string: "https://example.com/a.jpg")!)
        _ = try makeSUT([photo])

        XCTAssertEqual(model?.title, Texts.untitled)
        XCTAssertEqual(model?.author, .init(text: Texts.unknownAuthor, url: nil))
        XCTAssertEqual(model?.license, .init(text: Texts.unknownLicense, url: nil))
        XCTAssertEqual(photo.credit, "")
    }

    func testCredit_ofAPhotoSavedByVersion1_usesItsCreditLine() throws {
        let photo = Photo(id: "a", title: "Cat", imageURL: URL(string: "https://example.com/a.jpg")!,
                          attribution: "\"Cat\" by Ana, CC BY 2.0")
        _ = try makeSUT([photo])

        XCTAssertEqual(model?.author.text, "\"Cat\" by Ana, CC BY 2.0")
        XCTAssertEqual(photo.credit, "\"Cat\" by Ana, CC BY 2.0")
    }

    // MARK: - Moving between photos
    func testSwiping_showsTheOtherPhoto() async throws {
        let sut = try makeSUT([.stub("a", title: "First"), .stub("b", title: "Second")])

        sut.didShowPhoto(at: 1)
        sut.didShowPhoto(at: 9)

        XCTAssertEqual(sut.currentIndex, 1)
        XCTAssertEqual(model?.title, "Second")
    }

    func testIndexOutOfRange_makesNoScreen() {
        XCTAssertNil(PhotoDetailsViewModel(photos: [], index: 0, dependencies: dependencies))
    }

    // MARK: - Favorites
    func testFavorite_isAddedAndRemoved() async throws {
        let sut = try makeSUT([.stub("a")])
        await sut.favoriteTask?.value

        sut.toggleFavorite()
        await sut.favoriteTask?.value
        let added = await favorites.favorites()
        XCTAssertEqual(added.map(\.id), ["a"])
        XCTAssertEqual(model?.isFavorite, true)

        sut.toggleFavorite()
        await sut.favoriteTask?.value
        let removed = await favorites.favorites()
        XCTAssertEqual(removed, [])
        XCTAssertEqual(model?.isFavorite, false)
    }

    func testPictureOfAFavorite_comesFromTheDevice() async throws {
        try await favorites.add(.stub("a"))
        let sut = try makeSUT([.stub("a"), .stub("b")])

        let favorite = await sut.pictureURL(at: 0)
        let other = await sut.pictureURL(at: 1)

        XCTAssertTrue(favorite.isFileURL)
        XCTAssertEqual(other, URL(string: "https://example.com/b.jpg"))
    }

    // MARK: - Share and save
    func testShare_includesTheCredit() async throws {
        let sut = try makeSUT([.stub("a")])

        sut.share()
        await sut.task?.value

        guard case .share(let file, let credit) = events.first else { return XCTFail("Expected a share") }
        XCTAssertEqual(try Data(contentsOf: file), Data("picture".utf8))
        XCTAssertEqual(credit, "“Title”, Author, CC BY 2.0")
        XCTAssertEqual(model?.isBusy, false)
    }

    func testSave_tellsEachResult() async throws {
        let sut = try makeSUT([.stub("a")])

        sut.save()
        await sut.task?.value
        await library.fail(with: .denied)
        sut.save()
        await sut.task?.value
        await library.fail(with: .failed)
        sut.save()
        await sut.task?.value

        XCTAssertEqual(events, [.message(Texts.savedToPhotos), .savingDenied, .message(Texts.savingFailed)])
    }

    func testShare_whenThePictureCannotLoad_saysSo() async throws {
        await pictures.set(.failure(NetworkError.offline))
        let sut = try makeSUT([.stub("a")])

        sut.share()
        await sut.task?.value

        XCTAssertEqual(events, [.message(Texts.sharingFailed)])
        XCTAssertEqual(tracker.events, [])
    }

    func testDismissAndLinks_areForwardedToTheWireframe() throws {
        let sut = try makeSUT([.stub("a")])

        sut.open(URL(string: "https://example.com/by")!)
        sut.dismiss()

        XCTAssertEqual(wireframe.openedURLs.map(\.absoluteString), ["https://example.com/by"])
        XCTAssertEqual(wireframe.dismissCount, 1)
    }

    // MARK: - Helpers
    private var dependencies: PhotoDetailsViewModel.Dependencies {
        .init(wireframe: wireframe, favorites: favorites, pictures: pictures, library: library, tracker: tracker)
    }

    private func makeSUT(_ photos: [Photo], index: Int = 0) throws -> PhotoDetailsViewModel {
        let sut = try XCTUnwrap(PhotoDetailsViewModel(photos: photos, index: index, dependencies: dependencies))
        sut.modelPublisher.sink { [weak self] in self?.model = $0 }.store(in: &cancellables)
        sut.eventPublisher.sink { [weak self] in self?.events.append($0) }.store(in: &cancellables)
        return sut
    }
}
