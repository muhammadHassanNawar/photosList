//
//  PhotosServiceTests.swift
//  PhotosListTests
//
//  Created by Mohamed Hassan Nawar on 19/05/2022.
//

import XCTest
@testable import PhotosList

final class PhotosServiceTests: XCTestCase {
    private let cats = PhotoSearch(text: "cats")

    // MARK: - Openverse
    func testOpenverse_decodesPhotosWithTheirCredit() async throws {
        let network = MockNetwork(try Fixture.data("Openverse_Valid"))

        let page = try await OpenversePhotosService(network: network).searchPhotos(cats, page: 2)

        XCTAssertEqual(page.totalPages, 12)
        XCTAssertEqual(page.photos.count, 2)
        let photo = try XCTUnwrap(page.photos.first)
        XCTAssertEqual(photo.title, "Mountains")
        XCTAssertEqual(photo.imageURL.absoluteString, "https://live.staticflickr.com/7539/16129656628_ddd1db38c2_b.jpg")
        XCTAssertEqual(photo.thumbnailURL?.host, "api.openverse.org")
        XCTAssertEqual(photo.creator, "Kamil Porembiński")
        XCTAssertEqual(photo.creatorURL?.absoluteString, "https://www.flickr.com/photos/22178197@N00")
        XCTAssertEqual(photo.pageURL?.absoluteString, "https://www.flickr.com/photos/22178197@N00/16129656628")
        XCTAssertEqual(photo.license, License(name: "CC BY-SA 2.0",
                                              url: URL(string: "https://creativecommons.org/licenses/by-sa/2.0/")))
    }

    func testOpenverse_missingData_doesNotFailThePage() async throws {
        let network = MockNetwork(try Fixture.data("Openverse_Valid"))

        let page = try await OpenversePhotosService(network: network).searchPhotos(cats, page: 1)

        let photo = try XCTUnwrap(page.photos.last)
        XCTAssertEqual(photo.title, "")
        XCTAssertNil(photo.creator)
        XCTAssertNil(photo.creatorURL)
        XCTAssertNil(photo.license)
    }

    func testOpenverse_sendsTheFilters() async throws {
        let network = MockNetwork(try Fixture.data("Openverse_Valid"))
        let service = OpenversePhotosService(network: network)
        let filters = PhotoFilters(license: .publicDomain, orientation: .portrait, size: .small)

        _ = try await service.searchPhotos(PhotoSearch(text: "cats", filters: filters), page: 3)
        _ = try await service.searchPhotos(PhotoSearch(text: "cats", filters: PhotoFilters(size: .large)), page: 1)

        let requests = await network.endpoints.map(\.parameters)
        XCTAssertEqual(requests[0], ["q": "cats", "page": "3", "page_size": "20", "source": "flickr",
                                     "license": "cc0,pdm", "aspect_ratio": "tall", "size": "small"])
        XCTAssertNil(requests[1]["source"], "Openverse has no large photos from Flickr")
        XCTAssertEqual(requests[1]["size"], "large")
    }

    // MARK: - Wikimedia Commons
    func testCommons_decodesPhotosInOrderWithTheirCredit() async throws {
        let network = MockNetwork(try Fixture.data("Commons_Valid"))

        let page = try await CommonsPhotosService(network: network).searchPhotos(cats, page: 1)

        XCTAssertEqual(page.photos.map(\.title), ["Himalayas, Ama Dablam, Nepal", "Everest, Himalayas"])
        XCTAssertTrue(page.hasNextPage)
        let photo = try XCTUnwrap(page.photos.first)
        XCTAssertEqual(photo.id, "commons-125216708")
        XCTAssertEqual(photo.creator, "Vyacheslav Argenberg")
        XCTAssertEqual(photo.creatorURL?.absoluteString, "https://commons.wikimedia.org/wiki/User:Argenberg")
        XCTAssertEqual(photo.license?.name, "CC BY 4.0")
        XCTAssertEqual(photo.imageURL.absoluteString.contains("/1280px-"), true, "The original can be very large")
        XCTAssertEqual(photo.thumbnailURL?.absoluteString.contains("/960px-"), true)
    }

    func testCommons_nothingFound_isAnEmptyLastPage() async throws {
        let network = MockNetwork(Data(#"{"batchcomplete": true}"#.utf8))

        let page = try await CommonsPhotosService(network: network).searchPhotos(cats, page: 1)

        XCTAssertEqual(page.photos, [])
        XCTAssertFalse(page.hasNextPage)
    }

    func testCommons_whenBusy_triesAgain() async throws {
        let busy = try Fixture.data("Commons_Busy")
        let network = MockNetwork(busy, busy, try Fixture.data("Commons_Valid"))

        let page = try await CommonsPhotosService(network: network, retryDelays: [0, 0]).searchPhotos(cats, page: 1)

        XCTAssertEqual(page.photos.count, 2)
    }

    func testCommons_whenAlwaysBusy_isATemporaryServerProblem() async throws {
        let network = MockNetwork(try Fixture.data("Commons_Busy"))
        do {
            _ = try await CommonsPhotosService(network: network, retryDelays: [0]).searchPhotos(cats, page: 1)
            XCTFail("Expected an error")
        } catch {
            XCTAssertEqual(error as? NetworkError, .server(statusCode: 503))
        }
    }

    func testCommons_filtersShapeItself() async throws {
        let network = MockNetwork(try Fixture.data("Commons_Valid"))
        let service = CommonsPhotosService(network: network)
        let portrait = PhotoSearch(text: "cats", filters: PhotoFilters(license: .publicDomain, orientation: .portrait))

        let page = try await service.searchPhotos(portrait, page: 2)

        let parameters = await network.endpoints[0].parameters
        XCTAssertEqual(page.photos, [], "Both photos in the answer are landscape")
        XCTAssertTrue(page.hasNextPage)
        XCTAssertEqual(parameters["gsroffset"], "20")
        XCTAssertEqual(parameters["gsrsearch"], "cats filetype:bitmap filemime:jpeg haslicense:unrestricted")
    }

    func testHTMLText_keepsWordsAndSafeLinksOnly() {
        XCTAssertEqual(HTMLText("<b>A &amp; B</b><br>C").text, "A & B C")
        XCTAssertEqual(HTMLText("&amp;lt;").text, "&lt;")
        XCTAssertNil(HTMLText("<a href=\"javascript:alert(1)\">x</a>").firstLink)
        XCTAssertEqual(HTMLText("<a href=\"//example.com/a?b&amp;c\">x</a>").firstLink?.absoluteString,
                       "https://example.com/a?b&c")
    }

    // MARK: - Fallback
    func testFallback_movesToTheBackupWhenTheLimitIsReached() async throws {
        let (primary, backup) = (MockPhotosService(), MockPhotosService())
        let sut = FallbackPhotosService(primary: primary, backup: backup)
        await primary.set(.success(.stub(1, of: 12, ids: ["a"])))
        await backup.set(.success(.stub(1, of: 2, ids: ["b"])))
        _ = try await sut.searchPhotos(cats, page: 1)
        await primary.set(.failure(NetworkError.rateLimited))

        let second = try await sut.searchPhotos(cats, page: 2)
        let third = try await sut.searchPhotos(cats, page: 3)

        let primaryPages = await primary.pages
        let backupPages = await backup.pages
        XCTAssertEqual(second.photos.map(\.id), ["b"])
        XCTAssertEqual(second.totalPages, 3)
        XCTAssertEqual(third.page, 3)
        XCTAssertEqual(primaryPages, [1, 2], "The first service is not asked again for this search")
        XCTAssertEqual(backupPages, [1, 2], "The backup starts at its own first page")
    }

    func testFallback_otherErrors_stayWithTheFirstService() async throws {
        let (primary, backup) = (MockPhotosService(), MockPhotosService())
        await primary.set(.failure(NetworkError.offline))
        do {
            _ = try await FallbackPhotosService(primary: primary, backup: backup).searchPhotos(cats, page: 1)
            XCTFail("Expected an error")
        } catch {
            XCTAssertEqual(error as? NetworkError, .offline)
        }
        let backupPages = await backup.pages
        XCTAssertEqual(backupPages, [])
    }

    // MARK: - Flickr
    func testFlickr_decodesPhotos() async throws {
        let network = MockNetwork(try Fixture.data("Flickr_Valid"))

        let page = try await FlickrPhotosService(apiKey: "key", network: network).searchPhotos(cats, page: 1)

        let parameters = await network.endpoints[0].parameters
        XCTAssertEqual(page.totalPages, 8023)
        XCTAssertEqual(page.photos.count, 20)
        XCTAssertEqual(page.photos.first?.imageURL.absoluteString,
                       "https://live.staticflickr.com/65535/52081125668_ff7636b9b6.jpg")
        XCTAssertEqual(parameters["api_key"], "key")
    }

    func testFlickr_failureWithStatus200_throwsItsMessage() async throws {
        let network = MockNetwork(try Fixture.data("Flickr_Failure"))
        do {
            _ = try await FlickrPhotosService(apiKey: "key", network: network).searchPhotos(PhotoSearch(text: ""), page: 1)
            XCTFail("Expected an error")
        } catch NetworkError.service(let message) {
            XCTAssertTrue(message.hasPrefix("Parameterless searches"))
        }
    }

    // MARK: - Factory
    func testFactory_usesFlickrOnlyWhenADeveloperSetsAKey() {
        let network = MockNetwork(Data())

        XCTAssertTrue(PhotosServiceFactory.make(flickrAPIKey: nil, network: network) is FallbackPhotosService)
        XCTAssertTrue(PhotosServiceFactory.make(flickrAPIKey: " ", network: network) is FallbackPhotosService)
        XCTAssertTrue(PhotosServiceFactory.make(flickrAPIKey: "key", network: network) is FlickrPhotosService)
    }
}
