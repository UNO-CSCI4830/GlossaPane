import Foundation
import Testing
import GlossaCapture
import GlossaTranslation
@testable import GlossaIntegration

// MARK: - Fakes

actor CallLog {
    private var items: [String] = []
    func add(_ item: String) { items.append(item) }
    func all() -> [String] { items }
    func count(_ item: String) -> Int { items.filter { $0 == item }.count }
}

actor StatusRecorder {
    private(set) var all: [PipelineStatus] = []
    func add(_ status: PipelineStatus) { all.append(status) }
}

struct FakeOCR: TextRecognizing {
    let log: CallLog
    let result: OCRResult
    var failure: OCRError? = nil

    func recognize(in frame: CapturedFrame) async throws -> OCRResult {
        await log.add("ocr")
        if let failure { throw failure }
        return result
    }
}

/// Returns the scripted results in order, then repeats the last one.
actor FakeTranslator: TextTranslating {
    private var script: [Result<TranslationOutcome, TranslationError>]
    private let log: CallLog
    private let delay: Duration?

    init(_ script: [Result<TranslationOutcome, TranslationError>], log: CallLog, delay: Duration? = nil) {
        self.script = script
        self.log = log
        self.delay = delay
    }

    func translate(_ request: TranslationRequest) async throws -> TranslationOutcome {
        await log.add("translate")
        if let delay { try await Task.sleep(for: delay) }
        let next = script.count > 1 ? script.removeFirst() : script[0]
        return try next.get()
    }
}

struct FakeOverlay: OverlayPresenting {
    let log: CallLog
    var failOnShow = false

    func show(_ items: [TranslatedItem]) async throws {
        await log.add("show")
        if failOnShow { throw CaptureError.failed("overlay broke") }
    }
    func clear() async { await log.add("clear") }
}

/// Holds the callback the pipeline gives to capture, so tests can send events.
final class HandlerBox: @unchecked Sendable {
    private let lock = NSLock()
    private var handler: TranslationControl.EventHandler?
    private var _stopCount = 0

    func set(_ handler: @escaping TranslationControl.EventHandler) { lock.withLock { self.handler = handler } }
    func noteStop() { lock.withLock { _stopCount += 1 } }
    var stopCount: Int { lock.withLock { _stopCount } }
    func send(_ event: CaptureEvent) async {
        let current = lock.withLock { handler }
        await current?(event)
    }
}

// MARK: - Helpers

let sampleFrame = CapturedFrame(
    width: 1, height: 1, pixels: [0],
    screenFrame: ScreenRect(x: 0, y: 0, width: 1, height: 1),
    scale: 1, source: .display(id: "1")
)

let sampleLine = RecognizedTextLine(
    text: "こんにちは",
    screenRect: ScreenRect(x: 10, y: 20, width: 100, height: 30)
)

func sampleOutcome() -> TranslationOutcome {
    TranslationOutcome(
        results: [TranslatedItem(
            id: UUID(), originalText: "こんにちは", translatedText: "Hello",
            boundingBox: CGRect(x: 10, y: 20, width: 100, height: 30)
        )],
        rejected: []
    )
}

struct Harness {
    let pipeline: TranslationPipeline
    let log: CallLog
    let box: HandlerBox
    let statuses: StatusRecorder

    func send(_ event: CaptureEvent) async { await box.send(event) }
}

func makeHarness(
    translation: [Result<TranslationOutcome, TranslationError>] = [.success(sampleOutcome())],
    translatorDelay: Duration? = nil,
    ocrResult: OCRResult = OCRResult(lines: [sampleLine]),
    ocrFailure: OCRError? = nil,
    overlayFails: Bool = false,
    selectSource: Bool = true,
    startFails: CaptureError? = nil
) async -> Harness {
    let log = CallLog()
    let box = HandlerBox()
    let statuses = StatusRecorder()

    let control = TranslationControl(
        startCapture: { _, handler in
            if let startFails { throw startFails }
            box.set(handler)
        },
        stopCapture: { box.noteStop() }
    )
    let pipeline = TranslationPipeline(
        control: control,
        ocr: FakeOCR(log: log, result: ocrResult, failure: ocrFailure),
        translator: FakeTranslator(translation, log: log, delay: translatorDelay),
        overlay: FakeOverlay(log: log, failOnShow: overlayFails),
        targetLanguage: "en",
        onStatusChange: { await statuses.add($0) }
    )
    if selectSource { await pipeline.selectSource(.display(id: "1")) }
    return Harness(pipeline: pipeline, log: log, box: box, statuses: statuses)
}

// MARK: - FR20: pipeline order and states

@Test("A changed frame runs OCR, translation, then overlay, in that order")
func stepsRunInOrder() async {
    let h = await makeHarness()
    await h.pipeline.start()
    await h.send(.changed(sampleFrame))

    #expect(await h.log.all() == ["ocr", "translate", "show"])
    #expect(await h.pipeline.status.state == .running)
}

@Test("An unchanged frame skips OCR, translation and overlay")
func unchangedSkipsSteps() async {
    let h = await makeHarness()
    await h.pipeline.start()
    await h.send(.unchanged)

    #expect(await h.log.all().isEmpty)
}

@Test("Empty OCR clears the overlays and does not call translation")
func emptyOCRClearsOverlays() async {
    let h = await makeHarness(ocrResult: OCRResult(lines: []))
    await h.pipeline.start()
    await h.send(.changed(sampleFrame))

    #expect(await h.log.all() == ["ocr", "clear"])
}

@Test("State starts Stopped, becomes Running on start and Stopped on stop")
func stateTransitions() async {
    let h = await makeHarness()
    #expect(await h.pipeline.status.state == .stopped)
    await h.pipeline.start()
    #expect(await h.pipeline.status.state == .running)
    await h.pipeline.stop()
    #expect(await h.pipeline.status.state == .stopped)
    #expect(h.box.stopCount == 1)
}

@Test("Starting without a source gives the Error state with the message")
func startWithoutSource() async {
    let h = await makeHarness(selectSource: false)
    await h.pipeline.start()

    #expect(await h.pipeline.status.state == .error("Please select a source first"))
}

@Test("Capture failing to start (no permission) gives the Error state")
func startWithoutPermission() async {
    let h = await makeHarness(startFails: .permissionDenied)
    await h.pipeline.start()

    #expect(await h.pipeline.status.state == .error(CaptureError.permissionDenied.userMessage))
}

@Test("Capture giving up after 3 failures gives the Error state with its message")
func captureStoppedIsFatal() async {
    let h = await makeHarness()
    await h.pipeline.start()
    await h.send(.stopped(message: "Screen capture failed"))

    #expect(await h.pipeline.status.state == .error("Screen capture failed"))
    #expect(h.box.stopCount == 1)
    #expect(await h.log.all() == ["clear"])
}

@Test("A single capture failure is recoverable")
func captureFailedIsRecoverable() async {
    let h = await makeHarness()
    await h.pipeline.start()
    await h.send(.captureFailed(consecutiveFailures: 1))

    #expect(await h.pipeline.status.state == .running)
}

@Test("An invalid API key is fatal: Error state, message shown, overlays cleared")
func invalidKeyIsFatal() async {
    let h = await makeHarness(translation: [.failure(.invalidAPIKey)])
    await h.pipeline.start()
    await h.send(.changed(sampleFrame))

    #expect(await h.pipeline.status.state == .error("Translation service key is missing or invalid"))
    #expect(await h.log.all() == ["ocr", "translate", "clear"])
    #expect(h.box.stopCount == 1)
}

@Test("An overlay failure is fatal")
func overlayFailureIsFatal() async {
    let h = await makeHarness(overlayFails: true)
    await h.pipeline.start()
    await h.send(.changed(sampleFrame))

    #expect(await h.pipeline.status.state.errorMessage?.hasPrefix("Overlay failed") == true)
}

@Test("OCR failing 3 times in a row is fatal; fewer is not")
func ocrFailuresEventuallyFatal() async {
    let h = await makeHarness(ocrFailure: .recognitionFailed("x"))
    await h.pipeline.start()
    await h.send(.changed(sampleFrame))
    await h.send(.unchanged)
    #expect(await h.pipeline.status.state == .running)
    await h.send(.unchanged)

    #expect(await h.pipeline.status.state == .error("Text recognition failed"))
}

@Test("Starting again from Error clears the old message")
func startFromErrorClearsMessage() async {
    let h = await makeHarness(translation: [.failure(.invalidAPIKey)])
    await h.pipeline.start()
    await h.send(.changed(sampleFrame))
    #expect(await h.pipeline.status.state.errorMessage != nil)

    await h.pipeline.start()
    #expect(await h.pipeline.status.state == .running)
    #expect(await h.pipeline.status.notice == nil)
}

@Test("Stop returns within 2 seconds even while translation is stuck, and drops the late result")
func stopIsFastAndDiscardsLateResult() async {
    let h = await makeHarness(translatorDelay: .seconds(30))
    await h.pipeline.start()

    let cycle = Task { await h.send(.changed(sampleFrame)) }
    try? await Task.sleep(for: .milliseconds(300))   // let it reach the translation call

    let clock = ContinuousClock()
    let elapsed = await clock.measure { await h.pipeline.stop() }

    #expect(elapsed < .seconds(2))
    #expect(await h.pipeline.status.state == .stopped)
    await cycle.value
    #expect(await h.log.count("show") == 0)
}

// MARK: - FR14: translation failures

@Test("A failed translation keeps the overlays and shows 'Translation unavailable'")
func translationFailureKeepsOverlays() async {
    let h = await makeHarness(translation: [.failure(.timeout)])
    await h.pipeline.start()
    await h.send(.changed(sampleFrame))

    let status = await h.pipeline.status
    #expect(status.state == .running)
    #expect(status.notice == "Translation unavailable")
    #expect(await h.log.count("clear") == 0)
    #expect(await h.log.count("show") == 0)
}

@Test("The failed translation is retried on the next cycle even if the screen did not change")
func failedTranslationRetriedOnUnchanged() async {
    let h = await makeHarness(translation: [.failure(.timeout), .success(sampleOutcome())])
    await h.pipeline.start()
    await h.send(.changed(sampleFrame))
    await h.send(.unchanged)

    #expect(await h.log.all() == ["ocr", "translate", "translate", "show"])
    #expect(await h.pipeline.status.notice == nil)
}

@Test("After 3 failures in a row the notice includes the reason, and retries continue")
func threeFailuresShowReason() async {
    let h = await makeHarness(translation: [.failure(.network("offline"))])
    await h.pipeline.start()
    await h.send(.changed(sampleFrame))
    await h.send(.unchanged)
    #expect(await h.pipeline.status.notice == "Translation unavailable")
    await h.send(.unchanged)
    #expect(await h.pipeline.status.notice == "Translation unavailable: no internet connection")

    // Keeps trying, and never enters the Error state.
    await h.send(.unchanged)
    await h.send(.unchanged)
    #expect(await h.log.count("translate") == 5)
    #expect(await h.pipeline.status.state == .running)
}

@Test("Each cause gives its own reason")
func reasonsPerCause() async {
    let cases: [(TranslationError, String)] = [
        (.timeout, "Translation unavailable: the request timed out"),
        (.network("x"), "Translation unavailable: no internet connection"),
        (.service(statusCode: 503, message: "x"), "Translation unavailable: the service returned an error (503)"),
        (.invalidResponse, "Translation unavailable: the service sent an invalid response"),
    ]
    for (error, expected) in cases {
        let h = await makeHarness(translation: [.failure(error)])
        await h.pipeline.start()
        await h.send(.changed(sampleFrame))
        await h.send(.unchanged)
        await h.send(.unchanged)
        #expect(await h.pipeline.status.notice == expected)
    }
}

@Test("A successful request removes the message and resets the failure count")
func successClearsMessageAndCount() async {
    let h = await makeHarness(translation: [
        .failure(.timeout), .failure(.timeout), .failure(.timeout),
        .success(sampleOutcome()),
        .failure(.timeout),
    ])
    await h.pipeline.start()
    await h.send(.changed(sampleFrame))
    await h.send(.unchanged)
    await h.send(.unchanged)
    #expect(await h.pipeline.status.notice?.contains("timed out") == true)

    await h.send(.unchanged)   // succeeds
    #expect(await h.pipeline.status.notice == nil)

    await h.send(.changed(sampleFrame))   // fails once: count restarted, so no reason yet
    #expect(await h.pipeline.status.notice == "Translation unavailable")
}

@Test("Stop removes the translation notice")
func stopClearsNotice() async {
    let h = await makeHarness(translation: [.failure(.timeout)])
    await h.pipeline.start()
    await h.send(.changed(sampleFrame))
    await h.pipeline.stop()

    #expect(await h.pipeline.status == PipelineStatus(state: .stopped, notice: nil))
}
