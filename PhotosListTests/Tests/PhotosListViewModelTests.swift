//
//  PhotosListViewModelTests.swift
//  PhotosListTests
//
//  Created by Mohamed Hassan Nawar on 18/05/2022.
//

import Combine
import XCTest
@testable import PhotosList

@MainActor
final class PhotosListViewModelTests: XCTestCase {
    private var interactor: MockInteractor!
    private var wireframe: MockPhotosListWireframe!
    private var sut: PhotosListViewModel!
    private var states: [PhotosListState] = []
    private var cancellables = Set<AnyCancellable>()

    override func setUp() async throws {
        interactor = MockInteractor()
        wireframe = MockPhotosListWireframe()
        sut = PhotosListViewModel(interactor: interactor, wireframe: wireframe)
        states = []
        observe(sut)
    }

    override func tearDown() async throws {
        cancellables = []
        sut = nil
        wireframe = nil
        interactor = nil
    }

    // MARK: - Search
    func testSearch_showsLoadingThenPhotos() async {
        interactor.results[1] = page(1, of: 1, ids: "a", "b")

        await search("cats")

        XCTAssertEqual(states, [.idle, .loading, .loaded(savedReason: nil)])
        XCTAssertEqual(sut.numberOfPhotos, 2)
    }

    func testSearch_trimsTheText() async {
        interactor.results[1] = page(1, of: 1, ids: "a")

        await search("  cats \n")

        XCTAssertEqual(interactor.requests.map(\.query), ["cats"])
    }

    func testSearch_withBlankText_doesNothing() async {
        await search("   ")

        XCTAssertEqual(states, [.idle])
        XCTAssertTrue(interactor.requests.isEmpty)
    }

    func testSearch_withoutResults_showsEmptyState() async {
        interactor.results[1] = page(1, of: 0)

        await search("zzz")

        XCTAssertEqual(states.last, .empty(query: "zzz"))
    }

    func testSearch_whenItFails_showsTheMessage() async {
        interactor.results[1] = .failure(NetworkError.service(message: "Invalid API Key"))

        await search("cats")

        XCTAssertEqual(states.last, .failed(.firstPage(NetworkError.service(message: "Invalid API Key"))))
    }

    func testSearch_withSavedResults_keepsTheReason() async {
        interactor.results[1] = .success(PhotosPage(photos: [.stub("a")], page: 1, totalPages: 1, savedReason: .offline))

        await search("cats")

        XCTAssertEqual(states.last, .loaded(savedReason: .offline))
    }

    func testNewSearch_replacesPreviousPhotos() async {
        interactor.results[1] = page(1, of: 1, ids: "a", "b")
        await search("cats")
        interactor.results[1] = page(1, of: 1, ids: "c")

        await search("dogs")

        XCTAssertEqual(sut.numberOfPhotos, 1)
    }

    func testRetry_repeatsTheSameSearch() async {
        interactor.results[1] = .failure(NetworkError.timedOut)
        await search("cats")
        interactor.results[1] = page(1, of: 1, ids: "a")

        sut.retrySearch()
        await finishLoading()

        XCTAssertEqual(interactor.requests.map(\.query), ["cats", "cats"])
        XCTAssertEqual(states.last, .loaded(savedReason: nil))
    }

    // MARK: - Out-of-date answers
    func testNewSearchWhileLoading_ignoresTheOlderAnswer() async {
        let interactor = SuspendingInteractor()
        sut = PhotosListViewModel(interactor: interactor, wireframe: wireframe)

        sut.search(for: "cats")
        let catsTask = sut.loadTask
        await interactor.waitForRequest("cats")
        sut.search(for: "dogs")
        let dogsTask = sut.loadTask
        await interactor.waitForRequest("dogs")
        interactor.answer("dogs", with: PhotosPage(photos: [.stub("dog")], page: 1, totalPages: 1))
        await dogsTask?.value
        interactor.answer("cats", with: PhotosPage(photos: [.stub("cat")], page: 1, totalPages: 1))
        await catsTask?.value
        sut.didSelectPhoto(at: 0)

        XCTAssertEqual(sut.numberOfPhotos, 1)
        XCTAssertEqual(wireframe.shownPhotos.map(\.id), ["dog"])
    }

    func testCancelWhileLoading_ignoresTheAnswer() async {
        let interactor = SuspendingInteractor()
        sut = PhotosListViewModel(interactor: interactor, wireframe: wireframe)
        observe(sut)

        sut.search(for: "cats")
        let task = sut.loadTask
        await interactor.waitForRequest("cats")
        sut.cancelSearch()
        interactor.answer("cats", with: PhotosPage(photos: [.stub("cat")], page: 1, totalPages: 1))
        await task?.value

        XCTAssertEqual(sut.numberOfPhotos, 0)
        XCTAssertEqual(states.last, .idle)
    }

    // MARK: - Paging
    func testDisplayingLastPhoto_loadsNextPageWithoutDuplicates() async {
        interactor.results = [1: page(1, of: 2, ids: "a", "b"), 2: page(2, of: 2, ids: "b", "c")]
        await search("cats")

        await display(1)

        XCTAssertEqual(interactor.requests.map(\.page), [1, 2])
        XCTAssertEqual(sut.numberOfPhotos, 3)
    }

    func testDisplayingEarlierPhoto_doesNotLoad() async {
        interactor.results[1] = page(1, of: 2, ids: "a", "b")
        await search("cats")

        await display(0)

        XCTAssertEqual(interactor.requests.count, 1)
    }

    func testDisplayingLastPhotoOfLastPage_doesNotLoad() async {
        interactor.results[1] = page(1, of: 1, ids: "a")
        await search("cats")

        await display(0)

        XCTAssertEqual(interactor.requests.count, 1)
    }

    func testDisplayingLastPhotoTwice_loadsNextPageOnce() async {
        interactor.results = [1: page(1, of: 3, ids: "a"), 2: page(2, of: 3, ids: "b")]
        await search("cats")

        sut.willDisplayPhoto(at: 0)
        await display(0)

        XCTAssertEqual(interactor.requests.map(\.page), [1, 2])
    }

    func testNextPageFailure_keepsPhotosAndLoadsAgainOnlyWhenAsked() async {
        interactor.results = [1: page(1, of: 2, ids: "a"), 2: .failure(NetworkError.rateLimited)]
        await search("cats")
        await display(0)
        XCTAssertEqual(sut.numberOfPhotos, 1)
        XCTAssertEqual(states.last, .nextPageFailed(.nextPage(NetworkError.rateLimited)))

        await display(0)
        XCTAssertEqual(interactor.requests.map(\.page), [1, 2], "Scrolling must not repeat a failed page")

        interactor.results[2] = page(2, of: 2, ids: "b")
        sut.loadNextPage()
        await finishLoading()
        XCTAssertEqual(interactor.requests.map(\.page), [1, 2, 2])
        XCTAssertEqual(sut.numberOfPhotos, 2)
    }

    func testPageOfRepeats_loadsTheNextPageAtOnce() async {
        interactor.results = [1: page(1, of: 3, ids: "a"), 2: page(2, of: 3, ids: "a"), 3: page(3, of: 3, ids: "b")]
        await search("cats")

        await display(0)

        XCTAssertEqual(interactor.requests.map(\.page), [1, 2, 3])
        XCTAssertEqual(sut.numberOfPhotos, 2)
    }

    func testManyPagesOfRepeats_stopAfterThreeAndAsk() async {
        interactor.results = Dictionary(uniqueKeysWithValues: (1...9).map { ($0, page($0, of: 9, ids: "a")) })
        await search("cats")

        await display(0)
        XCTAssertEqual(interactor.requests.map(\.page), [1, 2, 3, 4, 5], "Page 2, then three more in a row")
        XCTAssertEqual(states.last, .canLoadMore)

        interactor.results[6] = page(6, of: 9, ids: "b")
        sut.loadNextPage()
        await finishLoading()
        XCTAssertEqual(sut.numberOfPhotos, 2)
        XCTAssertEqual(states.last, .loaded(savedReason: nil))
    }

    func testEmptyFirstPage_withMorePages_loadsTheNextPage() async {
        interactor.results = [1: page(1, of: 2), 2: page(2, of: 2, ids: "a")]

        await search("cats")

        XCTAssertEqual(interactor.requests.map(\.page), [1, 2])
        XCTAssertEqual(states, [.idle, .loading, .loaded(savedReason: nil)])
    }

    func testOnlyEmptyPages_stopAfterThreeAndAsk() async {
        interactor.results = Dictionary(uniqueKeysWithValues: (1...9).map { ($0, page($0, of: 9)) })

        await search("cats")

        XCTAssertEqual(interactor.requests.map(\.page), [1, 2, 3, 4])
        XCTAssertEqual(states.last, .canLoadMore)
    }

    // MARK: - Cells and selection
    func testBanner_isShownOnEveryFifthPhoto() async {
        interactor.results[1] = page(1, of: 1, ids: "1", "2", "3", "4", "5", "6", "7", "8", "9", "10")
        await search("cats")

        let rows = (0..<10).filter { sut.cellModel(at: $0)?.showsBanner == true }

        XCTAssertEqual(rows, [4, 9])
    }

    func testSelectPhoto_showsItsDetails() async {
        interactor.results[1] = page(1, of: 1, ids: "a", "b")
        await search("cats")

        sut.didSelectPhoto(at: 1)

        XCTAssertEqual(wireframe.shownPhotos.map(\.id), ["b"])
    }

    func testIndexOutOfRange_isIgnored() {
        sut.didSelectPhoto(at: 0)

        XCTAssertNil(sut.cellModel(at: 0))
        XCTAssertTrue(wireframe.shownPhotos.isEmpty)
    }

    // MARK: - Helpers
    private func observe(_ viewModel: PhotosListViewModel) {
        viewModel.statePublisher.sink { [weak self] in self?.states.append($0) }.store(in: &cancellables)
    }

    private func search(_ text: String) async {
        sut.search(for: text)
        await finishLoading()
    }

    private func display(_ index: Int) async {
        sut.willDisplayPhoto(at: index)
        await finishLoading()
    }

    /// One load can start the next, so this waits until none is left.
    private func finishLoading() async {
        while let task = sut.loadTask {
            await task.value
        }
    }

    private func page(_ page: Int, of total: Int, ids: String...) -> Result<PhotosPage, Error> {
        .success(PhotosPage(photos: ids.map { .stub($0) }, page: page, totalPages: total))
    }
}
