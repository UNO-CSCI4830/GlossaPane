# Bug management

Final review: December 9, 2026. Evidence is based on the source snapshot, the merged main test log at daa5860 and the live demonstration screenshots. This is a status summary, not a reconstruction of historical issue activity.

| Concern | Related issues | Status and remaining work |
|---|---|---|
| Integration task type mismatch | #20 | Fixed in [67c12bf](https://github.com/UNO-CSCI4830/GlossaPane/commit/67c12bf); main built and integration tests passed. |
| Missing graphical UI and overlay | #1, #2–5, #16–20 | UI and overlay added in [PR #37](https://github.com/UNO-CSCI4830/GlossaPane/pull/37); live Apple translation demonstrated. Full acceptance still incomplete. |
| Language name/code mismatch | #5, #19 | UI loads legacy names and saves language codes. Settings tests pass; restart behavior should be checked manually. |
| Window movement skipped on unchanged pixels | #8, #18 | Change detector now checks frame position and source. New regression test passed. One-second alignment and minimize/restore not measured. |
| Overlay overflow and translation grammar | #16–18 | Opaque background and adaptive layout implemented; dense translated lines may overflow and line-by-line translation may be awkward. |
| Screen region selection | #4 | Coordinate entry and 50-by-50-point minimum in UI. Mouse-drag selection not implemented. |
| Capture state / source loss | #1, #2, #3, #7, #20 | Integration tests cover fatal capture failure and stopping. Standalone control and specific disconnect/closure messages not independently verified. |
| Cloud translation | #11, #14, #23 | Google preserved; six OpenAI adapter tests passed. Real cloud API calls not verified. |
| Nonfunctional acceptance | #21–26 | Local privacy consent, Keychain and HTTPS implementation evidence exists. Latency, CPU, long sessions, usability study and full compatibility remain unverified. |

## Workflow

Reproduce the problem and record the affected requirement, environment and expected versus actual behavior in its GitHub issue. Assign an owner and link the focused pull request and commit. Request peer review, run automated tests and relevant manual checks, and record the real outcome. Close with a comment stating whether the requirement was completed, partial or not verified, including any remaining limitations. Do not treat issue closure as proof of acceptance or modify the submitted code after the course deadline.

[Issue tracker](https://github.com/UNO-CSCI4830/GlossaPane/issues) · [Pull requests](https://github.com/UNO-CSCI4830/GlossaPane/pulls)
