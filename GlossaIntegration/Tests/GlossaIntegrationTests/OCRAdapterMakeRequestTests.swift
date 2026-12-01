import Foundation
import Testing
import GlossaCapture
import GlossaTranslation
@testable import GlossaIntegration

/// Assignment 3: Unit tests for OCRTranslationAdapter.makeRequest().
@Suite("OCRTranslationAdapter.makeRequest")
struct OCRAdapterMakeRequestTests {

    // MARK: - Empty and Single-Line Results

    @Test("Empty OCR results return nil")
    func returnsNilForEmptyResult() {
        let result = OCRResult(lines: [])

        let request = OCRTranslationAdapter.makeRequest(
            from: result,
            targetLanguage: "en"
        )

        #expect(request == nil)
    }

    @Test("A single OCR line creates one translation item")
    func convertsSingleLine() throws {
        let line = RecognizedTextLine(
            text: "Hello World",
            screenRect: ScreenRect(x: 100, y: 200, width: 150, height: 30)
        )

        let result = OCRResult(lines: [line])

        let request = try #require(
            OCRTranslationAdapter.makeRequest(
                from: result,
                targetLanguage: "ja"
            )
        )

        try #require(request.items.count == 1)
        #expect(request.items[0].text == "Hello World")
    }

    // MARK: - Multiple-Line Results

    @Test("Multiple OCR lines preserve their original order")
    func preservesLineOrder() throws {
        let lines = ["First", "Second", "Third"].map { text in
            RecognizedTextLine(
                text: text,
                screenRect: ScreenRect(x: 100, y: 200, width: 150, height: 30)
            )
        }

        let result = OCRResult(lines: lines)

        let request = try #require(
            OCRTranslationAdapter.makeRequest(
                from: result,
                targetLanguage: "en"
            )
        )

        #expect(request.items.count == 3)
        #expect(request.items.map { $0.text } == ["First", "Second", "Third"])
    }

    @Test("Each translation item preserves its bounding box")
    func preservesBoundingBoxes() throws {
        let firstLine = RecognizedTextLine(
            text: "First",
            screenRect: ScreenRect(x: 100, y: 200, width: 150, height: 30)
        )

        let secondLine = RecognizedTextLine(
            text: "Second",
            screenRect: ScreenRect(x: -300, y: 400, width: 250, height: 50)
        )

        let result = OCRResult(
            lines: [firstLine, secondLine]
        )

        let request = try #require(
            OCRTranslationAdapter.makeRequest(
                from: result,
                targetLanguage: "en"
            )
        )

        try #require(request.items.count == 2)

        #expect(
            request.items[0].boundingBox ==
            CGRect(x: 100, y: 200, width: 150, height: 30)
        )

        #expect(
            request.items[1].boundingBox ==
            CGRect(x: -300, y: 400, width: 250, height: 50)
        )
    }

    @Test("Duplicate text at different locations is retained")
    func preservesDuplicateText() throws {
        let firstLine = RecognizedTextLine(
            text: "Hello",
            screenRect: ScreenRect(
                x: 100, y: 200, width: 150, height: 30
            )
        )

        let secondLine = RecognizedTextLine(
            text: "Hello",
            screenRect: ScreenRect(
                x: 300, y: 400, width: 150, height: 30
            )
        )

        let result = OCRResult(
            lines: [firstLine, secondLine]
        )

        let request = try #require(
            OCRTranslationAdapter.makeRequest(
                from: result,
                targetLanguage: "ja"
            )
        )

        try #require(request.items.count == 2)

        #expect(request.items[0].text == "Hello")
        #expect(request.items[1].text == "Hello")
        #expect(
            request.items[0].boundingBox !=
            request.items[1].boundingBox
        )
        #expect(request.items[0].id != request.items[1].id)
    }

    // MARK: - Target Language

    @Test(
        "Selected target language is preserved",
        arguments: ["en", "ja", "ko", "fr", "zh-CN"]
    )
    func preservesTargetLanguage(language: String) throws {
        let line = RecognizedTextLine(
            text: "Hello",
            screenRect: ScreenRect(x: 100, y: 200, width: 150, height: 30)
        )

        let result = OCRResult(lines: [line])

        let request = try #require(
            OCRTranslationAdapter.makeRequest(
                from: result,
                targetLanguage: language
            )
        )

        #expect(request.targetLanguage == language)
    }

    // MARK: - Edge Cases

    @Test("Empty and whitespace-only lines are preserved")
    func preservesEmptyAndWhitespaceLines() throws {
        let lines = ["", "   ", "\t\n"].map { text in
            RecognizedTextLine(
                text: text,
                screenRect: ScreenRect(x: 100, y: 200, width: 150, height: 30)
            )
        }

        let result = OCRResult(lines: lines)

        let request = try #require(
            OCRTranslationAdapter.makeRequest(
                from: result,
                targetLanguage: "en"
            )
        )

        #expect(request.items.count == 3)
        #expect(
            request.items.map { $0.text } ==
            ["", "   ", "\t\n"]
        )
    }

    @Test("Large OCR results are converted without data loss")
    func convertsLargeResult() throws {
        let expectedTexts = (0..<1000).map { index in
            "Line \(index)"
        }

        let lines = expectedTexts.map { text in
            RecognizedTextLine(
                text: text,
                screenRect: ScreenRect(
                    x: 100, y: 200, width: 150, height: 30
                )
            )
        }

        let result = OCRResult(lines: lines)

        let request = try #require(
            OCRTranslationAdapter.makeRequest(
                from: result,
                targetLanguage: "en"
            )
        )

        #expect(request.items.count == 1000)
        #expect(request.items.map { $0.text } == expectedTexts)
    }
}