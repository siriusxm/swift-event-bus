# Changelog

All notable changes to this project are documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Added
- Initial event bus implementation.
- Made serial handler buffer size, prefetching, and full-buffer strategy configurable.

### Fixed
- Corrected the GitHub Pages base path so the DocC documentation loads its assets.
- Cancelled pending serial handler invocations when cancelling by event type.
- Enforced the default serial buffer limit of 1,024 pending events per handler. Previously, a second buffer could retain events beyond that limit.

<!--
When cutting a release, move the Unreleased entries under a new version
heading that matches the git tag exactly, e.g.:

## [0.1.0] - 2026-06-29
### Added
- ...

Categories: Added, Changed, Deprecated, Removed, Fixed, Security.
-->
