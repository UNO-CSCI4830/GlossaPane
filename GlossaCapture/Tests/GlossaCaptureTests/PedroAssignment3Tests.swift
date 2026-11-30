import Foundation
import Testing
@testable import GlossaCapture

private actor Assignment3Recorder {
    private(set) var sources: [CaptureSource] = []
    private(set) var events: [CaptureEvent] = []
    private(set) var calls: [String] = []

    func recordSource(_ source: CaptureSource) { sources.append(source) }
    func recordEvent(_ event: CaptureEvent) { events.append(event) }
    func recordCall(_ call: String) { calls.append(call) }
}

@Suite("Pedro - Assignment 3 Unit Tests")
struct PedroAssignment3Tests {
    @Test("selectSource: select, replace and clear")
    func testSelectSource() async {
        let recorder = Assignment3Recorder()
        let control = TranslationControl(
            startCapture: { source, _ in await recorder.recordSource(source) },
            stopCapture: { await recorder.recordCall("stop") }
        )
        #expect(await control.selectedSource == nil)
        let sources: [CaptureSource] = [
            .display(id: "1"), .window(id: "42"),
            .region(x: 10, y: 20, width: 100, height: 50)
        ]
        for source in sources {
            await control.selectSource(source)
            #expect(await control.selectedSource == source)
        }
        await control.selectSource(nil)
        #expect(await control.selectedSource == nil)
        #expect(await control.state == .stopped)
        #expect(await recorder.sources.isEmpty)
        #expect(await recorder.calls.isEmpty)
    }

    @Test("start: missing source, successful start and capture failure")
    func testStart() async throws {
        let recorder = Assignment3Recorder()
        let control = TranslationControl(
            startCapture: { source, handler in
                await recorder.recordSource(source)
                await handler(.unchanged)
            },
            stopCapture: {}
        )
        do {
            try await control.start { event in await recorder.recordEvent(event) }
            Issue.record("Start must fail without a selected source")
        } catch let error as TranslationControl.ControlError {
            #expect(error == .noSourceSelected)
            #expect(error.userMessage == "Please select a source first")
        } catch {
            Issue.record("Unexpected error: \(error)")
        }
        #expect(await control.state == .stopped)
        #expect(await recorder.sources.isEmpty)
        #expect(await recorder.events.isEmpty)

        let source = CaptureSource.window(id: "42")
        await control.selectSource(source)
        try await control.start { event in await recorder.recordEvent(event) }
        #expect(await control.state == .running)
        #expect(await recorder.sources == [source])
        #expect(await recorder.events == [.unchanged])

        let failureRecorder = Assignment3Recorder()
        let failingControl = TranslationControl(
            startCapture: { source, _ in
                await failureRecorder.recordSource(source)
                throw CaptureError.failed("Simulated failure")
            },
            stopCapture: {}
        )
        await failingControl.selectSource(source)
        do {
            try await failingControl.start { _ in }
            Issue.record("Start must propagate capture failure")
        } catch let error as CaptureError {
            #expect(error == .failed("Simulated failure"))
        } catch {
            Issue.record("Unexpected error: \(error)")
        }
        #expect(await failureRecorder.sources == [source])
        #expect(await failingControl.state == .stopped)
    }

    @Test("stop: stop capture, clear overlays and preserve selection")
    func testStop() async throws {
        let recorder = Assignment3Recorder()
        let control = TranslationControl(
            startCapture: { _, _ in },
            stopCapture: { await recorder.recordCall("stop") },
            onStopped: { await recorder.recordCall("clear") }
        )
        let source = CaptureSource.display(id: "1")
        await control.selectSource(source)
        try await control.start { _ in }
        #expect(await control.state == .running)
        #expect(await recorder.calls.isEmpty)

        await control.stop()
        #expect(await control.state == .stopped)
        #expect(await recorder.calls == ["stop", "clear"])
        #expect(await control.selectedSource == source)

        // Stopping again keeps the control stopped and invokes both hooks.
        await control.stop()
        #expect(await control.state == .stopped)
        #expect(await recorder.calls == ["stop", "clear", "stop", "clear"])
        #expect(await control.selectedSource == source)
    }

    @Test("reset: remove persisted settings and restore defaults")
    func testReset() throws {
        let suiteName = "GlossaPane.Assignment3.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let store = UserSettingsStore(defaults: defaults)
        let storageKey = "GlossaPane.UserSettings.v1"
        defaults.set("keep", forKey: "UnrelatedSetting")
        let settings = UserSettings(targetLanguage: "Portuguese", lastSourceType: .window)
        store.save(settings)
        #expect(store.load() == settings)
        #expect(defaults.data(forKey: storageKey) != nil)

        store.reset()
        #expect(defaults.object(forKey: storageKey) == nil)
        #expect(UserSettingsStore(defaults: defaults).load() == .defaults)
        #expect(defaults.string(forKey: "UnrelatedSetting") == "keep")

        // Resetting an already empty store is safe.
        store.reset()
        #expect(store.load() == .defaults)
        #expect(defaults.string(forKey: "UnrelatedSetting") == "keep")
    }
}
