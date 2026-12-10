# GlossaCapture

The capture and OCR module for GlossaPane. ScreenCaptureKit discovers and captures displays, application windows and coordinate-based screen regions on macOS. Apple Vision recognizes text and returns screen coordinates for the integration package.

## Requirements and implementation

| Requirement | Implementation |
|---|---|
| FR1 — Start and stop | `TranslationControl.swift` |
| FR2–FR4 — Display, window and region sources | `CaptureSource.swift`, `SystemScreenCapturer.swift`; graphical selection is in GlossaApp |
| FR6 — Screen recording permission | `ScreenPermission.swift` (`PermissionGate`, `SystemScreenRecordingPermission`) |
| FR7 — Capture selected source | `CaptureController.swift`, `SystemScreenCapturer.swift` |
| FR8 — Detect changes | `ChangeDetector.swift` |
| FR9 — OCR | `OCRService.swift` |
| FR19 — Saved settings | `UserSettingsStore.swift` |

Capture is scheduled once per second and stops after three consecutive capture failures. The change detector compares against the last processed frame, skips pixel changes below 2%, and processes a frame when its source, dimensions or position change. OCR converts Vision's normalized rectangles into screen coordinates. Capture and change detection keep frame data in memory.

## Run the tests

From the repository root:

```sh
swift test --package-path GlossaCapture
```

At commit [daa5860](https://github.com/UNO-CSCI4830/GlossaPane/commit/daa5860), all 72 capture tests passed on macOS on December 9, 2026. This includes source validation, permission logic, failure handling, change detection, the moved-window regression test, OCR geometry and settings. Some tests use controlled inputs; they do not prove all real-world capture scenarios.

## Try the command-line demo

On a compatible Mac, run:

```sh
swift run --package-path GlossaCapture CaptureDemo list
```

Grant screen recording permission when prompted and restart the launching app if required. To capture a particular source, substitute an ID from the list for `DISPLAY_ID` or `WINDOW_ID`:

```sh
swift run --package-path GlossaCapture CaptureDemo display DISPLAY_ID
swift run --package-path GlossaCapture CaptureDemo window WINDOW_ID
swift run --package-path GlossaCapture CaptureDemo region 100 200 500 300
```

Each capture demo runs for about ten seconds and prints changed/unchanged events. It does not display a translated overlay. For the full application, follow [the tutorial](../INSTALLATION.md).

## Remaining limits

The UI uses coordinate entry for regions (minimum 50 by 50 points), not drag selection. Dedicated display-disconnect and window-closed messages, multi-display behavior and exact movement timing still need acceptance testing. macOS-specific screen capture and OCR are not supported on Windows.
