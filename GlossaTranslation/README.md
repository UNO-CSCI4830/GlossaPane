# GlossaTranslation

This package translates recognized text and returns each result with the original identifier and bounding box. The `Translator` uses a `TranslationService` implementation and a 50-entry context cache. It rejects blank lines, reuses cached translations, and protects short known terms where possible.

## Providers

| Provider | Implementation | Setup |
|---|---|---|
| Apple Translation | `AppleTranslationService.swift` | macOS 26 or later; download a supported language pair; no key |
| Google Cloud Translation | `TranslationService.swift` | Google Cloud Translation API key |
| OpenAI (ChatGPT) | `OpenAITranslationService.swift` | OpenAI API key; GPT-4.1 mini |

Apple Translation is the default in GlossaApp and uses a manually selected source language. It translates locally after language preparation. The cloud providers send recognized text over HTTPS and may incur charges. Google uses automatic source-language detection; OpenAI uses a structured output request. Google and OpenAI keys are kept separately in macOS Keychain (Google's `APIKeyStore`, the app's `OpenAIKeyStore`). Do not share or commit credentials.

## Requirements

- FR10: `RecognizedItem`, `TranslationRequest`, `Translator` reject empty input and accept positioned text.
- FR11: `GoogleTranslationService` provides the original cloud service and a five-second timeout; Apple and OpenAI are additional options.
- FR12/FR15: `ContextCache`, `TermProtector`, `Translator` manage recent context and clear it when appropriate.
- FR13: `TranslatedItem` preserves identity and coordinates.
- FR14: translation errors have user-facing messages; retry and fatal-error policy are in GlossaIntegration.
- NFR3: cloud requests use HTTPS and keys are stored in Keychain; complete security validation was not performed.

## Run the tests

```sh
swift test --package-path GlossaTranslation
```

All 28 translation tests passed on macOS on December 9, 2026 at [daa5860](https://github.com/UNO-CSCI4830/GlossaPane/commit/daa5860), including six OpenAI adapter tests. Tests use controlled service responses and do not require credentials. They do not prove live cloud availability.

## Run the application or demo

Use [the application tutorial](../INSTALLATION.md) for a free live demonstration. The original `TranslationDemo` command-line executable uses Google Cloud Translation and can use a key previously saved through the app. For example, from the repository root:

```sh
swift run --package-path GlossaTranslation TranslationDemo en "Bonjour" "Merci"
```

This optional cloud demo requires a valid key and can incur charges. It runs two rounds to illustrate the cache. Use non-sensitive text and do not include a key in commands you share or in screenshots.

## Remaining limits

The cache is in memory. Term reuse is limited to short cached lines; sentence quality can vary because OCR returns individual lines. Not every Apple language pair is supported. Live Google and OpenAI calls were not verified in the final test record.
