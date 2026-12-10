# Installation and testing

## Requirements

- A Mac with Swift 6.4 or later and a compatible Xcode installation. The tested toolchain was Swift 6.4.2 / Xcode 27.2 on Apple silicon.
- macOS 26 or later for the free Apple Translation adapter. The package declares macOS 13 as a deployment target, but older-system compatibility is not verified.
- Screen recording permission for the application or its launching process.
- Internet access for initial Apple language downloads. No API key is required for Apple Translation. Optional cloud providers require a valid provider-specific API key and may incur charges.

## Build and launch

```sh
git clone https://github.com/UNO-CSCI4830/GlossaPane.git
cd GlossaPane
swift --version
xcodebuild -version
swift build --package-path GlossaApp
swift run --package-path GlossaApp GlossaApp
```

If already cloned, enter the existing repository rather than cloning again. Keep the Terminal process running while using the application. Quit GlossaPane to stop it.

## Demonstration with Apple Translation

1. Open a non-sensitive English document, such as [The Little Prince PDF](https://andonovicmilica.wordpress.com/wp-content/uploads/2018/07/the_little_prince.pdf), in Safari or Preview.
2. In GlossaPane, choose Apple Translation (Free), English as the source language and Spanish or Portuguese as the target language.
3. Click Prepare languages and approve any download. Choose different supported languages.
4. Click Refresh sources. If permission is denied, use Open Screen Recording Settings, allow the relevant process in Privacy & Security, restart if required and refresh again.
5. Choose Window, then select the document window. Accept the screen capture notice and click Start. Keep the window visible. The app should display translated text over the selected source. Zoom in if the text is too dense.
6. Click Stop to end the capture and remove overlays. Preview overlay is a separate sample and does not prove that translation works.

Display and coordinate-based region selection are also available. A region must be at least 50 by 50 points in the UI. Interactive drag selection is not implemented. Stop translation before changing source or target language.

## Optional cloud providers

Choose Google Cloud Translation or OpenAI (ChatGPT), enter your own API key and click Save key. The keys are stored separately in Keychain. Recognized text is sent to the chosen provider only after consent. Use non-sensitive text; never commit or share credentials. Live cloud calls have not been verified in the final test record. OpenAI adapter tests use controlled responses rather than a live service.

## Automated tests

From the repository root:

```sh
swift test --package-path GlossaCapture
swift test --package-path GlossaTranslation
swift test --package-path GlossaIntegration
```

Recorded results on December 9, 2026 at commit daa5860: 72 capture, 28 translation, 23 integration — 123 total, zero failures. GlossaApp also built successfully. Record any new results with the exact commit and environment; automated tests do not establish all manual or nonfunctional acceptance criteria.
