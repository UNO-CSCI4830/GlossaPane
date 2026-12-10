# GlossaApp

The macOS user interface for GlossaPane. It connects the capture, OCR and translation packages to a SwiftUI control window and click-through AppKit translation overlays.

## Run the app

From the repository root, on a Mac with a compatible Swift 6.4+ toolchain:

```sh
swift build --package-path GlossaApp
swift run --package-path GlossaApp GlossaApp
```

For the free Apple provider, use macOS 26 or later. [Installation and usage tutorial](../INSTALLATION.md) explains the first launch, permissions, language download and PDF demonstration.

## Controls

- Source: Display, Window or Region. Use **Refresh sources** to populate the menus; enter coordinates for a region.
- Provider: Apple Translation (Free), OpenAI (ChatGPT) or Google Cloud Translation. Apple uses on-device translation with downloaded language packs. Cloud providers require separate API keys and may incur charges.
- Language: target language. With Apple, also choose the source language and click **Prepare languages**. Different source and target languages are required.
- Accept the capture/privacy notice and click **Start**. Click **Stop** before changing a source or language. **Clear context** clears the current translator's cache.
- **Preview overlay** displays a sample label without making a translation request. **Stop** dismisses it.

## Verification

GlossaApp built successfully on macOS on December 9, 2026 using Swift 6.4.2 and Xcode 27.2, at the tested main commit [daa5860](https://github.com/UNO-CSCI4830/GlossaPane/commit/daa5860). All 123 package tests passed (72 capture, 28 translation, 23 integration). Live English-to-Portuguese and English-to-Spanish overlays were demonstrated, including The Little Prince PDF. There is no separate automated GUI test suite.

## Known limitations

Region selection is coordinate-based; mouse dragging is not implemented. The language list is fixed; not every Apple pair is supported. Source and target language cannot be changed while running. Only the target language and source category are persisted, not exact source IDs. Translated lines may exceed their original bounds, especially in dense text. Movement triggers fresh processing but one-second alignment and minimize/restore acceptance are not measured. Live Google/OpenAI calls and all nonfunctional targets remain unverified. For the demo, choose a visible document window and zoom in for readability.

The local provider processes recognized text on the Mac. Cloud providers send recognized text to the selected service after consent; their keys are stored separately in Keychain. Use a non-sensitive document for testing.
