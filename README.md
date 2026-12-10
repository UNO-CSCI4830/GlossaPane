# GlossaPane

CSCI 4830 — Introduction to Software Engineering, Fall 2026, University of Nebraska at Omaha.

GlossaPane is a macOS screen translation prototype. It captures a selected display, application window or coordinate-based region, recognizes text using Apple Vision, translates the recognized text and displays translated overlays. Apple Translation is the default local provider; Google Cloud Translation and OpenAI are optional cloud providers requiring separate API keys.

## Run the application

From the repository root on a Mac with a compatible Swift toolchain (Swift 6.4 or newer):

```sh
swift build --package-path GlossaApp
swift run --package-path GlossaApp GlossaApp
```

The local Apple provider requires macOS 26 or later in this implementation. Prepare the source and target languages before starting. Screen recording permission and explicit consent are required. See [installation and demo instructions](INSTALLATION.md).

## Repository structure

- [GlossaApp](GlossaApp/README.md): SwiftUI controls, provider selection, Keychain support and AppKit overlays.
- [GlossaCapture](GlossaCapture/README.md): capture, permission, change detection, OCR and settings.
- [GlossaTranslation](GlossaTranslation/README.md): translation providers, caching and protected terms.
- [GlossaIntegration](GlossaIntegration/README.md): OCR adapter, pipeline coordination, state and errors.

## Testing

On December 9, 2026, the application built and all 123 automated tests passed on main at [daa5860](https://github.com/UNO-CSCI4830/GlossaPane/commit/daa5860), using Swift 6.4.2 and Xcode 27.2 on an Apple silicon Mac. Capture: 72; translation: 28; integration: 23. Live Apple Translation was demonstrated in English-to-Portuguese and English-to-Spanish (including a PDF). Cloud API calls, exact overlay alignment timing, broader compatibility and all SRS acceptance criteria have not been verified. See [bug management](BUG_MANAGEMENT.md) and [product backlog](PRODUCT_BACKLOG.md).

## Project records

- [Original SRS](GlossaPane_SRS.docx)
- [Issues](https://github.com/UNO-CSCI4830/GlossaPane/issues)
- [Pull requests](https://github.com/UNO-CSCI4830/GlossaPane/pulls)
- [Wiki](https://github.com/UNO-CSCI4830/GlossaPane/wiki)
- [UI and overlay implementation, PR #37](https://github.com/UNO-CSCI4830/GlossaPane/pull/37)

ChatGPT assisted with the UI, added translation adapters, debugging, overlay improvements and additional tests. The resulting code was built and tested locally on macOS. The original SRS remains unchanged; the backlog records the implemented scope and remaining gaps. This implementation is macOS-specific; Windows is not implemented.
