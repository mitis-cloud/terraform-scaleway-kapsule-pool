# Changelog

All notable changes to this module are documented here. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/) and this project adheres to
[Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [1.0.2] - 2026-08-25

### Added

- Validation for `upgrade_policy`. Scaleway requires `max_unavailable` to be between
  1 and 20; passing 0 previously failed at apply with an opaque SDK error rather than
  at plan.

## [1.0.0] - 2026-08-25

### Added

- Initial release. See README.
