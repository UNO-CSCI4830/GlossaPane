# Product backlog

Final implementation review, December 9, 2026. Original owners and priorities are from the SRS, not a claim about final contributions. The status column distinguishes implemented or demonstrated features from unverified acceptance criteria. GitHub issue closure state is not established by this source snapshot.

| ID | Requirement | Original owner | Priority | Status / remaining acceptance work | Issue |
|---|---|---|---|---|---|
| FR1 | Start / stop | Pedro | 1 | Implemented: start/stop controls and automated state tests passed; all manual acceptance checks not recorded. | [#1](https://github.com/UNO-CSCI4830/GlossaPane/issues/1) |
| FR2 | Entire display | Bryan | 1 | Partial: named display picker and capture backend; full-display demo and disconnect-specific behavior not verified. | [#2](https://github.com/UNO-CSCI4830/GlossaPane/issues/2) |
| FR3 | Application window | Bryan | 2 | Demonstrated: window enumeration and Safari/PDF window capture; closed-window-specific notice not verified. | [#3](https://github.com/UNO-CSCI4830/GlossaPane/issues/3) |
| FR4 | Screen region | Bryan | 2 | Partial: coordinate entry and UI minimum of 50 × 50 points; mouse-drag selection not implemented; live region test not recorded. | [#4](https://github.com/UNO-CSCI4830/GlossaPane/issues/4) |
| FR5 | Target language | Emanuel | 1 | Demonstrated: fixed language menu; Portuguese and Spanish translations. Full dynamic service language list not implemented. | [#5](https://github.com/UNO-CSCI4830/GlossaPane/issues/5) |
| FR6 | Recording permission | AJ | 1 | Implemented: OS permission request, settings button, and permission tests; window enumeration and live capture demonstrated. | [#6](https://github.com/UNO-CSCI4830/GlossaPane/issues/6) |
| FR7 | Capture selected source | AJ | 1 | Implemented: capture loop and error tests passed; window capture demonstrated; all source types not manually tested. | [#7](https://github.com/UNO-CSCI4830/GlossaPane/issues/7) |
| FR8 | Screen changes | AJ | 2 | Implemented: threshold and movement regression tests passed; exact real-screen acceptance not measured. | [#8](https://github.com/UNO-CSCI4830/GlossaPane/issues/8) |
| FR9 | OCR | Pedro | 1 | Demonstrated: Vision OCR and bounds; empty-result tests passed; live PDF overlay demonstrated. | [#9](https://github.com/UNO-CSCI4830/GlossaPane/issues/9) |
| FR10 | Pass text to translation | Bryan | 1 | Implemented: adapter and integration tests passed; live Apple pipeline demonstrated. | [#10](https://github.com/UNO-CSCI4830/GlossaPane/issues/10) |
| FR11 | Cloud translation | Mohamed | 1 | Partial evidence: Google retained and OpenAI added; no live cloud API verification. Apple local translation demonstrated as an additional provider. | [#11](https://github.com/UNO-CSCI4830/GlossaPane/issues/11) |
| FR12 | Recent context | Mohamed | 2 | Implemented: recent context cache and protected terms; automated tests passed; full contextual translation quality not measured. | [#12](https://github.com/UNO-CSCI4830/GlossaPane/issues/12) |
| FR13 | Original position | Mohamed | 1 | Implemented: result IDs and bounds preserved; overlays demonstrated; occasional overflow or imperfect placement remains. | [#13](https://github.com/UNO-CSCI4830/GlossaPane/issues/13) |
| FR14 | Translation failures | Grayson | 2 | Implemented: retry and error handling tests passed; real cloud failures not manually tested. | [#14](https://github.com/UNO-CSCI4830/GlossaPane/issues/14) |
| FR15 | Context cache | Mohamed | 3 | Implemented: cache and clear-context control; cache unit tests passed; manual context behavior not fully recorded. | [#15](https://github.com/UNO-CSCI4830/GlossaPane/issues/15) |
| FR16 | Display overlay | Emanuel | 1 | Demonstrated: concrete click-through overlay renderer and live translated overlays; dense-text overflow remains. | [#16](https://github.com/UNO-CSCI4830/GlossaPane/issues/16) |
| FR17 | Update overlay | Emanuel | 1 | Implemented: overlay replacement after changed-frame processing; manual scrolling and full refresh timing not independently verified. | [#17](https://github.com/UNO-CSCI4830/GlossaPane/issues/17) |
| FR18 | Moving window alignment | Emanuel | 2 | Partial: movement triggers reprocessing; new test passed; one-second alignment and minimize/restore not measured. | [#18](https://github.com/UNO-CSCI4830/GlossaPane/issues/18) |
| FR19 | Save settings | Pedro | 3 | Implemented: saved target language and source type; settings tests passed; legacy names normalized at UI boundary; manual restart test not recorded. | [#19](https://github.com/UNO-CSCI4830/GlossaPane/issues/19) |
| FR20 | Pipeline coordination | Grayson | 1 | Demonstrated: UI connected to capture, OCR, translation and overlay; 23 integration tests passed; all timing and source acceptance tests not recorded. | [#20](https://github.com/UNO-CSCI4830/GlossaPane/issues/20) |
| NFR1 | NFR1: speed | All | 1 | Unverified: SRS latency and CPU targets not measured. | [#21](https://github.com/UNO-CSCI4830/GlossaPane/issues/21) |
| NFR2 | NFR2: reliability | All | 2 | Unverified: 60-minute sessions across all three source types not recorded. | [#22](https://github.com/UNO-CSCI4830/GlossaPane/issues/22) |
| NFR3 | NFR3: security | All | 1 | Partial evidence: HTTPS and separate Keychain storage; no full security validation or live cloud key handling test. | [#23](https://github.com/UNO-CSCI4830/GlossaPane/issues/23) |
| NFR4 | NFR4: privacy | All | 1 | Partial evidence: explicit consent, local Apple processing and in-memory capture; broader privacy and lifecycle audit not performed. | [#24](https://github.com/UNO-CSCI4830/GlossaPane/issues/24) |
| NFR5 | NFR5: usability | All | 2 | Partial evidence: working GUI and language preparation; five-user usability test not recorded. | [#25](https://github.com/UNO-CSCI4830/GlossaPane/issues/25) |
| NFR6 | NFR6: compatibility | All | 1 | Partial evidence: Apple silicon macOS build and browser/PDF demonstration; older macOS, games and Windows not verified or implemented as applicable. | [#26](https://github.com/UNO-CSCI4830/GlossaPane/issues/26) |
