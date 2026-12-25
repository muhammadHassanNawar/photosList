//
//  AlamofireAdapter.swift
//  PhotosList
//
//  Created by Mohamed Hassan Nawar on 17/05/2022.
//

import Alamofire
import Foundation

final class AlamofireAdapter: NetworkingInterface {
    private let session: Session

    init(session: Session = .default) {
        self.session = session
    }

    func request<Response: Decodable>(_ endpoint: Endpoint) async throws -> Response {
        let response = await session
            .request(endpoint.url, parameters: endpoint.parameters)
            .validate()
            .serializingDecodable(Response.self, automaticallyCancelling: true)
            .response

        switch response.result {
        case .success(let value):
            return value
        case .failure(let error):
            throw Self.map(error)
        }
    }

    private static func map(_ error: AFError) -> Error {
        if error.isExplicitlyCancelledError {
            return CancellationError()
        }
        if let statusCode = error.responseCode {
            return NetworkError(statusCode: statusCode)
        }
        if let urlError = error.underlyingError as? URLError {
            return urlError.code == .cancelled ? CancellationError() : NetworkError(urlError)
        }
        return error.isResponseSerializationError ? NetworkError.invalidResponse : NetworkError.unknown
    }
}
