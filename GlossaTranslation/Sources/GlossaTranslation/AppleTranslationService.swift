#if canImport(Translation)
import Foundation
import Translation

/// Local provider. A source language is selected explicitly; no API key or HTTP call.
@available(macOS 26.0, *)
public struct AppleTranslationService: TranslationService {
    private let sourceLanguage: String

    public init(sourceLanguage: String) {
        self.sourceLanguage = sourceLanguage
    }

    public static func locale(for code: String) -> Locale.Language {
        switch code {
        case "zh-CN": return Locale.Language(identifier: "zh-Hans")
        case "pt": return Locale.Language(identifier: "pt-BR")
        default: return Locale.Language(identifier: code)
        }
    }

    public func translateHTML(_ snippets: [String], to targetLanguage: String) async throws -> [String] {
        guard !snippets.isEmpty else { return [] }
        guard sourceLanguage != targetLanguage else { return snippets }
        let session = TranslationSession(installedSource: Self.locale(for: sourceLanguage),
                                         target: Self.locale(for: targetLanguage))
        var output: [String] = []
        for snippet in snippets {
            try Task.checkCancellation()
            // Preserve the existing Translator's protected context tags. Apple translates
            // plain text; the unprotected sections are translated separately.
            var translated = ""
            var rest = snippet[...]
            while let open = rest.range(of: TermProtector.openTag),
                  let close = rest[open.upperBound...].range(of: TermProtector.closeTag) {
                translated += try await translatePart(String(rest[..<open.lowerBound]), session: session)
                translated += String(rest[open.lowerBound..<close.upperBound])
                rest = rest[close.upperBound...]
            }
            translated += try await translatePart(String(rest), session: session)
            output.append(translated)
        }
        return output
    }

    private func translatePart(_ html: String, session: TranslationSession) async throws -> String {
        try Task.checkCancellation()
        let plain = TermProtector.unescape(html)
        let core = plain.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !core.isEmpty, let range = plain.range(of: core) else { return html }
        let response = try await session.translate(core)
        return TermProtector.escape(String(plain[..<range.lowerBound]) + response.targetText + String(plain[range.upperBound...]))
    }
}
#endif
