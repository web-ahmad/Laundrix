# Changelog

## Unreleased

### Added

- MIT license, contributor instructions, security reporting guidance and GitHub templates.
- Flutter tests for coupon amounts, eligibility, dashboard mapping and customer updates.
- GitHub Actions checks for Flutter and a disposable PostgreSQL setup, including the first test owner.

### Changed

- Supply Supabase settings through the ignored local JSON file described in [setup](docs/setup.md). Existing build commands must pass the file or equivalent Dart defines.
- Fresh setup no longer provisions login accounts. Create the first confirmed owner explicitly. Review [existing deployment precautions](SECURITY.md).
- The business form requires an explicit initial password. Removed an unimplemented email option and a subscription selector whose value was never saved.
- The development toolchain targets Flutter 3.44 and Dart 3.12.

### Fixed

- Reject invalid numeric values in discount calculations.
- Preserve or update a customer's last order date when copying a record.
- Check that screens remain mounted after asynchronous work. Update deprecated Flutter and Supabase calls.

## Before the first stable release

Follow the [release checklist](docs/verification.md). Verify a fresh Android and iOS install, exercise checkout through delivery with test accounts, check data separation and backup recovery, and publish sanitized screenshots and upgrade notes. The app manifest version alone does not indicate a tested release.
