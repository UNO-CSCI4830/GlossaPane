# GlossaPane — installation and usage tutorial

This guide is for a first-time evaluator of the CSCI 4830 project. The easiest demonstration uses Apple Translation, so there is no need to create an API account, pay for requests or obtain a team member's key.

## 1. Requirements

- A Mac running macOS 26 or later for the Apple Translation adapter. The application is macOS-specific. Earlier macOS compatibility is not verified; Windows is not supported.
- Xcode with a macOS SDK that includes the macOS 26 Translation APIs and Swift 6.4 or newer. The exact tested setup was Swift 6.4.2, Xcode 27.2 and macOS 27.2 on Apple silicon. A different Mac/toolchain may require additional verification.
- Git or an extracted repository ZIP; access to the course repository if it is restricted.
- Screen recording permission and an internet connection for the first language download. Local translation needs no API key.

Check the installed tools in Terminal:

```sh
swift --version
xcodebuild -version
```

If Xcode is not configured, install/open a compatible Xcode, complete its setup and select its developer directory (adjust the path if Xcode is installed elsewhere):

```sh
sudo xcode-select --switch /Applications/Xcode.app/Contents/Developer
```

If the Swift toolchain is older than 6.4, update Xcode rather than editing the package manifests. A compatible Mac is required to reproduce the free demo.

## 2. Get the code and launch

Open Terminal and run the following from the folder where you want the repository:

```sh
cd "$HOME/Documents"
git clone https://github.com/UNO-CSCI4830/GlossaPane.git
cd GlossaPane
git switch main
git log -1 --oneline
swift build --package-path GlossaApp
swift run --package-path GlossaApp GlossaApp
```

If the repository is already cloned, enter its folder and use `git pull --ff-only origin main` instead of cloning again. For a downloaded ZIP, extract it, then use `cd` to enter the extracted project root (the folder containing GlossaApp, GlossaCapture, GlossaTranslation and GlossaIntegration) and run the two Swift commands. No GitHub login is needed after a source ZIP has been obtained.

The first build may take longer than subsequent launches. When the main GlossaPane window opens, keep Terminal running; closing the running Terminal session can terminate the app. Use Command-Tab or the Dock if the app opens behind another window.

## 3. Allow screen recording

1. In GlossaPane, click **Open Screen Recording Settings**, or click **Refresh sources** and respond to the system prompt.
2. In System Settings > Privacy & Security > Screen Recording (the name may be Screen & System Audio Recording), allow the listed GlossaApp or its launching process, such as Terminal.
3. If macOS asks you to quit and reopen, do so. Return to the repository root and run `swift run --package-path GlossaApp GlossaApp` again.
4. Click **Refresh sources**. The window/display menu should populate. The app lists visible titled windows; minimized windows and some system windows are filtered out.

## 4. Free live translation demonstration

Suggested sample: [The Little Prince PDF](https://andonovicmilica.wordpress.com/wp-content/uploads/2018/07/the_little_prince.pdf). Open it in Safari or download it and open it in Preview. Any non-sensitive English document with clearly readable text also works. Go to a page of prose (not just the cover) and zoom in until the text is comfortably legible.

| Control | Setting for the first demo |
|---|---|
| Source | Window |
| Window | The open Safari or Preview PDF window |
| Provider | Apple Translation (Free) |
| Language (target) | Spanish (or Portuguese) |
| Source language | English |
| API key | Not needed |

1. Open the document before clicking **Refresh sources**. Choose **Window**, then select the document from the window menu.
2. In the Translation section, select Apple Translation (Free), English as Source language and Spanish as Language. Select different source and target languages.
3. Click **Prepare languages** and approve any download prompt. Continue when the notice says **Languages are ready for on-device translation.** A first-time download requires internet. If the language pair is unsupported, select another supported pair and prepare it.
4. Check **I agree to screen capture** and click **Start**. Bring the selected document window forward without minimizing it. Leave it visible.
5. The status should change to **Running**. Translated labels should appear over the English text. Dense pages can take longer and may have overlapping or clipped labels. Zoom in or choose a simpler page if needed.
6. Scroll to another page or move the source window to observe updated overlays. Small changes below the pixel-change threshold may be skipped. To test click-through behavior, click the document through a translated label.
7. Return to GlossaPane and click **Stop**. Capture should stop and overlays disappear. Stop before changing language or source; choose a different language and prepare it to repeat the demo.

This demonstrates capture, OCR, translation and overlay integration without a paid service. The recorded project demo showed Portuguese overlays in Safari and Spanish overlays on the PDF. It did not establish exact timing or every acceptance criterion.

## 5. Other controls

| Control | What it does |
|---|---|
| Display | Captures the selected connected display. Use only a non-sensitive screen. |
| Region | Enter X/Y and width/height in screen points from the main display's top-left. Minimum size is 50 by 50 points; mouse dragging is not implemented. |
| Preview overlay | Shows a sample overlay without capture or translation. Click Stop to dismiss it. |
| Clear context | Clears the current run's translation cache. |
| Stop | Stops capture, cancels pipeline work and clears overlays. |

Optional cloud providers: choose Google Cloud Translation or OpenAI (ChatGPT), supply your own valid key, click **Save key** and accept the selected provider's privacy notice. Cloud use can incur charges and sends recognized text to the provider. Keys are stored separately in Keychain. Never commit or distribute API keys. The free Apple demo is preferred; live cloud calls were not verified.

## 6. Run the automated tests

Quit GlossaPane first, then run from the project root:

```sh
swift build --package-path GlossaApp &&
swift test --package-path GlossaCapture &&
swift test --package-path GlossaTranslation &&
swift test --package-path GlossaIntegration
```

Expected results for the tested source revision:

| Package | Recorded passing tests |
|---|---:|
| GlossaCapture | 72 |
| GlossaTranslation | 28 |
| GlossaIntegration | 23 |
| Total | 123 |

The application build and all 123 tests passed with zero failures on December 9, 2026 at main commit [daa5860](https://github.com/UNO-CSCI4830/GlossaPane/commit/daa5860). Tests do not require an API key. The later [documentation commit](https://github.com/UNO-CSCI4830/GlossaPane/commit/9e4a74e) did not modify Swift code. Record new test outcomes rather than assuming the same result on a different Mac.

## 7. Troubleshooting

| Symptom | What to check |
|---|---|
| Unsupported Swift tools version | Run `swift --version`; select/install compatible Xcode with Swift 6.4 or newer. |
| Translation framework/API unavailable | Use macOS 26 or newer for Apple Translation and an SDK with those APIs. Do not remove compiler safety checks. |
| No windows in menu | Open the document first, ensure it is not minimized, grant screen recording permission, restart if prompted and refresh sources. |
| Prepare languages is disabled | Source and target are the same; choose different languages. |
| Language download fails | Check internet access and choose a supported pair. Prepare languages again. |
| Start reports a missing source or consent | Select a valid display/window or enter valid region coordinates, and accept the privacy notice. |
| Running but no translation | Check the selected source language, visible text, permission and language preparation; try a simple page or higher zoom. Stop and restart if needed. |
| Text overlaps or alignment is imperfect | Increase document zoom or use a shorter passage. Line-based overlay layout and timing are known limitations. |
| App does not appear | Check the Dock or use Command-Tab. Look for errors in Terminal. |
| Need to quit | Click Stop, then quit the application. If still running in Terminal, Control-C terminates it. |

For a reproducible issue, record the commit, macOS and Swift versions, the source/language pair, observed behavior and relevant output. The original requirements and remaining gaps are in the [SRS](GlossaPane_SRS.docx), [product backlog](PRODUCT_BACKLOG.md) and [bug management](BUG_MANAGEMENT.md).
