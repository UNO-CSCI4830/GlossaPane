import Testing
@testable import GlossaTranslation

// Unit tests for ContextCache.terms(in:minLength:maxLength:)  (FR12)

@Suite("ContextCache.terms(in:minLength:maxLength:)")
struct ContextCacheTermsTests {

    private func entry(_ source: String, _ translation: String = "T") -> CacheEntry {
        CacheEntry(source: source, translation: translation)
    }

    @Test("Returns a cached entry whose source appears in the text")
    func returnsEntryFoundInText() async {
        let cache = ContextCache()
        await cache.record(source: "Alice", translation: "アリス")

        #expect(await cache.terms(in: "Alice went home") == [entry("Alice", "アリス")])
    }

    @Test("Does not return an entry that is the whole text")
    func excludesEntryEqualToWholeText() async {
        let cache = ContextCache()
        await cache.record(source: "Alice", translation: "アリス")

        #expect(await cache.terms(in: "Alice").isEmpty)
    }

    @Test("Minimum length: 2 characters is included, 1 is excluded")
    func minimumLengthBoundary() async {
        let cache = ContextCache()
        await cache.record(source: "a", translation: "one")
        await cache.record(source: "ab", translation: "two")

        let found = await cache.terms(in: "ab and a")
        #expect(found.map { $0.source } == ["ab"])
    }

    @Test("Maximum length: 30 characters is included, 31 is excluded")
    func maximumLengthBoundary() async {
        let thirty = String(repeating: "x", count: 30)
        let thirtyOne = String(repeating: "y", count: 31)
        let cache = ContextCache()
        await cache.record(source: thirty, translation: "ok")
        await cache.record(source: thirtyOne, translation: "too long")

        let found = await cache.terms(in: "\(thirty) \(thirtyOne) end")
        #expect(found.map { $0.source } == [thirty])
    }

    @Test("Custom minLength and maxLength are respected")
    func customLengthLimits() async {
        let cache = ContextCache()
        await cache.record(source: "ab", translation: "1")
        await cache.record(source: "abc", translation: "2")
        await cache.record(source: "abcd", translation: "3")

        let found = await cache.terms(in: "abcd abc ab!", minLength: 3, maxLength: 3)
        #expect(found.map { $0.source } == ["abc"])
    }

    @Test("Returns nothing when no entry appears in the text")
    func noMatchReturnsEmpty() async {
        let cache = ContextCache()
        await cache.record(source: "Alice", translation: "アリス")

        #expect(await cache.terms(in: "Nobody here").isEmpty)
    }

    @Test("Returns nothing from an empty cache")
    func emptyCacheReturnsEmpty() async {
        let cache = ContextCache()

        #expect(await cache.terms(in: "Anything at all").isEmpty)
    }

    @Test("Results keep the order the entries were recorded (oldest first)")
    func keepsOldestFirstOrder() async {
        let cache = ContextCache()
        await cache.record(source: "Bob", translation: "1")
        await cache.record(source: "Alice", translation: "2")
        await cache.record(source: "Carol", translation: "3")

        let found = await cache.terms(in: "Alice met Bob and Carol")
        #expect(found.map { $0.source } == ["Bob", "Alice", "Carol"])
    }

    @Test("Matching is case sensitive")
    func matchingIsCaseSensitive() async {
        let cache = ContextCache()
        await cache.record(source: "alice", translation: "x")

        #expect(await cache.terms(in: "Alice went home").isEmpty)
    }

    @Test("An updated entry is returned once, with its newest translation")
    func updatedEntryReturnedOnceWithNewTranslation() async {
        let cache = ContextCache()
        await cache.record(source: "Alice", translation: "Old")
        await cache.record(source: "Alice", translation: "New")

        #expect(await cache.terms(in: "Alice smiled") == [entry("Alice", "New")])
    }
}
