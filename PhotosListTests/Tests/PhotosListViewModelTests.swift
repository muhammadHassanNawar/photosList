//
//  PhotosListViewModelTests.swift
//  PhotosListTests
//
//  Created by Mohamed Hassan Nawar on 18/05/2022.
//

import XCTest
@testable import PhotosList

@MainActor
final class PhotosListViewModelTests: PhotosListViewModelTestCase {
    // MARK: - Search
    func testSearch_showsLoadingThenPhotos() async {
        await interactor.set([1: page(1, of: 1, "a", "b")])

        await search("cats")

        XCTAssertEqual(states, [.idle, .loading, .loaded(savedReason: nil)])
        XCTAssertEqual(shownIDs, ["a", "b"])
    }

    func testSearch_trimsTheText() async {
        await interactor.set([1: page(1, of: 1, "a")])

        await search("  cats \n")

        let searches = await interactor.searches
        XCTAssertEqual(searches.map(\.text), ["cats"])
    }

    func testSearch_withBlankText_doesNothing() async {
        await search("   ")

        let searches = await interactor.searches
        XCTAssertEqual(states, [.idle])
        XCTAssertTrue(searches.isEmpty)
    }

    func testSearch_withoutResults_showsEmptyState() async {
        await interactor.set([1: page(1, of: 0)])

        await search("zzz")

        XCTAssertEqual(states.last, .empty(text: "zzz"))
    }

    func testSearch_whenItFails_showsTheMessage() async {
        let error = NetworkError.service(message: "Invalid API Key")
        await interactor.set([1: .failure(error)])

        await search("cats")

        XCTAssertEqual(states.last, .failed(.firstPage(error)))
    }

    func testSearch_withSavedPhotos_keepsTheReason() async {
        await interactor.set([1: .success(.stub(1, of: 1, ids: ["a"], savedReason: .timedOut))])

        await search("cats")

        XCTAssertEqual(states.last, .loaded(savedReason: .timedOut))
    }

    func testNewSearch_replacesPreviousPhotos() async {
        await interactor.set([1: page(1, of: 1, "a", "b")])
        await search("cats")
        await interactor.set([1: page(1, of: 1, "c")])

        await search("dogs")

        XCTAssertEqual(shownIDs, ["c"])
    }

    func testRetry_repeatsTheSameSearch() async {
        await interactor.set([1: .failure(NetworkError.timedOut)])
        await search("cats")
        await interactor.set([1: page(1, of: 1, "a")])

        sut.retrySearch()
        await finishLoading()

        let searches = await interactor.searches
        XCTAssertEqual(searches.map(\.text), ["cats", "cats"])
        XCTAssertEqual(states.last, .loaded(savedReason: nil))
    }

    // MARK: - Out-of-date answers
    func testNewSearchWhileLoading_ignoresTheOlderAnswer() async {
        let interactor = SuspendingInteractor()
        makeSUT(interactor: interactor)

        sut.search(for: "cats")
        let catsTask = sut.loadTask
        await interactor.waitForRequest("cats")
        sut.search(for: "dogs")
        let dogsTask = sut.loadTask
        await interactor.waitForRequest("dogs")
        await interactor.answer("dogs", with: .stub(1, of: 1, ids: ["dog"]))
        await dogsTask?.value
        await interactor.answer("cats", with: .stub(1, of: 1, ids: ["cat"]))
        await catsTask?.value

        XCTAssertEqual(shownIDs, ["dog"])
    }

    func testCancelWhileLoading_ignoresTheAnswer() async {
        let interactor = SuspendingInteractor()
        makeSUT(interactor: interactor)

        sut.search(for: "cats")
        let task = sut.loadTask
        await interactor.waitForRequest("cats")
        sut.cancelSearch()
        await interactor.answer("cats", with: .stub(1, of: 1, ids: ["cat"]))
        await task?.value

        XCTAssertEqual(shownIDs, [])
        XCTAssertEqual(states.last, .idle)
    }

    // MARK: - Filters
    func testApplyingFilters_repeatsTheSearchWithThem() async {
        await interactor.set([1: page(1, of: 1, "a")])
        await search("cats")
        let filters = PhotoFilters(license: .publicDomain, orientation: .square)

        sut.apply(filters)
        await finishLoading()

        let searches = await interactor.searches
        XCTAssertEqual(searches.last, PhotoSearch(text: "cats", filters: filters))
    }

    func testApplyingFilters_beforeASearch_onlyRemembersThem() async {
        await interactor.set([1: page(1, of: 1, "a")])
        sut.apply(PhotoFilters(size: .small))
        await assertPages([])

        await search("cats")

        let searches = await interactor.searches
        XCTAssertEqual(searches.last?.filters.size, .small)
    }

    // MARK: - Recent searches
    func testSearches_areRememberedMostRecentFirst() async {
        await interactor.set([1: page(1, of: 1, "a")])

        await search("cats")
        await search("dogs")

        XCTAssertEqual(recentSearches.map(\.text), ["dogs", "cats"])
    }

    func testRepeatingARecentSearch_restoresItsFilters() async {
        await interactor.set([1: page(1, of: 1, "a")])
        let recent = PhotoSearch(text: "cats", filters: PhotoFilters(orientation: .portrait))

        sut.repeatSearch(recent)
        await finishLoading()

        let searches = await interactor.searches
        XCTAssertEqual(searches, [recent])
        XCTAssertEqual(sut.filters, recent.filters)
    }

    func testDeletingRecentSearches_removesOneOrAll() async {
        await interactor.set([1: page(1, of: 1, "a")])
        for text in ["cats", "dogs", "birds"] { await search(text) }

        sut.deleteRecentSearch(PhotoSearch(text: "dogs"))
        await finishLoading()
        XCTAssertEqual(recentSearches.map(\.text), ["birds", "cats"])

        sut.deleteAllRecentSearches()
        await finishLoading()
        XCTAssertEqual(recentSearches, [])
    }

    // MARK: - Saved data
    func testDamagedData_isReportedOnce() async {
        makeSUT(interactor: interactor, savedData: [MockDamage(isDamaged: true), MockDamage(isDamaged: true)])

        sut.start()
        await waitUntil { !self.notices.isEmpty }

        XCTAssertEqual(notices, [Texts.damagedData])
        XCTAssertTrue(tracker.events.contains(.foundDamagedData))
    }

    // MARK: - Selection and events
    func testSelectPhoto_showsItAmongTheOthers() async {
        await interactor.set([1: page(1, of: 1, "a", "b")])
        await search("cats")

        sut.didSelectPhoto(at: 1)
        sut.didSelectPhoto(at: 7)

        XCTAssertEqual(wireframe.shown.count, 1, "An index out of range is ignored")
        XCTAssertEqual(wireframe.shown.first?.ids, ["a", "b"])
        XCTAssertEqual(wireframe.shown.first?.index, 1)
    }

    func testEvents_neverContainTheSearchText() async {
        await interactor.set([1: .failure(NetworkError.service(message: "No results for secretword"))])

        await search("secretword")

        XCTAssertEqual(tracker.events, [.searched(hasFilters: false), .failed(reason: "service")])
        XCTAssertFalse("\(tracker.events)".contains("secretword"))
    }
}
