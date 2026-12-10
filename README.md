# GlossaPane

CSCI 4830 — Introduction to Software Engineering, Fall 2026, University of Nebraska at Omaha.

GlossaPane captures text from a selected screen source, recognizes it using Apple Vision, translates the text and places translated labels over the source. It runs on macOS and offers Apple Translation (local), Google Cloud Translation and OpenAI.

## Run the application

For the free demonstration, use a Mac with macOS 26 or later and Swift 6.4 or newer with a compatible Xcode SDK. The project was tested with Swift 6.4.2 and Xcode 27.2 on Apple silicon.

**First time using GlossaPane?** Follow the [installation and PDF demonstration tutorial](INSTALLATION.md). Apple Translation does not require an API key or a billing account.

From the repository root:

```sh
swift build --package-path GlossaApp
swift run --package-path GlossaApp GlossaApp
```

Keep Terminal running while using the app. Grant screen recording permission, prepare the language pair, select a source and accept the privacy notice before starting.

## Repository structure

- [GlossaApp](GlossaApp/README.md): SwiftUI interface, provider selection, key storage and AppKit overlay windows.
- [GlossaCapture](GlossaCapture/README.md): permission, source capture, change detection, OCR, settings and start/stop control.
- [GlossaTranslation](GlossaTranslation/README.md): service adapters, translation results and context cache.
- [GlossaIntegration](GlossaIntegration/README.md): OCR adapter, translation pipeline and error handling.

## Testing

On December 9, 2026, GlossaApp built and all 123 automated tests passed on main at [daa5860](https://github.com/UNO-CSCI4830/GlossaPane/commit/daa5860): 72 capture, 28 translation and 23 integration tests. Live Apple Translation was demonstrated in English to Portuguese and English to Spanish, including The Little Prince PDF. The tests do not establish that every SRS acceptance criterion is met. Live cloud calls, exact alignment timing, long-session reliability and performance targets remain unverified. See [bug management](BUG_MANAGEMENT.md) and [product backlog](PRODUCT_BACKLOG.md).

## Project records

- [Original SRS](GlossaPane_SRS.docx)
- [Installation and usage tutorial](INSTALLATION.md)
- [Issues](https://github.com/UNO-CSCI4830/GlossaPane/issues)
- [Pull requests](https://github.com/UNO-CSCI4830/GlossaPane/pulls)
- [Wiki](https://github.com/UNO-CSCI4830/GlossaPane/wiki)
- [UI and overlay implementation, PR #37](https://github.com/UNO-CSCI4830/GlossaPane/pull/37)

ChatGPT was used during the final development stage to generate and revise the UI and translation adapters, assist with debugging, overlay improvements, tests and documentation. The team’s existing packages were retained. Pedro built and tested the resulting application on his Mac. The SRS remains unchanged; the backlog records current scope and remaining gaps. Windows is not supported by this application.
