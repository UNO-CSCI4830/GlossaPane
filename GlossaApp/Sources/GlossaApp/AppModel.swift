import AppKit
import Combine
import CoreGraphics
import Foundation
@preconcurrency import ScreenCaptureKit
import GlossaCapture
import GlossaIntegration
import GlossaTranslation
import Translation

struct SourceChoice: Identifiable, Sendable {
    let id: String
    let name: String
}

enum SourceKind: String, CaseIterable, Identifiable {
    case display = "Display"
    case window = "Window"
    case region = "Region"
    var id: String { rawValue }
    var savedType: SavedSourceType {
        switch self {
        case .display: return .display
        case .window: return .window
        case .region: return .region
        }
    }
}

struct LanguageChoice: Identifiable, Sendable {
    let id: String
    let name: String
    static let available: [LanguageChoice] = [
        .init(id: "en", name: "English"), .init(id: "pt", name: "Portuguese"),
        .init(id: "es", name: "Spanish"), .init(id: "fr", name: "French"),
        .init(id: "de", name: "German"), .init(id: "it", name: "Italian"),
        .init(id: "ja", name: "Japanese"), .init(id: "ko", name: "Korean"),
        .init(id: "zh-CN", name: "Chinese (Simplified)")
    ]
}

enum TranslationProvider: String, CaseIterable, Identifiable {
    case apple = "Apple Translation (Free)"
    case openAI = "OpenAI (ChatGPT)"
    case google = "Google Cloud Translation"
    var id: String { rawValue }

    var requiresKey: Bool { self != .apple }

    func loadKey() -> String? {
        switch self {
        case .apple: return nil
        case .openAI: return OpenAIKeyStore.load()
        case .google: return APIKeyStore.load()
        }
    }
    func saveKey(_ key: String) -> Bool {
        switch self {
        case .apple: return false
        case .openAI: return OpenAIKeyStore.save(key)
        case .google: return APIKeyStore.save(key)
        }
    }
}

@MainActor
final class AppModel: ObservableObject {
    @Published var kind: SourceKind = .display
    @Published var displayID = ""
    @Published var windowID = ""
    @Published var x = 0
    @Published var y = 0
    @Published var width = 500
    @Published var height = 300
    @Published var language = "en"
    @Published var sourceLanguage = "en"
    @Published var provider: TranslationProvider = .apple {
        didSet {
            guard provider != oldValue else { return }
            consent = false
            keyInput = ""
            hasKey = !(provider.loadKey() ?? "").isEmpty
        }
    }
    @Published var consent = false
    @Published var keyInput = ""
    @Published private(set) var hasKey = false
    @Published private(set) var displays: [SourceChoice] = []
    @Published private(set) var windows: [SourceChoice] = []
    @Published private(set) var status = PipelineStatus(state: .stopped)
    @Published private(set) var message = ""
    @Published private(set) var busy = false
    private let settings = UserSettingsStore()
    private let overlay = ScreenOverlay()
    private var pipeline: TranslationPipeline?
    private var translator: Translator?

    init() {
        let saved = settings.load()
        // Older FR19 settings stored names (e.g. English). The API expects a
        // language code. Read both formats; new saves use the code.
        language = LanguageChoice.available.first {
            $0.id.caseInsensitiveCompare(saved.targetLanguage) == .orderedSame ||
            $0.name.caseInsensitiveCompare(saved.targetLanguage) == .orderedSame
        }?.id ?? "en"
        switch saved.lastSourceType {
        case .window: kind = .window
        case .region: kind = .region
        default: kind = .display
        }
        hasKey = !(provider.loadKey() ?? "").isEmpty
    }

    var running: Bool { status.state == .running }
    var editable: Bool { !running && !busy }

    func savePreferences() {
        settings.save(UserSettings(targetLanguage: language, lastSourceType: kind.savedType))
    }

    func saveKey() {
        let key = keyInput.trimmingCharacters(in: .whitespacesAndNewlines)
        guard provider.requiresKey else { return }
        guard !key.isEmpty else { message = "Enter a translation service API key."; return }
        if provider.saveKey(key) {
            hasKey = true
            keyInput = ""
            message = "API key saved in Keychain."
        } else {
            hasKey = !(provider.loadKey() ?? "").isEmpty
            message = "Could not save the API key in Keychain."
        }
    }

    func openPrivacySettings() {
        PermissionGate(permission: SystemScreenRecordingPermission()).openSystemSettings()
    }

    func refreshSources() async {
        guard editable else { return }
        busy = true
        defer { busy = false }
        let gate = PermissionGate(permission: SystemScreenRecordingPermission())
        if case .needsPermission(let explanation) = gate.checkBeforeStart() {
            message = explanation
            return
        }
        do {
            let content = try await SCShareableContent.excludingDesktopWindows(true, onScreenWindowsOnly: true)
            displays = content.displays.map { display in
                let name = NSScreen.screens.first { screen in
                    (screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber)?.uint32Value == display.displayID
                }?.localizedName ?? "Display \(display.displayID)"
                return SourceChoice(id: String(display.displayID), name: "\(name) — \(display.width) × \(display.height)")
            }
            let ownPID = ProcessInfo.processInfo.processIdentifier
            let systemApps: Set<String> = ["com.apple.dock", "com.apple.notificationcenterui", "com.apple.WindowManager", "com.apple.controlcenter", "com.apple.systemuiserver"]
            windows = content.windows.filter { window in
                guard let app = window.owningApplication else { return false }
                return window.isOnScreen && window.windowLayer == 0 && app.processID != ownPID
                    && !systemApps.contains(app.bundleIdentifier)
                    && window.frame.width >= 80 && window.frame.height >= 50
                    && !(window.title ?? "").trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            }.map { window in
                let app = window.owningApplication?.applicationName ?? "Application"
                return SourceChoice(id: String(window.windowID), name: "\(app): \(window.title ?? "Untitled")")
            }.sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
            if !displays.contains(where: { $0.id == displayID }) { displayID = "" }
            if !windows.contains(where: { $0.id == windowID }) { windowID = "" }
            message = "Select a source."
        } catch {
            message = "Could not load capture sources. Check screen recording permission and try again."
        }
    }

    func start() async {
        guard editable else { return }
        let source: CaptureSource
        switch kind {
        case .display:
            guard !displayID.isEmpty else { message = TranslationControl.noSourceMessage; return }
            source = .display(id: displayID)
        case .window:
            guard !windowID.isEmpty else { message = TranslationControl.noSourceMessage; return }
            source = .window(id: windowID)
        case .region:
            guard width >= 50, height >= 50 else { message = "Choose an area at least 50 by 50 points."; return }
            source = .region(x: x, y: y, width: width, height: height)
        }
        guard consent else { message = "Please accept the screen text privacy notice first."; return }
        let key = provider.loadKey() ?? ""
        guard !provider.requiresKey || !key.isEmpty else {
            message = "Translation service key is missing or invalid"
            return
        }
        busy = true
        defer { busy = false }
        message = ""
        await overlay.clear()
        // A new translator per run also discards the previous source's cache.
        let service: any TranslationService
        switch provider {
        case .apple:
            guard #available(macOS 26.0, *) else {
                message = "Apple Translation requires macOS 26 or later in this prototype."
                return
            }
            guard sourceLanguage != language else {
                message = "Choose different source and target languages."
                return
            }
            let sourceLocale = AppleTranslationService.locale(for: sourceLanguage)
            let targetLocale = AppleTranslationService.locale(for: language)
            let availability = await LanguageAvailability().status(from: sourceLocale, to: targetLocale)
            guard availability == .installed else {
                message = availability == .unsupported
                    ? "This Apple Translation language pair is not supported."
                    : "Click Prepare languages and approve the language download first."
                return
            }
            service = AppleTranslationService(sourceLanguage: sourceLanguage)
        case .openAI: service = OpenAITranslationService(apiKey: key)
        case .google: service = GoogleTranslationService(apiKey: key)
        }
        let translator = Translator(service: service)
        self.translator = translator
        let capture = CaptureController(capturer: SystemScreenCapturer(), permission: SystemScreenRecordingPermission())
        let control = TranslationControl(captureController: capture)
        let pipeline = TranslationPipeline(control: control, translator: translator, overlay: overlay,
            targetLanguage: language, onStatusChange: { [weak self] value in
                await self?.receive(value)
            })
        self.pipeline = pipeline
        savePreferences()
        await pipeline.selectSource(source)
        await pipeline.start()
    }

    private func receive(_ value: PipelineStatus) {
        status = value
        message = value.state.errorMessage ?? value.notice ?? ""
        if value.state.errorMessage == PermissionGate.deniedMessage {
            message += "\n" + PermissionGate.explanation
        }
    }

    func stop() async {
        guard !busy else { return }
        busy = true
        defer { busy = false }
        if let pipeline { await pipeline.stop() }
        await overlay.clear()
        pipeline = nil
        translator = nil
        status = PipelineStatus(state: .stopped)
        message = ""
    }

    func clearContext() async {
        if let translator { await translator.clearContext() }
        message = "Translation context cleared."
    }

    // A visual smoke test, deliberately separate from actual capture and API calls.
    func previewOverlay() async {
        guard editable else { return }
        let item = TranslatedItem(id: UUID(), originalText: "Overlay preview", translatedText: "GlossaPane overlay preview — click through to the app underneath", boundingBox: CGRect(x: 80, y: 100, width: 360, height: 45))
        do { try await overlay.show([item]); message = "Preview only (no screen capture or translation). Click Stop to dismiss." }
        catch { message = "Could not show the preview." }
    }
}
