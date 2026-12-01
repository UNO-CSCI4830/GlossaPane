import Foundation
import Testing
import GlossaCapture
import GlossaTranslation
@testable import GlossaIntegration

/// Assignment 3: Unit tests for OCRTranslationAdapter.convert().
@Suite("OCRTranslationAdapter.convert")
struct OCRAdapterConvertTests {

        // MARK: - Test Preservation

        @Test("Standard text is preserved")
        func preservesText() {
            let line = RecognizedTextLine(
                text: "Hello, world!",
                screenRect: ScreenRect(x: 100, y: 200, width: 150, height: 30)
            )

            let item = OCRTranslationAdapter.convert(line)

            #expect(item.text == "Hello, world!")
        }

        @Test("Unicode and multilingual text is preserved")
        func preservesUnicodeText() {
            let line = RecognizedTextLine(
                text: "こんにちは — 안녕하세요 — Café 🌎",
                screenRect: ScreenRect(x: 100, y: 200, width: 300, height: 30)
            )

            let item = OCRTranslationAdapter.convert(line)

            #expect(item.text == "こんにちは — 안녕하세요 — Café 🌎")
        }

        @Test("Empty text is preserved")
        func preservesEmptyText() {
            let line = RecognizedTextLine(
                text: "",
                screenRect: ScreenRect(x: 100, y: 200, width: 150, height: 30)
            )

            let item = OCRTranslationAdapter.convert(line)

            #expect(item.text.isEmpty)
        }

        @Test("Whitespace and line breaks are preserved")
        func preservesWhitespace() {
            let line = RecognizedTextLine(
                text: "  Hello\nWorld\t ",
                screenRect: ScreenRect(x: 100, y: 200, width: 150, height: 30)
            )

            let item = OCRTranslationAdapter.convert(line)

            #expect(item.text == "  Hello\nWorld\t ")
        }

        // MARK: - Cordinates Preservation

        @Test("Positive bounding box coordinates are preserved")
        func preservesPositiveCoordinates() {
            let line = RecognizedTextLine(
                text: "Hello",
                screenRect: ScreenRect(x: 125, y: 275, width: 180, height: 45)
            )

            let item = OCRTranslationAdapter.convert(line)

            #expect(item.boundingBox.origin.x == 125)
            #expect(item.boundingBox.origin.y == 275)
            #expect(item.boundingBox.size.width == 180)
            #expect(item.boundingBox.size.height == 45)
        }

        @Test("Negative screen coordinates are preserved")
        func preservesNegativeCoordinates() {
            let line = RecognizedTextLine(
                text: "Hello",
                screenRect: ScreenRect(x: -500, y: -200, width: 150, height: 30)
            )

            let item = OCRTranslationAdapter.convert(line)

            #expect(item.boundingBox.origin.x == -500)
            #expect(item.boundingBox.origin.y == -200)
            #expect(item.boundingBox.width == 150)
            #expect(item.boundingBox.height == 30)
        }

    @Test("Zero bounding box values are preserved")
        func preservesZeroCoordinates() {
            let line = RecognizedTextLine(
                text: "Hello",
                screenRect: ScreenRect(x: 0, y: 0, width: 0, height: 0)
            )

            let item = OCRTranslationAdapter.convert(line)

            #expect(item.boundingBox.origin.x == 0)
            #expect(item.boundingBox.origin.y == 0)
            #expect(item.boundingBox.width == 0)
            #expect(item.boundingBox.height == 0)
        }

    // MARK: - Identifier Generation

    @Test("Separate conversions generate unique identifiers")
        func generatesUniqueIdentifiers() {
            let line = RecognizedTextLine(
                text: "Hello",
                screenRect: ScreenRect(x: 100, y: 200, width: 150, height: 30)
            )

            let firstItem = OCRTranslationAdapter.convert(line)
            let secondItem = OCRTranslationAdapter.convert(line)

            #expect(firstItem.id != secondItem.id)
        }
}