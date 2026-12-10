import Foundation
import XCTest
@testable import GlossaTranslation

final class OpenAITranslationServiceTests: XCTestCase {
    private func response(_ translations: [String], finish: String = "stop") throws -> Data {
        let content = try JSONSerialization.data(withJSONObject: ["translations": translations])
        return try JSONSerialization.data(withJSONObject: ["choices": [["finish_reason": finish, "message": ["content": String(decoding: content, as: UTF8.self)]]]])
    }

    func testRequestUsesHTTPSAndSeparateAuthorization() throws {
        let service = OpenAITranslationService(apiKey: "test-key")
        let request = try service.makeRequest(["Hello", "Goodbye"], to: "pt")
        XCTAssertEqual(request.url?.absoluteString, "https://api.openai.com/v1/chat/completions")
        XCTAssertEqual(request.value(forHTTPHeaderField: "Authorization"), "Bearer test-key")
        XCTAssertEqual(request.timeoutInterval, 5)
        let data = try XCTUnwrap(request.httpBody)
        let body = try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: Any])
        XCTAssertEqual(body["model"] as? String, "gpt-4.1-mini")
        XCTAssertEqual(body["store"] as? Bool, false)
        let messages = try XCTUnwrap(body["messages"] as? [[String: String]])
        let input = try XCTUnwrap(messages.last?["content"])
        let payload = try XCTUnwrap(JSONSerialization.jsonObject(with: Data(input.utf8)) as? [String: Any])
        XCTAssertEqual(payload["targetLanguage"] as? String, "pt")
        XCTAssertEqual(payload["snippets"] as? [String], ["Hello", "Goodbye"])
        XCTAssertFalse(String(decoding: data, as: UTF8.self).contains("test-key"))
    }
    func testResponsePreservesOrder() throws {
        XCTAssertEqual(try OpenAITranslationService.decode(response(["Olá", "Adeus"]), snippets: ["Hello", "Goodbye"]), ["Olá", "Adeus"])
    }
    func testWrongCountRejected() throws {
        XCTAssertThrowsError(try OpenAITranslationService.decode(response(["Olá"]), snippets: ["Hello", "Goodbye"]))
    }
    func testTruncatedResponseRejected() throws {
        XCTAssertThrowsError(try OpenAITranslationService.decode(response(["Olá"], finish: "length"), snippets: ["Hello"]))
    }
    func testProtectedTermsPreserved() throws {
        let term = #"<span class="notranslate">Link</span>"#
        let original = "Hello \(term)"
        let translated = "Olá \(term)"
        XCTAssertEqual(try OpenAITranslationService.decode(response([translated]), snippets: [original]), [translated])
        XCTAssertThrowsError(try OpenAITranslationService.decode(response(["Olá Link"]), snippets: [original]))
    }
    func testEmptyInputDoesNotCallNetwork() async throws {
        let output = try await OpenAITranslationService(apiKey: "test-key").translateHTML([], to: "es")
        XCTAssertEqual(output, [])
    }
}
