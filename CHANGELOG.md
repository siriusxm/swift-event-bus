# Changelog

All notable changes to this project are documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

## [1.0.0-beta.2] - 2026-12-23

### Added
- Made serial handler buffer size, prefetching, and full-buffer strategy configurable.
- Added payload factories to event macros and support for deriving response payload fields from event identifiers.

### Changed

- **Source-breaking change.** If a handwritten `payload`, `requestPayload`, or `triggerPayload` method has the same signature as a generated factory, Swift reports an `invalid redeclaration` error. See [migrating handwritten payload factories](Documentation/Releases/1.0.0-beta.2.md#migrating-handwritten-payload-factories).
- **Source-breaking change.** Remove the payload argument label from existing calls to macro-generated helpers that take exactly one caller-supplied payload argument. For example, change `MyHandler.response(result: .success)` to `MyHandler.response(.success)`. See [migrating single-argument macro calls](Documentation/Releases/1.0.0-beta.2.md#migrating-single-argument-macro-calls).
- An inferred `EventBus.ConcurrencyType.serial` expression can be ambiguous. See the [migration notes](Documentation/Releases/1.0.0-beta.2.md#migrating-existing-concurrency-modes) for fixes.

### Fixed
- Corrected the GitHub Pages base path so the DocC documentation loads its assets.
- Cancelled pending serial handler invocations when cancelling by event type.
- Enforced the configured serial buffer limit. By default, each serial handler can queue up to 1,024 pending events.
- Fixed event macros so generated tracked event types can be extended when their payload defaults to `Void`.

## [1.0.0-beta.1] - 2026-09-09

### Added
- Initial event bus implementation.

<!--
When cutting a release, move the Unreleased entries under a new version
heading that matches the git tag exactly, e.g.:

## [0.1.0] - 2026-06-29
### Added
- ...

Categories: Added, Changed, Deprecated, Removed, Fixed, Security.
-->
