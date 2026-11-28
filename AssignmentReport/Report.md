# Unit Testing Assignment Report

**Student:** Grayson Schmidtke  
**Project:** GlossaPane  
**Framework:** XCTest (Swift Package Manager)

## Framework

XCTest is Apple's unit testing framework for Swift. Tests are organized into `XCTestCase` classes and use assertions such as `XCTAssertEqual` to check expected behavior. These tests use a custom `URLProtocol` stub to provide deterministic HTTP responses, so they run in isolation without contacting Google Translation or requiring a live API key.

## Tests and execution results

1. Empty input returns an empty result without a network request. [Execution screenshot](screenshots/testEmptyInputReturnsEmptyWithoutNetworkRequest.png)
2. Missing API key is rejected before a network request. [Execution screenshot](screenshots/testMissingAPIKeyIsRejectedBeforeNetworkRequest.png)
3. Successful response returns translations in input order. [Execution screenshot](screenshots/testSuccessfulResponseReturnsTranslatedSnippetsInOrder.png)
4. Unauthorized response maps to the invalid API key error. [Execution screenshot](screenshots/testUnauthorizedResponseMapsToInvalidAPIKey.png)

All four tests passed individually with zero failures.

## GitHub commit

Commit link: https://github.com/UNO-CSCI4830/GlossaPane/commits/grayson_schmidtke_unittest
