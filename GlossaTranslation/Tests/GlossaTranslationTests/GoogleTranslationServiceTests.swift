import Foundation
import Testing
@testable import GlossaTranslation

#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

// Unit tests for GoogleTranslationService.translateHTML(_:to:)  (FR11, NFR3)
// No real network is used: a fake URLProtocol answers every request.

/// Answers requests with whatever `handler` returns, so tests never touch the internet.
final class StubURLProtocol: URLProtocol {
    typealias Handler = (URLRequest) throws -> (HTTPURLResponse, Data)

    private static let lock = NSLock()
    private static var storedHandler: Handler?

    static var handler: Handler? {
        get { lock.lock(); defer { lock.unlock() }; return storedHandler }
        set { lock.lock(); defer { lock.unlock() }; storedHandler = newValue }
    }

    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        guard let handler = StubURLProtocol.handler else {
            client?.urlProtocol(self, didFailWithError: URLError(.unknown))
            return
        }
        do {
            let (response, data) = try handler(request)
            client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
            client?.urlProtocol(self, didLoad: data)
            client?.urlProtocolDidFinishLoading(self)
        } catch {
            client?.urlProtocol(self, didFailWithError: error)
        }
    }

    override func stopLoading() {}
}

/// Remembers the requests the service sent.
final class RequestRecorder: @unchecked Sendable {
    private let lock = NSLock()
    private var stored: [(request: URLRequest, body: Data)] = []

    func add(_ request: URLRequest) {
        var body = request.httpBody ?? Data()
        if body.isEmpty, let stream = request.httpBodyStream {
            stream.open()
            defer { stream.close() }
            var buffer = [UInt8](repeating: 0, count: 4096)
            while stream.hasBytesAvailable {
                let read = stream.read(&buffer, maxLength: buffer.count)
                if read <= 0 { break }
                body.append(buffer, count: read)
            }
        }
        lock.lock(); defer { lock.unlock() }
        stored.append((request, body))
    }

    var all: [(request: URLRequest, body: Data)] {
        lock.lock(); defer { lock.unlock() }
        return stored
    }
}

// The fake URLProtocol is shared, so these tests run one at a time.
@Suite("GoogleTranslationService.translateHTML", .serialized)
struct GoogleTranslationServiceTests {

    // MARK: helpers

    private func makeService(apiKey: String = "test-key") -> GoogleTranslationService {
        let config = URLSessionConfiguration.ephemeral
        config.protocolClasses = [StubURLProtocol.self]
        return GoogleTranslationService(apiKey: apiKey, session: URLSession(configuration: config))
    }

    private func reply(_ status: Int, _ json: String) -> (HTTPURLResponse, Data) {
        let response = HTTPURLResponse(
            url: GoogleTranslationService.endpoint,
            statusCode: status,
            httpVersion: "HTTP/1.1",
            headerFields: ["Content-Type": "application/json"]
        )!
        return (response, Data(json.utf8))
    }

    private func okJSON(_ texts: [String]) -> String {
        let items = texts.map { "{\"translatedText\":\"\($0)\"}" }.joined(separator: ",")
        return "{\"data\":{\"translations\":[\(items)]}}"
    }

    /// Installs a stub that records requests and answers with `status` and `json`.
    private func stub(_ status: Int, _ json: String) -> RequestRecorder {
        let recorder = RequestRecorder()
        StubURLProtocol.handler = { request in
            recorder.add(request)
            return self.reply(status, json)
        }
        return recorder
    }

    private func thrownError(_ work: () async throws -> Void) async -> TranslationError? {
        do {
            try await work()
            return nil
        } catch {
            return error as? TranslationError
        }
    }

    private func isNetwork(_ error: TranslationError?) -> Bool {
        if case .network = error { return true }
        return false
    }

    // MARK: successful requests

    @Test("Returns the translations in the same order as the snippets")
    func returnsTranslationsInOrder() async throws {
        defer { StubURLProtocol.handler = nil }
        _ = stub(200, okJSON(["Hola", "Adiós"]))

        let result = try await makeService().translateHTML(["Hello", "Goodbye"], to: "es")

        #expect(result == ["Hola", "Adiós"])
    }

    @Test("Sends a POST to the Google endpoint over HTTPS, with no key in the URL")
    func sendsPostToHttpsEndpointWithoutKeyInURL() async throws {
        defer { StubURLProtocol.handler = nil }
        let recorder = stub(200, okJSON(["Hola"]))

        _ = try await makeService().translateHTML(["Hello"], to: "es")

        let sent = try #require(recorder.all.first).request
        #expect(sent.httpMethod == "POST")
        #expect(sent.url == GoogleTranslationService.endpoint)
        #expect(sent.url?.scheme == "https")
        #expect(sent.url?.query == nil)
    }

    @Test("Sends the API key in the X-goog-api-key header and JSON content type")
    func sendsKeyInHeader() async throws {
        defer { StubURLProtocol.handler = nil }
        let recorder = stub(200, okJSON(["Hola"]))

        _ = try await makeService(apiKey: "secret-123").translateHTML(["Hello"], to: "es")

        let sent = try #require(recorder.all.first).request
        #expect(sent.value(forHTTPHeaderField: "X-goog-api-key") == "secret-123")
        #expect(sent.value(forHTTPHeaderField: "Content-Type") == "application/json")
    }

    @Test("Request body has q, target and format html, and no source")
    func requestBodyContainsExpectedFields() async throws {
        defer { StubURLProtocol.handler = nil }
        let recorder = stub(200, okJSON(["Hola", "Adiós"]))

        _ = try await makeService().translateHTML(["Hello", "Goodbye"], to: "es")

        let body = try #require(recorder.all.first).body
        let json = try #require(try JSONSerialization.jsonObject(with: body) as? [String: Any])
        #expect(json["q"] as? [String] == ["Hello", "Goodbye"])
        #expect(json["target"] as? String == "es")
        #expect(json["format"] as? String == "html")
        #expect(json["source"] == nil)
    }

    // MARK: requests that should not reach the network

    @Test("An empty API key fails with invalidAPIKey and sends nothing")
    func emptyKeyFailsWithoutRequest() async {
        defer { StubURLProtocol.handler = nil }
        let recorder = stub(200, okJSON(["x"]))

        let error = await thrownError { _ = try await makeService(apiKey: "").translateHTML(["Hello"], to: "es") }

        #expect(error == .invalidAPIKey)
        #expect(recorder.all.isEmpty)
    }

    @Test("An empty snippet list returns an empty list and sends nothing")
    func emptySnippetsReturnsEmptyWithoutRequest() async throws {
        defer { StubURLProtocol.handler = nil }
        let recorder = stub(200, okJSON([]))

        let result = try await makeService().translateHTML([], to: "es")

        #expect(result.isEmpty)
        #expect(recorder.all.isEmpty)
    }

    // MARK: error responses

    @Test("HTTP 401 and 403 are reported as invalidAPIKey", arguments: [401, 403])
    func authStatusMeansInvalidKey(status: Int) async {
        defer { StubURLProtocol.handler = nil }
        _ = stub(status, "{}")

        let error = await thrownError { _ = try await makeService().translateHTML(["Hello"], to: "es") }

        #expect(error == .invalidAPIKey)
    }

    @Test("Other HTTP errors become a service error with the server's message")
    func serverErrorKeepsStatusAndMessage() async {
        defer { StubURLProtocol.handler = nil }
        _ = stub(500, "{\"error\":{\"message\":\"Backend Error\"}}")

        let error = await thrownError { _ = try await makeService().translateHTML(["Hello"], to: "es") }

        #expect(error == .service(statusCode: 500, message: "Backend Error"))
    }

    @Test("A 400 error that mentions the API key is reported as invalidAPIKey")
    func badKeyMessageMeansInvalidKey() async {
        defer { StubURLProtocol.handler = nil }
        _ = stub(400, "{\"error\":{\"message\":\"API key not valid. Please pass a valid API key.\"}}")

        let error = await thrownError { _ = try await makeService().translateHTML(["Hello"], to: "es") }

        #expect(error == .invalidAPIKey)
    }

    @Test("An error body that is not JSON gives the message \"Unknown error\"")
    func unreadableErrorBodyIsUnknownError() async {
        defer { StubURLProtocol.handler = nil }
        _ = stub(429, "Too many requests")

        let error = await thrownError { _ = try await makeService().translateHTML(["Hello"], to: "es") }

        #expect(error == .service(statusCode: 429, message: "Unknown error"))
    }

    // MARK: network failures

    @Test("A timed-out request is reported as timeout")
    func timedOutIsTimeout() async {
        defer { StubURLProtocol.handler = nil }
        StubURLProtocol.handler = { _ in throw URLError(.timedOut) }

        let error = await thrownError { _ = try await makeService().translateHTML(["Hello"], to: "es") }

        #expect(error == .timeout)
    }

    @Test("Other connection failures are reported as network errors")
    func otherURLErrorIsNetwork() async {
        defer { StubURLProtocol.handler = nil }
        StubURLProtocol.handler = { _ in throw URLError(.notConnectedToInternet) }

        let error = await thrownError { _ = try await makeService().translateHTML(["Hello"], to: "es") }

        #expect(isNetwork(error))
    }

    // MARK: bad responses

    @Test("A 200 response that is not valid JSON is invalidResponse")
    func invalidJSONIsInvalidResponse() async {
        defer { StubURLProtocol.handler = nil }
        _ = stub(200, "not json at all")

        let error = await thrownError { _ = try await makeService().translateHTML(["Hello"], to: "es") }

        #expect(error == .invalidResponse)
    }

    @Test("A response with the wrong number of translations is invalidResponse")
    func countMismatchIsInvalidResponse() async {
        defer { StubURLProtocol.handler = nil }
        _ = stub(200, okJSON(["Hola"]))

        let error = await thrownError { _ = try await makeService().translateHTML(["Hello", "Goodbye"], to: "es") }

        #expect(error == .invalidResponse)
    }
}
