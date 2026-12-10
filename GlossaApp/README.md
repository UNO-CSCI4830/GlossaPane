# GlossaApp — macOS UI and overlay

This executable connects the existing GlossaCapture, GlossaTranslation and GlossaIntegration Swift packages without replacing their source files. It requires the one-line integration fix (`private var inFlight: Task<CycleResult, Never>?` in TranslationPipeline.swift), Swift 6.4 and macOS 13 or later. The integration correction and this application were merged into main through PR #37. The application built on December 9, 2026 at commit daa5860 using Swift 6.4.2 and Xcode 27.2 on Apple silicon.

## Run from the repository root

```sh
swift build --package-path GlossaApp
swift run --package-path GlossaApp GlossaApp
```

1. Click **Preview overlay**. A sample label should appear over the primary display. Check that clicks pass through it and that **Stop** removes it. This preview is not a translation test.
2. Click **Refresh sources**. If necessary, grant Screen Recording permission in System Settings (macOS may require restarting the executable or the app that launched it). Refresh again. Choose a display or window. Region mode accepts manual screen coordinates, not mouse dragging.
3. Select **Apple Translation (Free)** (default), choose a source and target language, then click **Prepare languages** and approve the initial download. Requires macOS 26 or later for this adapter; after download it translates on-device without an API key. Alternatively select **OpenAI (ChatGPT)** or **Google Cloud Translation**, enter your own provider API key in the secure field and click **Save key**. The two keys are stored separately in Keychain. OpenAI uses GPT-4.1 mini over HTTPS with structured JSON output, the same Translator cache and positions, and a five-second timeout. ChatGPT subscriptions and API billing are separate. Do not distribute a shared key; this is a local bring-your-own-key prototype, not a production client deployment. Do not commit the key or include it in screenshots. The API may incur charges.
4. Open a simple non-sensitive text document or website in the chosen source. Choose a target language different from the source language. Accept the privacy notice for the selected provider, then click **Start**. Apple processes recognized text locally.
5. Check the Running label and translated overlay. Change the source text substantially and check for updated overlays. Click **Stop** and verify all panels disappear. Use a fixed source/window position initially.
6. Quit and reopen: check that the language and source category are restored. An exact window/display ID is intentionally not persisted.
7. Run the existing automated tests again:

```sh
swift test --package-path GlossaCapture
swift test --package-path GlossaTranslation
swift test --package-path GlossaIntegration
```

## Scope and known limitations

- FR1/FR2/FR3: graphical start/stop, display and window selection, refresh, status. Disconnected-display and closed-window-specific messages depend on the existing capture backend; not independently implemented here.
- FR4: coordinate entry and minimum size validation in points; mouse-drag region selection is not implemented.
- FR5: a fixed list of common languages, not a live complete service-language list. Stop and restart before switching languages. Older saved names (e.g. English) are mapped to codes at the UI boundary.
- FR16/FR17: click-through AppKit panels with opaque backgrounds and wrapped text (14 points or larger), replacing the prior set when translated results arrive. Behavior on real captures and multiple displays must be verified; unchanged text is not individually tracked during a changed-frame update.
- FR18: the change detector reprocesses a frame when the window position changes, even with identical pixels. Timing and minimize/restore behavior still need manual verification.
- FR19/FR20: settings are loaded at launch, and the UI connects to the existing pipeline. This does not establish that the full end-to-end app passes all SRS criteria.
- NFR4: explicit consent is required before Start; the existing capture library keeps images in memory; Apple translates locally, while cloud providers transmit recognized text. No broader security, privacy, performance, long-session or usability certification is claimed.
- All 123 automated tests passed on main at daa5860 (72 capture, 28 translation, 23 integration). Live Apple Translation was demonstrated in Portuguese and Spanish, including the PDF example. The GUI has no separate automated test suite; complete manual acceptance remains outstanding.

## OpenAI provider tests

Run `swift test --package-path GlossaTranslation --filter OpenAITranslationServiceTests`. These tests check request construction, result decoding, protected terms, and empty input, without a real API key. Live API behavior and latency remain unverified; the provider menu was built and displayed on macOS. Screen text is sent to the selected provider only after consent. Switching providers resets consent. `store: false` is not a guarantee of zero provider retention. Use only non-sensitive sample text.


## Apple Translation provider

The optional local provider uses Apple TranslationSession with installed language packs and a user-selected source language. It does not automatically detect the source language. Not every language pair is supported. It preserves protected cached terms by translating surrounding plain text separately, which may affect grammar. Live English-to-Portuguese translation in Safari and English-to-Spanish translation of the PDF were demonstrated on the feature branch. The merged main build and automated tests passed. Additional manual checks, including Stop and exact alignment timing, should be recorded separately. The original Google and OpenAI cloud providers remain available. The original SRS describes a cloud service with automatic detection; local translation is an additional option, not proof that those acceptance criteria are met.

## PDF demonstration (manual test)

Example: [The Little Prince PDF](https://andonovicmilica.wordpress.com/wp-content/uploads/2018/07/the_little_prince.pdf). Open a page with English prose in Preview or Safari, zoom to roughly 125–150% (or higher if needed), select that window, prepare English to Portuguese in Apple Translation and accept the capture notice. Start, verify the translated text, turn to another page, move the window slightly, and Stop. Record actual results and screenshots; dense lines may still truncate if there is not enough space for a 14-point overlay. Do not claim FR18's one-second target or all other SRS acceptance criteria unless separately measured.
