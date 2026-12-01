import Foundation
import Testing
@testable import GlossaCapture

/// Assignment 3: Unit tests for UserSettingsStore.load().
@Suite("UserSettingsStore.load")
struct UserSettingsLoadTests {

    private let storageKey = "GlossaPane.UserSettings.v1"

    // MARK: - Test Helpers

    /// Creates isolated storage for each test and removes it afterward.
    private func withIsolatedStore(
        _ body: (UserDefaults, UserSettingsStore) throws -> Void
    ) throws {
        let suiteName = "GlossaPane.LoadTests.\(UUID().uuidString)"

        let defaults = try #require(
            UserDefaults(suiteName: suiteName)
        )

        defer {defaults.removePersistentDomain(forName: suiteName)}

        let store = UserSettingsStore(defaults: defaults)

        try body(defaults, store)
    }

    // MARK: - Valid Settings

    @Test("Valid stored settings are loaded correctly")
    func loadsValidSettings() throws {
        try withIsolatedStore { defaults, store in
            let json = """
            {
                "targetLanguage": "Japanese",
                "lastSourceType": "window"
            }
            """

            defaults.set(Data(json.utf8), forKey: storageKey)

            let settings = store.load()

            #expect(settings.targetLanguage == "Japanese")
            #expect(settings.lastSourceType == .window)
        }
    }

    @Test(
        "All supported source types are preserved",
        arguments: [
            SavedSourceType.display,
            SavedSourceType.window,
            SavedSourceType.region
        ]
    )
    func preservesSourceTypes(sourceType: SavedSourceType) throws {
        try withIsolatedStore { defaults, store in
            let expected = UserSettings(
                targetLanguage: "French",
                lastSourceType: sourceType
            )

            let data = try JSONEncoder().encode(expected)
            defaults.set(data, forKey: storageKey)

            let settings = store.load()

            #expect(settings == expected)
        }
    }

    @Test("Settings without a selected source are loaded correctly")
    func loadsSettingsWithoutSource() throws {
        try withIsolatedStore { defaults, store in
            let json = """
            {
                "targetLanguage": "Korean"
            }
            """

            defaults.set(Data(json.utf8), forKey: storageKey)

            let settings = store.load()

            #expect(settings.targetLanguage == "Korean")
            #expect(settings.lastSourceType == nil)
        }
    }

    // MARK: - Missing and Damaged Data

    @Test("Missing stored settings return the required defaults")
    func missingSettingsReturnDefaults() throws {
        try withIsolatedStore { _, store in
            let settings = store.load()

            #expect(settings.targetLanguage == "English")
            #expect(settings.lastSourceType == nil)
        }
    }

    @Test("Corrupted JSON returns default settings")
    func corruptedJSONReturnsDefaults() throws {
        try withIsolatedStore { defaults, store in
            let data = Data("invalid-json".utf8)
            defaults.set(data, forKey: storageKey)

            let settings = store.load()

            #expect(settings == UserSettings.defaults)
        }
    }

    @Test("Incorrect stored data type returns default settings")
    func incorrectDataTypeReturnsDefaults() throws {
        try withIsolatedStore { defaults, store in
            defaults.set(12345, forKey: storageKey)

            let settings = store.load()

            #expect(settings == UserSettings.defaults)
        }
    }

    @Test("Missing target language returns default settings")
    func missingLanguageReturnsDefaults() throws {
        try withIsolatedStore { defaults, store in
            let json = """
            {
                "lastSourceType": "display"
            }
            """

            defaults.set(Data(json.utf8), forKey: storageKey)

            let settings = store.load()

            #expect(settings == UserSettings.defaults)
        }
    }

    @Test("Invalid source type returns default settings")
    func invalidSourceTypeReturnsDefaults() throws {
        try withIsolatedStore { defaults, store in
            let json = """
            {
                "targetLanguage": "Japanese",
                "lastSourceType": "invalid-source"
            }
            """

            defaults.set(Data(json.utf8), forKey: storageKey)

            let settings = store.load()

            #expect(settings == UserSettings.defaults)
        }
    }

    // MARK: - Language Validation

    @Test(
        "Empty and whitespace-only languages return default settings",
        arguments: ["", " ", "   ", "\t", "\n", " \t\n "]
    )
    func invalidLanguageReturnsDefaults(language: String) throws {
        try withIsolatedStore { defaults, store in
            let invalidSettings = UserSettings(
                targetLanguage: language,
                lastSourceType: .region
            )

            let data = try JSONEncoder().encode(invalidSettings)
            defaults.set(data, forKey: storageKey)

            let settings = store.load()

            #expect(settings == UserSettings.defaults)
        }
    }

    // MARK: - Repeatability

    @Test("Repeated loading does not modify stored settings")
    func repeatedLoadingPreservesSettings() throws {
        try withIsolatedStore { defaults, store in
            let expected = UserSettings(
                targetLanguage: "Spanish",
                lastSourceType: .display
            )

            let originalData = try JSONEncoder().encode(expected)
            defaults.set(originalData, forKey: storageKey)

            let firstLoad = store.load()
            let secondLoad = store.load()
            let thirdLoad = store.load()

            #expect(firstLoad == expected)
            #expect(secondLoad == expected)
            #expect(thirdLoad == expected)

            #expect(defaults.data(forKey: storageKey) == originalData)
        }
    }
}