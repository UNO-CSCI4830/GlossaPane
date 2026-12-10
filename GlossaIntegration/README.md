# GlossaIntegration

This module connects GlossaCapture and GlossaTranslation. The application uses it to coordinate capture, OCR, translation and the overlay renderer.

## Main components

| Requirement | Implementation |
|---|---|
| FR10 — Pass recognized text to translation | `OCRTranslationAdapter.swift` converts OCR lines into positioned translation requests, retaining order and target language; empty OCR returns no request. |
| FR14 — Handle translation failures | `TranslationPipeline.swift` retries recoverable errors, displays a notice and adds a reason after three consecutive translation failures. Invalid keys and unrecoverable failures enter the Error state. |
| FR20 — Coordinate the pipeline | `TranslationPipeline.swift` manages Stopped, Running and Error states and coordinates each stage. |

The pipeline skips unchanged frames, clears overlays for empty OCR results and replaces overlays on a successful translation. Stop cancels work and rejects late results. `OverlayPresenting` defines the renderer interface; GlossaApp implements it in `ScreenOverlay.swift`.

The task type mismatch that originally prevented compilation was fixed in [67c12bf](https://github.com/UNO-CSCI4830/GlossaPane/commit/67c12bf). The fix is included in main through [PR #37](https://github.com/UNO-CSCI4830/GlossaPane/pull/37).

## Run the tests

```sh
swift test --package-path GlossaIntegration
```

All 23 integration tests passed on December 9, 2026 on macOS at [daa5860](https://github.com/UNO-CSCI4830/GlossaPane/commit/daa5860). Tests cover adapter conversion, state transitions, empty and unchanged frames, failure recovery, cancellation and call ordering. They use controlled dependencies for many scenarios.

## Run the complete workflow

The full application is in GlossaApp. Follow [the installation and PDF demonstration tutorial](../INSTALLATION.md). Live local translation was demonstrated on macOS. Cloud requests, exact overlay alignment timing and all long-session acceptance criteria remain unverified.
