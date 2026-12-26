//
//  PhotosListPagingTests.swift
//  PhotosListTests
//
//  Created by Mohamed Hassan Nawar on 18/05/2022.
//

import XCTest
@testable import PhotosList

@MainActor
final class PhotosListPagingTests: PhotosListViewModelTestCase {
    // MARK: - Paging
    func testDisplayingLastPhoto_loadsNextPageWithoutDuplicates() async {
        await interactor.set([1: page(1, of: 2, "a", "b"), 2: page(2, of: 2, "b", "c")])
        await search("cats")

        await display(1)

        await assertPages([1, 2])
        XCTAssertEqual(shownIDs, ["a", "b", "c"])
    }

    func testDisplayingEarlierPhoto_doesNotLoad() async {
        await interactor.set([1: page(1, of: 2, "a", "b")])
        await search("cats")

        await display(0)

        await assertPages([1])
    }

    func testDisplayingLastPhotoOfLastPage_doesNotLoad() async {
        await interactor.set([1: page(1, of: 1, "a")])
        await search("cats")

        await display(0)

        await assertPages([1])
    }

    func testDisplayingLastPhotoTwice_loadsNextPageOnce() async {
        await interactor.set([1: page(1, of: 3, "a"), 2: page(2, of: 3, "b")])
        await search("cats")

        sut.willDisplayPhoto(at: 0)
        await display(0)

        await assertPages([1, 2])
    }

    func testNextPageFailure_keepsPhotosAndLoadsAgainOnlyWhenAsked() async {
        await interactor.set([1: page(1, of: 2, "a"), 2: .failure(NetworkError.rateLimited)])
        await search("cats")
        await display(0)
        XCTAssertEqual(shownIDs, ["a"])
        XCTAssertEqual(states.last, .nextPageFailed(.nextPage(NetworkError.rateLimited)))

        await display(0)
        await assertPages([1, 2], "Scrolling must not repeat a failed page")

        await interactor.set([2: page(2, of: 2, "b")])
        sut.loadNextPage()
        await finishLoading()
        await assertPages([1, 2, 2])
        XCTAssertEqual(shownIDs, ["a", "b"])
    }

    func testPageOfRepeats_loadsTheNextPageAtOnce() async {
        await interactor.set([1: page(1, of: 3, "a"), 2: page(2, of: 3, "a"), 3: page(3, of: 3, "b")])
        await search("cats")

        await display(0)

        await assertPages([1, 2, 3])
        XCTAssertEqual(shownIDs, ["a", "b"])
    }

    func testManyPagesOfRepeats_stopAfterThreeAndAsk() async {
        await interactor.set(Dictionary(uniqueKeysWithValues: (1...9).map { ($0, page($0, of: 9, "a")) }))
        await search("cats")

        await display(0)
        await assertPages([1, 2, 3, 4, 5], "Page 2, then three more in a row")
        XCTAssertEqual(states.last, .canLoadMore)

        await interactor.set([6: page(6, of: 9, "b")])
        sut.loadNextPage()
        await finishLoading()
        XCTAssertEqual(shownIDs, ["a", "b"])
        XCTAssertEqual(states.last, .loaded(savedReason: nil))
    }

    func testEmptyFirstPage_withMorePages_loadsTheNextPage() async {
        await interactor.set([1: page(1, of: 2), 2: page(2, of: 2, "a")])

        await search("cats")

        await assertPages([1, 2])
        XCTAssertEqual(states, [.idle, .loading, .loaded(savedReason: nil)])
    }

    func testOnlyEmptyPages_stopAfterThreeAndAsk() async {
        await interactor.set(Dictionary(uniqueKeysWithValues: (1...9).map { ($0, page($0, of: 9)) }))

        await search("cats")

        await assertPages([1, 2, 3, 4])
        XCTAssertEqual(states.last, .canLoadMore)
    }

    // MARK: - Connection
    func testConnectionReturns_refreshesSavedPhotosAndKeepsTheOthers() async {
        await interactor.set([1: .success(.stub(1, of: 1, ids: ["a", "b", "c"], savedReason: .offline))])
        sut.start()
        await search("cats")
        await interactor.set([1: page(1, of: 5, "new", "a")])

        connectivity.continuation.yield(true)
        await waitUntil { self.states.last == .loaded(savedReason: nil) }

        XCTAssertEqual(shownIDs, ["new", "a", "b", "c"], "The list must not get shorter while it is on screen")
    }

    func testConnectionReturns_whenRefreshFails_keepsSavedPhotos() async {
        await interactor.set([1: .success(.stub(1, of: 1, ids: ["a"], savedReason: .offline))])
        sut.start()
        await search("cats")
        await interactor.set([1: .failure(NetworkError.unknown)])

        connectivity.continuation.yield(true)
        while await interactor.pages.count < 2 { await Task.yield() }
        await finishLoading()

        XCTAssertEqual(shownIDs, ["a"])
        XCTAssertEqual(states.last, .loaded(savedReason: .offline))
    }

    func testConnectionReturns_withFreshPhotos_doesNotReload() async {
        await interactor.set([1: page(1, of: 1, "a")])
        sut.start()
        await search("cats")

        connectivity.continuation.yield(true)
        for _ in 0..<50 { await Task.yield() }

        await assertPages([1])
    }
}
