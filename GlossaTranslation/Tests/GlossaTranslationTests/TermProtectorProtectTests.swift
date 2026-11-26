import Testing
@testable import GlossaTranslation

// Unit tests for TermProtector.protect(_:using:)  (FR12)

@Suite("TermProtector.protect(_:using:)")
struct TermProtectorProtectTests {

    private func entry(_ source: String, _ translation: String = "T") -> CacheEntry {
        CacheEntry(source: source, translation: translation)
    }

    /// What a protected term should look like in the HTML sent to the service.
    private func wrapped(_ escapedSource: String) -> String {
        "<span class=\"notranslate\">" + escapedSource + "</span>"
    }

    @Test("With no candidates, text is only escaped")
    func noCandidatesOnlyEscapes() {
        let result = TermProtector.protect("Tom & <Jerry>", using: [])

        #expect(result.html == "Tom &amp; &lt;Jerry&gt;")
        #expect(result.terms.isEmpty)
    }

    @Test("A known term is wrapped in a notranslate span")
    func wrapsSingleTerm() {
        let alice = entry("Alice", "アリス")
        let result = TermProtector.protect("Alice went home", using: [alice])

        #expect(result.html == wrapped("Alice") + " went home")
        #expect(result.terms == [alice])
    }

    @Test("Several terms are wrapped, listed in the order they appear in the text")
    func multipleTermsInAppearanceOrder() {
        let alice = entry("Alice")
        let bob = entry("Bob")
        let result = TermProtector.protect("Alice met Bob", using: [bob, alice])

        #expect(result.html == wrapped("Alice") + " met " + wrapped("Bob"))
        #expect(result.terms == [alice, bob])
    }

    @Test("A term that appears twice is wrapped both times")
    func repeatedTermIsWrappedEachTime() {
        let bob = entry("Bob")
        let result = TermProtector.protect("Bob saw Bob", using: [bob])

        #expect(result.html == wrapped("Bob") + " saw " + wrapped("Bob"))
        #expect(result.terms == [bob, bob])
    }

    @Test("The longest term wins and nothing is wrapped twice")
    func longestTermWins() {
        let mary = entry("Mary")
        let maryJane = entry("Mary Jane")
        let result = TermProtector.protect("Mary Jane arrived", using: [mary, maryJane])

        #expect(result.html == wrapped("Mary Jane") + " arrived")
        #expect(result.terms == [maryJane])
    }

    @Test("Two terms right next to each other are both wrapped")
    func adjacentTermsAreBothWrapped() {
        let result = TermProtector.protect("AliceBob", using: [entry("Alice"), entry("Bob")])

        #expect(result.html == wrapped("Alice") + wrapped("Bob"))
        #expect(result.terms.count == 2)
    }

    @Test("A term that is not in the text is not wrapped")
    func absentTermIsNotWrapped() {
        let result = TermProtector.protect("Alice", using: [entry("Zed")])

        #expect(result.html == "Alice")
        #expect(result.terms.isEmpty)
    }

    @Test("A candidate with an empty source is ignored")
    func emptySourceIsIgnored() {
        let result = TermProtector.protect("Hi", using: [entry("")])

        #expect(result.html == "Hi")
        #expect(result.terms.isEmpty)
    }

    @Test("The same candidate given twice is wrapped only once")
    func duplicateCandidatesDoNotDoubleWrap() {
        let bob = entry("Bob")
        let result = TermProtector.protect("Bob", using: [bob, bob])

        #expect(result.html == wrapped("Bob"))
        #expect(result.terms.count == 1)
    }

    @Test("Special characters inside a term are escaped inside the span")
    func specialCharactersInTermAreEscaped() {
        let att = entry("AT&T")
        let result = TermProtector.protect("Call AT&T now", using: [att])

        #expect(result.html == "Call " + wrapped("AT&amp;T") + " now")
    }

    @Test("Text around a term is escaped too")
    func surroundingTextIsEscaped() {
        let result = TermProtector.protect("<b>Bob</b> & co", using: [entry("Bob")])

        #expect(result.html == "&lt;b&gt;" + wrapped("Bob") + "&lt;/b&gt; &amp; co")
    }

    @Test("Non-English terms are wrapped")
    func unicodeTermIsWrapped() {
        let tanaka = entry("田中", "Tanaka")
        let result = TermProtector.protect("田中さんが来た", using: [tanaka])

        #expect(result.html == wrapped("田中") + "さんが来た")
        #expect(result.terms == [tanaka])
    }

    @Test("Empty text gives empty HTML and no terms")
    func emptyTextGivesEmptyResult() {
        let result = TermProtector.protect("", using: [entry("Bob")])

        #expect(result.html == "")
        #expect(result.terms.isEmpty)
    }
}
