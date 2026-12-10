import Foundation
import GlossaCapture
import GlossaTranslation

// MARK: - Step protocols

/// Text recognition step. `OCRService` already fits this.
public protocol TextRecognizing: Sendable {
    func recognize(in frame: CapturedFrame) async throws -> OCRResult
}

/// Translation step. `Translator` already fits this.
public protocol TextTranslating: Sendable {
    func translate(_ request: TranslationRequest) async throws -> TranslationOutcome
}

/// Overlay step. The overlay window layer implements this.
/// `show` replaces what is on screen. Throwing from `show` is a fatal error.
public protocol OverlayPresenting: Sendable {
    func show(_ items: [TranslatedItem]) async throws
    func clear() async
}

extension OCRService: TextRecognizing {}
extension Translator: TextTranslating {}

// MARK: - State

/// FR20: the three states shown in the main window.
public enum PipelineState: Equatable, Sendable {
    case stopped
    case running
    /// A step failed in a way it cannot recover from. Holds that step's message.
    case error(String)

    /// Text for the state label in the main window.
    public var label: String {
        switch self {
        case .stopped: return "Stopped"
        case .running: return "Running"
        case .error: return "Error"
        }
    }

    public var errorMessage: String? {
        if case .error(let message) = self { return message }
        return nil
    }
}

/// Everything the main window needs to draw.
public struct PipelineStatus: Equatable, Sendable {
    public var state: PipelineState
    /// FR14: "Translation unavailable" (or the reason after 3 failures).
    /// Only set while `state` is `.running`.
    public var notice: String?

    public init(state: PipelineState, notice: String? = nil) {
        self.state = state
        self.notice = notice
    }
}

// MARK: - Pipeline

/// FR20: runs capture, change detection, text recognition, translation and
/// overlay in that order for each cycle, and tracks Stopped / Running / Error.
/// It also implements FR14 (translation failures are recoverable).
///
/// Capture and change detection run inside `CaptureController`, which calls
/// back once per cycle. This class handles the remaining three steps.
///
/// Rules:
/// - `.unchanged` cycles skip OCR, translation and overlay (FR8).
/// - Empty OCR clears the overlays and skips translation (FR9).
/// - Translation failures (timeout, network, service error, bad response) are
///   recoverable: overlays stay, "Translation unavailable" shows, and the same
///   request is retried on the next cycle, even if the screen did not change.
///   After 3 failures in a row the notice includes the reason. Retries go on
///   until Stop. These never cause the Error state.
/// - Fatal (Error state): invalid API key, capture stopped after 3 failures,
///   permission/source problems on start, OCR unsupported or failing 3 times
///   in a row, overlay failure.
/// - Stop returns without waiting for work in progress. The work is cancelled
///   and its result is discarded, so Stop does not depend on how long OCR or a
///   network call takes.
public actor TranslationPipeline {
    public static let translationUnavailableMessage = "Translation unavailable"
    public static let maxConsecutiveTranslationFailures = 3
    public static let maxConsecutiveOCRFailures = 3

    private enum CycleResult {
        case ok
        case cancelled
        case fatal(String)
    }

    private let control: TranslationControl
    private let ocr: any TextRecognizing
    private let translator: any TextTranslating
    private let overlay: any OverlayPresenting
    private let onStatusChange: @Sendable (PipelineStatus) async -> Void

    public private(set) var status = PipelineStatus(state: .stopped)
    public private(set) var targetLanguage: String

    /// Changes on every start, stop and fatal error, so late results from an
    /// older run can be recognized and dropped.
    private var runID = 0
    private var inFlight: Task<CycleResult, Never>?

    private var translationFailures = 0
    private var ocrFailures = 0
    /// Frame whose OCR failed. Retried on the next cycle. Memory only (NFR4).
    private var pendingFrame: CapturedFrame?
    /// Request whose translation failed. Retried on the next cycle (FR14).
    private var pendingRequest: TranslationRequest?

    public init(
        control: TranslationControl,
        ocr: any TextRecognizing = OCRService(),
        translator: any TextTranslating,
        overlay: any OverlayPresenting,
        targetLanguage: String = "en",
        onStatusChange: @escaping @Sendable (PipelineStatus) async -> Void = { _ in }
    ) {
        self.control = control
        self.ocr = ocr
        self.translator = translator
        self.overlay = overlay
        self.targetLanguage = targetLanguage
        self.onStatusChange = onStatusChange
    }

    // MARK: Controls

    /// Called by the source picker.
    public func selectSource(_ source: CaptureSource?) async {
        await control.selectSource(source)
    }

    public func setTargetLanguage(_ code: String) {
        targetLanguage = code
    }

    /// Starts translation. Starting from the Error state clears the old message.
    /// If capture cannot start (no source, no permission), the state becomes
    /// Error with that message.
    public func start() async {
        guard status.state != .running else { return }
        runID += 1
        let id = runID
        resetCycleState()
        await setStatus(PipelineStatus(state: .running))

        do {
            try await control.start { [weak self] event in
                await self?.handle(event, run: id)
            }
        } catch {
            await fail(Self.message(forStartError: error), run: id)
        }
    }

    /// Stops every step and clears the overlays. Does not wait for work in progress.
    public func stop() async {
        runID += 1
        inFlight?.cancel()
        inFlight = nil
        resetCycleState()
        await setStatus(PipelineStatus(state: .stopped))
        await overlay.clear()
        await control.stop()
    }

    // MARK: One cycle

    private func handle(_ event: CaptureEvent, run id: Int) async {
        guard id == runID, status.state == .running else { return }

        switch event {
        case .captureFailed:
            // Recoverable. Capture tries again on the next cycle (FR7).
            return
        case .stopped(let message):
            // Capture gave up after 3 failures in a row.
            await fail(message, run: id)
        case .changed, .unchanged:
            let work = Task { await self.runCycle(event, run: id) }
            // Stored so Stop can cancel it. `await` frees the actor, so Stop
            // can run while this is waiting.
            inFlight = work
            let result = await work.value
            if id == runID { inFlight = nil }
            if case .fatal(let message) = result {
                await fail(message, run: id)
            }
        }
    }

    private func runCycle(_ event: CaptureEvent, run id: Int) async -> CycleResult {
        switch event {
        case .changed(let frame):
            // New screen content replaces anything waiting for a retry.
            pendingFrame = nil
            pendingRequest = nil
            return await recognizeAndTranslate(frame, run: id)
        case .unchanged:
            // Screen is the same, but earlier work may still need a retry.
            if let frame = pendingFrame {
                return await recognizeAndTranslate(frame, run: id)
            }
            if let request = pendingRequest {
                return await translateAndShow(request, run: id)
            }
            return .ok
        default:
            return .ok
        }
    }

    // Step 3: text recognition
    private func recognizeAndTranslate(_ frame: CapturedFrame, run id: Int) async -> CycleResult {
        let result: OCRResult
        do {
            result = try await runOCR(frame)
        } catch {
            guard isCurrent(id) else { return .cancelled }
            if (error as? OCRError) == .unsupportedPlatform {
                return .fatal("Text recognition is not available on this system")
            }
            ocrFailures += 1
            pendingFrame = frame
            if ocrFailures >= Self.maxConsecutiveOCRFailures {
                return .fatal("Text recognition failed")
            }
            return .ok
        }
        guard isCurrent(id) else { return .cancelled }
        ocrFailures = 0
        pendingFrame = nil

        // FR9/FR10: no text means clear the overlays and do not call the service.
        guard let request = OCRTranslationAdapter.makeRequest(from: result, targetLanguage: targetLanguage) else {
            pendingRequest = nil
            translationFailures = 0
            await setNotice(nil)
            guard isCurrent(id) else { return .cancelled }
            await overlay.clear()
            return .ok
        }
        return await translateAndShow(request, run: id)
    }

    // Steps 4 and 5: translation, then overlay
    private func translateAndShow(_ request: TranslationRequest, run id: Int) async -> CycleResult {
        let outcome: TranslationOutcome
        do {
            outcome = try await translator.translate(request)
        } catch {
            guard isCurrent(id) else { return .cancelled }
            let failure = (error as? TranslationError) ?? .network(error.localizedDescription)
            if failure == .invalidAPIKey {
                return .fatal(failure.userMessage)
            }
            // FR14: recoverable. Keep the overlays, show the notice, retry next cycle.
            translationFailures += 1
            pendingRequest = request
            if translationFailures >= Self.maxConsecutiveTranslationFailures {
                await setNotice("\(Self.translationUnavailableMessage): \(Self.reason(for: failure))")
            } else {
                await setNotice(Self.translationUnavailableMessage)
            }
            return .ok
        }
        guard isCurrent(id) else { return .cancelled }

        translationFailures = 0
        pendingRequest = nil
        // No suspension between the check above and calling `show`, so a Stop
        // cannot slip in between and leave an overlay on screen after it.
        do {
            try await overlay.show(outcome.results)
        } catch {
            return .fatal("Overlay failed: \(error.localizedDescription)")
        }
        await setNotice(nil)
        return .ok
    }

    /// Runs OCR off this actor, because Vision blocks its thread while it works.
    private func runOCR(_ frame: CapturedFrame) async throws -> OCRResult {
        let ocr = self.ocr
        let task = Task.detached(priority: .userInitiated) {
            try await ocr.recognize(in: frame)
        }
        return try await withTaskCancellationHandler {
            try await task.value
        } onCancel: {
            task.cancel()
        }
    }

    // MARK: State helpers

    private func isCurrent(_ id: Int) -> Bool {
        id == runID && !Task.isCancelled && status.state == .running
    }

    private func resetCycleState() {
        translationFailures = 0
        ocrFailures = 0
        pendingFrame = nil
        pendingRequest = nil
    }

    private func setStatus(_ new: PipelineStatus) async {
        status = new
        await onStatusChange(new)
    }

    private func setNotice(_ notice: String?) async {
        guard status.state == .running, status.notice != notice else { return }
        status.notice = notice
        await onStatusChange(status)
    }

    /// FR20: enter Error, halt every step, show the step's message.
    private func fail(_ message: String, run id: Int) async {
        guard id == runID else { return }
        runID += 1
        inFlight?.cancel()
        inFlight = nil
        resetCycleState()
        await setStatus(PipelineStatus(state: .error(message)))
        await overlay.clear()
        await control.stop()
    }

    // MARK: Messages

    private static func reason(for error: TranslationError) -> String {
        switch error {
        case .timeout:
            return "the request timed out"
        case .network:
            return "no internet connection"
        case .service(let statusCode, _):
            return "the service returned an error (\(statusCode))"
        case .invalidResponse:
            return "the service sent an invalid response"
        case .invalidAPIKey:
            return "the API key is missing or invalid"
        }
    }

    private static func message(forStartError error: Error) -> String {
        if let error = error as? CaptureError { return error.userMessage }
        if let error = error as? TranslationControl.ControlError { return error.userMessage }
        return error.localizedDescription
    }
}
