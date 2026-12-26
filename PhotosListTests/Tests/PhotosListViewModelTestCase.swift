//
//  PhotosListViewModelTestCase.swift
//  PhotosListTests
//
//  Created by Mohamed Hassan Nawar on 18/05/2022.
//

import Combine
import XCTest
@testable import PhotosList

/// Shared setup of the tests of `PhotosListViewModel`. Has no tests of its own.
@MainActor
class PhotosListViewModelTestCase: XCTestCase {
    var interactor: MockInteractor!
    var wireframe: MockListWireframe!
    var connectivity: MockConnectivity!
    var tracker: MockTracker!
    var recents: RecentSearchesStore!
    var directory: URL!
    var sut: PhotosListViewModel!
    var states: [PhotosListState] = []
    var notices: [String] = []
    var recentSearches: [PhotoSearch] = []
    var cancellables = Set<AnyCancellable>()

    override func setUp() async throws {
        directory = .temporaryTestDirectory()
        interactor = MockInteractor()
        wireframe = MockListWireframe()
        connectivity = MockConnectivity()
        tracker = MockTracker()
        recents = RecentSearchesStore(fileURL: directory.appendingPathComponent("recents.json"))
        makeSUT(interactor: interactor)
    }

    override func tearDown() async throws {
        cancellables = []
        sut = nil
        try? FileManager.default.removeItem(at: directory)
    }

    var shownIDs: [String] { sut.cellModels.map(\.id) }

    func makeSUT(interactor: PhotosListInteractorProtocol, savedData: [DamageReporting] = []) {
        cancellables = []
        states = []
        sut = PhotosListViewModel(dependencies: .init(interactor: interactor, wireframe: wireframe,
                                                      recentSearches: recents, connectivity: connectivity,
                                                      tracker: tracker, savedData: savedData))
        sut.statePublisher.sink { [weak self] in self?.states.append($0) }.store(in: &cancellables)
        sut.noticePublisher.sink { [weak self] in self?.notices.append($0) }.store(in: &cancellables)
        sut.recentSearchesPublisher.sink { [weak self] in self?.recentSearches = $0 }.store(in: &cancellables)
    }

    func search(_ text: String) async {
        sut.search(for: text)
        await finishLoading()
    }

    func display(_ index: Int) async {
        sut.willDisplayPhoto(at: index)
        await finishLoading()
    }

    /// One load can start the next, so this waits until none is left.
    func finishLoading() async {
        while let task = sut.loadTask {
            await task.value
        }
        await sut.recentSearchesTask?.value
    }

    func waitUntil(_ condition: () -> Bool) async {
        for _ in 0..<10_000 where !condition() { await Task.yield() }
        XCTAssertTrue(condition(), "Timed out")
    }

    func page(_ page: Int, of total: Int, _ ids: String...) -> Result<PhotosPage, Error> {
        .success(.stub(page, of: total, ids: ids))
    }

    func assertPages(_ expected: [Int], _ message: String = "", line: UInt = #line) async {
        let pages = await interactor.pages
        XCTAssertEqual(pages, expected, message, line: line)
    }
}
