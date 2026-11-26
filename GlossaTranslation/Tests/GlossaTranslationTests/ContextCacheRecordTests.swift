import Testing
@testable import GlossaTranslation

// Unit tests for ContextCache.record(source:translation:)  (FR12, FR15)
// Each test builds its own cache, so no test depends on another.

@Suite("ContextCache.record(source:translation:)")
struct ContextCacheRecordTests {

    private func sources(_ cache: ContextCache) async -> [String] {
        await cache.allEntries.map { $0.source }
    }

    @Test("A recorded translation can be looked up")
    func recordedTranslationCanBeLookedUp() async {
        let cache = ContextCache()
        await cache.record(source: "Hello", translation: "Hola")

        #expect(await cache.lookup("Hello") == "Hola")
        #expect(await cache.count == 1)
    }

    @Test("An unknown source is not found")
    func unknownSourceReturnsNil() async {
        let cache = ContextCache()
        await cache.record(source: "Hello", translation: "Hola")

        #expect(await cache.lookup("Goodbye") == nil)
    }

    @Test("Recording the same source again replaces it without a duplicate")
    func sameSourceReplacesTranslation() async {
        let cache = ContextCache()
        await cache.record(source: "Alice", translation: "Old")
        await cache.record(source: "Alice", translation: "New")

        #expect(await cache.count == 1)
        #expect(await cache.lookup("Alice") == "New")
        #expect(await cache.allEntries == [CacheEntry(source: "Alice", translation: "New")])
    }

    @Test("Recording an existing source moves it to the newest position")
    func existingSourceMovesToNewest() async {
        let cache = ContextCache()
        await cache.record(source: "a", translation: "1")
        await cache.record(source: "b", translation: "2")
        await cache.record(source: "c", translation: "3")
        await cache.record(source: "a", translation: "1")

        #expect(await sources(cache) == ["b", "c", "a"])
    }

    @Test("Going over capacity removes only the oldest entry")
    func overCapacityEvictsOnlyOldest() async {
        let cache = ContextCache(capacity: 3)
        for n in 1...4 {
            await cache.record(source: "s\(n)", translation: "t\(n)")
        }

        #expect(await sources(cache) == ["s2", "s3", "s4"])
        #expect(await cache.lookup("s1") == nil)
    }

    @Test("Filling the cache exactly to capacity removes nothing")
    func exactlyCapacityEvictsNothing() async {
        let cache = ContextCache(capacity: 3)
        for n in 1...3 {
            await cache.record(source: "s\(n)", translation: "t\(n)")
        }

        #expect(await sources(cache) == ["s1", "s2", "s3"])
    }

    @Test("Re-recording an entry in a full cache does not evict another entry")
    func rerecordInFullCacheKeepsOthers() async {
        let cache = ContextCache(capacity: 2)
        await cache.record(source: "a", translation: "1")
        await cache.record(source: "b", translation: "2")
        await cache.record(source: "a", translation: "1b")

        #expect(await sources(cache) == ["b", "a"])
        #expect(await cache.lookup("a") == "1b")
    }

    @Test("A capacity of 1 keeps only the latest entry")
    func capacityOneKeepsLatest() async {
        let cache = ContextCache(capacity: 1)
        await cache.record(source: "a", translation: "1")
        await cache.record(source: "b", translation: "2")

        #expect(await sources(cache) == ["b"])
    }

    @Test("A capacity of 0 or less is raised to 1", arguments: [0, -5])
    func nonPositiveCapacityBecomesOne(requested: Int) async {
        let cache = ContextCache(capacity: requested)
        let capacity = await cache.capacity
        #expect(capacity == 1)

        await cache.record(source: "a", translation: "1")
        await cache.record(source: "b", translation: "2")
        #expect(await cache.count == 1)
    }

    @Test("Non-English text is stored exactly as given")
    func unicodeSourceIsStoredExactly() async {
        let cache = ContextCache()
        await cache.record(source: "田中", translation: "Tanaka")

        #expect(await cache.lookup("田中") == "Tanaka")
    }
}
