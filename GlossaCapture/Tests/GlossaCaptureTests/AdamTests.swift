// AJ Oltmer - Project Assignment 3: Unit Tests
//
// Framework: Swift Testing (import Testing, @Suite, @Test, #expect), the team's shared framework.
//
// Methods under test (none are tested by another team member):
//   1. ChangeDetector.evaluate(_:)            FR8
//   2. ChangeDetector.changedFraction(_:_:)   FR8
//   3. PermissionGate.checkBeforeStart()      FR6
//   4. CaptureController.runCycle()           FR7 + FR8
//
// Each suite uses only the fakes defined in this file: no screen, network,
// clock, disk or shared state, so every test is fast, isolated and repeatable.
//
// Run one suite:   swift test --filter AJ_ChangeDetectorEvaluateTests
// Run all four:    swift test --filter AJ_

import Foundation
import Testing
@testable import GlossaCapture

// MARK: - Test fixtures (private to this file)

/// A 10 x 10 frame (100 pixels), so each changed pixel is exactly 1 percent.
/// The first `changedPixels` pixels are white; the rest are black.
private func ajFrame(changedPixels: Int = 0,
                     width: Int = 10,
                     height: Int = 10,
                     source: CaptureSource = .display(id: "1")) -> CapturedFrame {
    var pixels = [UInt32](repeating: 0xFF00_0000, count: width * height)
    for index in 0..<min(changedPixels, pixels.count) {
        pixels[index] = 0xFFFF_FFFF
    }
    return CapturedFrame(
        width: width,
        height: height,
        pixels: pixels,
        screenFrame: ScreenRect(x: 0, y: 0, width: Double(width), height: Double(height)),
        scale: 1,
        source: source,
        capturedAt: Date(timeIntervalSince1970: 0)   // fixed time keeps frames deterministic
    )
}

/// Stands in for the operating system's screen recording permission.
private final class AJFakePermission: ScreenRecordingPermission, @unchecked Sendable {
    private let lock = NSLock()
    private var status: PermissionStatus
    private let grantOnRequest: Bool
    private var requests = 0

    init(status: PermissionStatus, grantOnRequest: Bool = false) {
        self.status = status
        self.grantOnRequest = grantOnRequest
    }

    var requestCount: Int { lock.withLock { requests } }

    func currentStatus() -> PermissionStatus { lock.withLock { status } }

    func request() -> PermissionStatus {
        lock.withLock {
            requests += 1
            if grantOnRequest { status = .granted }
            return status
        }
    }

    @MainActor func openSystemSettings() {}
}

/// Stands in for ScreenCaptureKit. Plays back a script of results in order and
/// records which source it was asked to capture.
private actor AJScriptedCapturer: ScreenCapturer {
    enum Step {
        case frame(CapturedFrame)
        case fail
    }

    private var script: [Step]
    private(set) var requestedSources: [CaptureSource] = []

    init(_ script: [Step]) {
        self.script = script
    }

    var captureCount: Int { requestedSources.count }

    func capture(_ source: CaptureSource) async throws -> CapturedFrame {
        requestedSources.append(source)
        guard !script.isEmpty else { throw CaptureError.failed("script finished") }
        switch script.removeFirst() {
        case .frame(let frame):
            return frame
        case .fail:
            throw CaptureError.failed("scripted failure")
        }
    }
}

// MARK: - 1. ChangeDetector.evaluate(_:)

@Suite("AJ 1 - ChangeDetector.evaluate")
struct AJ_ChangeDetectorEvaluateTests {

    @Test("First frame is always processed")
    func firstFrameIsProcessed() {
        var detector = ChangeDetector()

        #expect(detector.evaluate(ajFrame()) == .process(changedFraction: 1))
    }

    @Test("Identical frame is skipped")
    func identicalFrameIsSkipped() {
        var detector = ChangeDetector()
        _ = detector.evaluate(ajFrame())

        #expect(detector.evaluate(ajFrame()) == .skip(changedFraction: 0))
    }

    @Test("1% change (below the 2% threshold) is skipped")
    func belowThresholdIsSkipped() {
        var detector = ChangeDetector()
        _ = detector.evaluate(ajFrame())

        #expect(detector.evaluate(ajFrame(changedPixels: 1)) == .skip(changedFraction: 0.01))
    }

    @Test("Exactly 2% change (the boundary) is processed")
    func exactlyAtThresholdIsProcessed() {
        var detector = ChangeDetector()
        _ = detector.evaluate(ajFrame())

        #expect(detector.evaluate(ajFrame(changedPixels: 2)) == .process(changedFraction: 0.02))
    }

    @Test("3% change (above the threshold) is processed")
    func aboveThresholdIsProcessed() {
        var detector = ChangeDetector()
        _ = detector.evaluate(ajFrame())

        #expect(detector.evaluate(ajFrame(changedPixels: 3)) == .process(changedFraction: 0.03))
    }

    @Test("A frame with a different size is processed")
    func sizeChangeIsProcessed() {
        var detector = ChangeDetector()
        _ = detector.evaluate(ajFrame(width: 10, height: 10))

        #expect(detector.evaluate(ajFrame(width: 20, height: 10)) == .process(changedFraction: 1))
    }

    @Test("Skipped frames do not replace the comparison frame, so small changes add up")
    func skippedFrameIsNotTheNewReference() {
        var detector = ChangeDetector()
        _ = detector.evaluate(ajFrame(changedPixels: 0))

        #expect(detector.evaluate(ajFrame(changedPixels: 1)) == .skip(changedFraction: 0.01))
        #expect(detector.evaluate(ajFrame(changedPixels: 2)) == .process(changedFraction: 0.02))
    }

    @Test("A processed frame becomes the new comparison frame")
    func processedFrameIsTheNewReference() {
        var detector = ChangeDetector()
        _ = detector.evaluate(ajFrame(changedPixels: 0))
        _ = detector.evaluate(ajFrame(changedPixels: 50))

        #expect(detector.evaluate(ajFrame(changedPixels: 50)) == .skip(changedFraction: 0))
    }

    @Test("A custom threshold is respected")
    func customThresholdIsUsed() {
        var detector = ChangeDetector(threshold: 0.5)
        _ = detector.evaluate(ajFrame())

        #expect(detector.evaluate(ajFrame(changedPixels: 49)) == .skip(changedFraction: 0.49))
        #expect(detector.evaluate(ajFrame(changedPixels: 50)) == .process(changedFraction: 0.5))
    }

    @Test("After reset, the next frame is treated as the first frame")
    func resetStartsOver() {
        var detector = ChangeDetector()
        _ = detector.evaluate(ajFrame())
        detector.reset()

        #expect(detector.evaluate(ajFrame()) == .process(changedFraction: 1))
    }
}

// MARK: - 2. ChangeDetector.changedFraction(_:_:)

@Suite("AJ 2 - ChangeDetector.changedFraction")
struct AJ_ChangeDetectorChangedFractionTests {

    @Test("Identical images return 0")
    func identicalImagesReturnZero() {
        #expect(ChangeDetector.changedFraction([1, 2, 3, 4], [1, 2, 3, 4]) == 0)
    }

    @Test("Completely different images return 1")
    func allPixelsChangedReturnsOne() {
        #expect(ChangeDetector.changedFraction([1, 2, 3, 4], [5, 6, 7, 8]) == 1)
    }

    @Test("One of four pixels changed returns 0.25")
    func onePixelOfFourReturnsQuarter() {
        #expect(ChangeDetector.changedFraction([1, 2, 3, 4], [1, 2, 3, 9]) == 0.25)
    }

    @Test("The position of the changed pixel does not matter")
    func positionDoesNotMatter() {
        let first = ChangeDetector.changedFraction([1, 2, 3, 4], [9, 2, 3, 4])
        let last = ChangeDetector.changedFraction([1, 2, 3, 4], [1, 2, 3, 9])

        #expect(first == last)
    }

    @Test("Comparing a to b gives the same result as b to a")
    func resultIsSymmetric() {
        let a: [UInt32] = [1, 2, 3, 4, 5]
        let b: [UInt32] = [1, 0, 3, 0, 5]

        #expect(ChangeDetector.changedFraction(a, b) == ChangeDetector.changedFraction(b, a))
        #expect(ChangeDetector.changedFraction(a, b) == 0.4)
    }

    @Test("Two empty images return 0")
    func emptyImagesReturnZero() {
        #expect(ChangeDetector.changedFraction([], []) == 0)
    }

    @Test("Images with different pixel counts are treated as fully changed")
    func differentLengthsReturnOne() {
        #expect(ChangeDetector.changedFraction([1, 2, 3], [1, 2, 3, 4]) == 1)
    }

    @Test("Works on a full-size 1920 x 1080 image")
    func largeImage() {
        let count = 1920 * 1080
        let before = [UInt32](repeating: 0, count: count)
        var after = before
        for index in 0..<(count / 10) { after[index] = 1 }   // exactly 10% changed

        #expect(ChangeDetector.changedFraction(before, after) == 0.1)
    }
}

// MARK: - 3. PermissionGate.checkBeforeStart()

@Suite("AJ 3 - PermissionGate.checkBeforeStart")
struct AJ_PermissionGateCheckBeforeStartTests {

    @Test("Already granted: allows start without asking the system")
    func grantedAllowsStartWithoutRequest() {
        let permission = AJFakePermission(status: .granted)
        let gate = PermissionGate(permission: permission)

        #expect(gate.checkBeforeStart() == .granted)
        #expect(permission.requestCount == 0)
    }

    @Test("Not granted, user allows it at the system prompt: allows start")
    func requestThatIsGrantedAllowsStart() {
        let permission = AJFakePermission(status: .notGranted, grantOnRequest: true)
        let gate = PermissionGate(permission: permission)

        #expect(gate.checkBeforeStart() == .granted)
        #expect(permission.requestCount == 1)
    }

    @Test("Not granted and still denied: asks once, then returns the explanation")
    func deniedReturnsExplanation() {
        let permission = AJFakePermission(status: .notGranted)
        let gate = PermissionGate(permission: permission)

        #expect(gate.checkBeforeStart() == .needsPermission(explanation: PermissionGate.explanation))
        #expect(permission.requestCount == 1)
    }

    @Test("The explanation says why permission is needed and how screen data is handled")
    func explanationContent() {
        let gate = PermissionGate(permission: AJFakePermission(status: .notGranted))

        guard case .needsPermission(let explanation) = gate.checkBeforeStart() else {
            Issue.record("expected .needsPermission")
            return
        }
        #expect(explanation.contains("Screen Recording"))
        #expect(explanation.contains("never saved"))
        #expect(explanation.contains("System Settings"))
    }

    @Test("Clicking Start again while still denied asks again and still blocks")
    func repeatedChecksWhileDenied() {
        let permission = AJFakePermission(status: .notGranted)
        let gate = PermissionGate(permission: permission)

        _ = gate.checkBeforeStart()
        let second = gate.checkBeforeStart()

        #expect(second == .needsPermission(explanation: PermissionGate.explanation))
        #expect(permission.requestCount == 2)
    }

    @Test("Once permission is granted, later checks pass without asking")
    func laterChecksAfterGrant() {
        let permission = AJFakePermission(status: .notGranted, grantOnRequest: true)
        let gate = PermissionGate(permission: permission)

        #expect(gate.checkBeforeStart() == .granted)
        #expect(gate.checkBeforeStart() == .granted)
        #expect(permission.requestCount == 1)
    }
}

// MARK: - 4. CaptureController.runCycle()

@Suite("AJ 4 - CaptureController.runCycle")
struct AJ_CaptureControllerRunCycleTests {

    /// A controller with permission granted and the given capture script.
    private func makeController(_ script: [AJScriptedCapturer.Step])
        -> (CaptureController, AJScriptedCapturer) {
        let capturer = AJScriptedCapturer(script)
        let controller = CaptureController(
            capturer: capturer,
            permission: AJFakePermission(status: .granted)
        )
        return (controller, capturer)
    }

    @Test("Returns nil and captures nothing when capture was never started")
    func notStartedReturnsNil() async {
        let (controller, capturer) = makeController([.frame(ajFrame())])

        #expect(await controller.runCycle() == nil)
        #expect(await capturer.captureCount == 0)
    }

    @Test("Captures the selected source")
    func capturesSelectedSource() async throws {
        let region = CaptureSource.region(x: 10, y: 20, width: 300, height: 200)
        let (controller, capturer) = makeController([.frame(ajFrame(source: region))])
        try await controller.begin(source: region)

        _ = await controller.runCycle()

        #expect(await capturer.requestedSources == [region])
    }

    @Test("First captured frame is sent on to OCR")
    func firstFrameIsChanged() async throws {
        let frame = ajFrame()
        let (controller, _) = makeController([.frame(frame)])
        try await controller.begin(source: .display(id: "1"))

        #expect(await controller.runCycle() == .changed(frame))
    }

    @Test("A frame with less than 2% change is reported as unchanged")
    func smallChangeIsUnchanged() async throws {
        let (controller, _) = makeController([.frame(ajFrame()), .frame(ajFrame(changedPixels: 1))])
        try await controller.begin(source: .display(id: "1"))
        _ = await controller.runCycle()

        #expect(await controller.runCycle() == .unchanged)
    }

    @Test("A frame with 2% or more change is sent on to OCR")
    func largeChangeIsChanged() async throws {
        let changed = ajFrame(changedPixels: 5)
        let (controller, _) = makeController([.frame(ajFrame()), .frame(changed)])
        try await controller.begin(source: .display(id: "1"))
        _ = await controller.runCycle()

        #expect(await controller.runCycle() == .changed(changed))
    }

    @Test("One failed capture is reported and capture keeps running")
    func singleFailureKeepsRunning() async throws {
        let (controller, _) = makeController([.fail])
        try await controller.begin(source: .display(id: "1"))

        #expect(await controller.runCycle() == .captureFailed(consecutiveFailures: 1))
        #expect(await controller.isRunning)
    }

    @Test("Three failures in a row stop capture with \"Screen capture failed\"")
    func threeFailuresStop() async throws {
        let (controller, _) = makeController([.fail, .fail, .fail])
        try await controller.begin(source: .display(id: "1"))

        #expect(await controller.runCycle() == .captureFailed(consecutiveFailures: 1))
        #expect(await controller.runCycle() == .captureFailed(consecutiveFailures: 2))
        #expect(await controller.runCycle() == .stopped(message: "Screen capture failed"))
        #expect(await controller.isRunning == false)
    }

    @Test("A successful capture resets the failure count")
    func successResetsFailureCount() async throws {
        let (controller, _) = makeController([.fail, .fail, .frame(ajFrame()), .fail])
        try await controller.begin(source: .display(id: "1"))
        _ = await controller.runCycle()
        _ = await controller.runCycle()
        _ = await controller.runCycle()

        #expect(await controller.runCycle() == .captureFailed(consecutiveFailures: 1))
        #expect(await controller.isRunning)
    }

    @Test("After stop, returns nil and does not capture again")
    func stoppedReturnsNil() async throws {
        let (controller, capturer) = makeController([.frame(ajFrame()), .frame(ajFrame())])
        try await controller.begin(source: .display(id: "1"))
        _ = await controller.runCycle()

        await controller.stop()

        #expect(await controller.runCycle() == nil)
        #expect(await capturer.captureCount == 1)
    }

    @Test("After capture stops from failures, later cycles return nil")
    func afterFailureStopReturnsNil() async throws {
        let (controller, capturer) = makeController([.fail, .fail, .fail, .frame(ajFrame())])
        try await controller.begin(source: .display(id: "1"))
        for _ in 0..<3 { _ = await controller.runCycle() }

        #expect(await controller.runCycle() == nil)
        #expect(await capturer.captureCount == 3)
    }
}
