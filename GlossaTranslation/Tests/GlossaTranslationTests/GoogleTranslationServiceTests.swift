import XCTest
import Foundation
@testable import GlossaTranslation

final class GoogleTranslationServiceTests: XCTestCase {
    func testEmptyInputReturnsEmptyWithoutNetworkRequest() async throws {
        let service = GoogleTranslationService(apiKey: "test-key", session: makeSession(status: 200, body: "{}"))

        let result = try await service.translateHTML([], to: "es")

        XCTAssertEqual(result, [])
    }

    func testMissingAPIKeyIsRejectedBeforeNetworkRequest() async {
        let service = GoogleTranslationService(apiKey: "", session: makeSession(status: 200, body: "{}"))

        do {
            _ = try await service.translateHTML(["hello"], to: "es")
            XCTFail("Expected an invalid API key error")
        } catch {
            XCTAssertEqual(error as? TranslationError, .invalidAPIKey)
        }
    }

    func testSuccessfulResponseReturnsTranslatedSnippetsInOrder() async throws {
        let body = #"{"data":{"translations":[{"translatedText":"hola"},{"translatedText":"adios"}]}}"#
        let service = GoogleTranslationService(apiKey: "test-key", session: makeSession(status: 200, body: body))

        let result = try await service.translateHTML(["hello", "goodbye"], to: "es")

        XCTAssertEqual(result, ["hola", "adios"])
    }

    func testUnauthorizedResponseMapsToInvalidAPIKey() async {
        let service = GoogleTranslationService(apiKey: "bad-key", session: makeSession(status: 401, body: "{}"))

        do {
            _ = try await service.translateHTML(["hello"], to: "es")
            XCTFail("Expected an invalid API key error")
        } catch {
            XCTAssertEqual(error as? TranslationError, .invalidAPIKey)
        }
    }

    private func makeSession(status: Int, body: String) -> URLSession {
        StubURLProtocol.statusCode = status
        StubURLProtocol.responseBody = Data(body.utf8)
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [StubURLProtocol.self]
        return URLSession(configuration: configuration)
    }
}

private final class StubURLProtocol: URLProtocol {
    static var statusCode = 200
    static var responseBody = Data()

    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        let response = HTTPURLResponse(
            url: request.url!,
            statusCode: Self.statusCode,
            httpVersion: "HTTP/1.1",
            headerFields: ["Content-Type": "application/json"]
        )!
        client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: Self.responseBody)
        client?.urlProtocolDidFinishLoading(self)
    }

    override func stopLoading() {}
}
