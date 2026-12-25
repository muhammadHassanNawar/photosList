//
//  PhotosServiceTests.swift
//  PhotosListTests
//
//  Created by Mohamed Hassan Nawar on 19/05/2022.
//

import XCTest
@testable import PhotosList

final class PhotosServiceTests: XCTestCase {
    // MARK: - Openverse
    func testOpenverse_decodesPhotos() async throws {
        let network = MockNetwork(data: try Fixture.data("Openverse_Valid"))

        let page = try await OpenversePhotosService(network: network).searchPhotos(query: "cats", page: 2)

        XCTAssertEqual(page.totalPages, 12)
        XCTAssertEqual(page.photos.count, 2)
        XCTAssertEqual(page.photos.first?.title, "Cat bliss")
        XCTAssertEqual(page.photos.first?.imageURL.absoluteString,
                       "https://live.staticflickr.com/2706/5840168826_486f364c6c_b.jpg")
        XCTAssertEqual(page.photos.last?.title, "", "A null title must not fail the whole page")
        XCTAssertEqual(network.endpoint?.parameters["q"], "cats")
        XCTAssertEqual(network.endpoint?.parameters["page"], "2")
    }

    // MARK: - Flickr
    func testFlickr_decodesPhotos() async throws {
        let network = MockNetwork(data: try Fixture.data("Flickr_Valid"))

        let page = try await FlickrPhotosService(apiKey: "key", network: network).searchPhotos(query: "cats", page: 1)

        XCTAssertEqual(page.totalPages, 8023)
        XCTAssertEqual(page.photos.count, 20)
        XCTAssertEqual(page.photos.first?.imageURL.absoluteString,
                       "https://live.staticflickr.com/65535/52081125668_ff7636b9b6.jpg")
        XCTAssertEqual(network.endpoint?.parameters["api_key"], "key")
    }

    func testFlickr_failureWithStatus200_throwsItsMessage() async throws {
        let network = MockNetwork(data: try Fixture.data("Flickr_Failure"))
        do {
            _ = try await FlickrPhotosService(apiKey: "key", network: network).searchPhotos(query: "", page: 1)
            XCTFail("Expected an error")
        } catch NetworkError.service(let message) {
            XCTAssertTrue(message.hasPrefix("Parameterless searches"))
        }
    }

    // MARK: - Factory
    func testFactory_usesFlickrOnlyWhenAKeyIsConfigured() {
        let network = MockNetwork(data: Data())

        XCTAssertTrue(PhotosServiceFactory.make(flickrAPIKey: nil, network: network) is OpenversePhotosService)
        XCTAssertTrue(PhotosServiceFactory.make(flickrAPIKey: " ", network: network) is OpenversePhotosService)
        XCTAssertTrue(PhotosServiceFactory.make(flickrAPIKey: "key", network: network) is FlickrPhotosService)
    }

    // MARK: - Errors
    func testNetworkError_mapping() {
        XCTAssertEqual(NetworkError(URLError(.notConnectedToInternet)), .offline)
        XCTAssertEqual(NetworkError(URLError(.badURL)), .unknown)
        XCTAssertEqual(NetworkError(statusCode: 429), .rateLimited)
        XCTAssertEqual(NetworkError(statusCode: 500), .server(statusCode: 500))
    }
}
