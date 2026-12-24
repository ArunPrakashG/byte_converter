---
title: Changelog 📝
---
This wiki summarizes changes. For authoritative release notes, see the repository changelog:

- GitHub: https://github.com/ArunPrakashG/byte_converter/blob/master/CHANGELOG.md

## 3.1.0 (Latest)

- New parser: about 50 times faster for a simple size, reads `10M`, `4Gi`, `1e3 KB` and units up to `QB`, rejects malformed numbers.
- `1 GB + 512 MB` is 1,512,000,000 bytes, and JEDEC `TB` is 1024-based.
- `locale:` works without setup for about 45 languages.
- `parseLocalized` reads local separators and units, and fails instead of guessing.
- Fixes for fraction digits, `1000 KB`, sizes above 2⁶³, bit operations on the web, transfer schedules and statistics.

See the repository changelog for the results that change.

## 3.0.0

- Zero runtime dependencies: `byte_converter_intl.dart` is removed; plug `intl` in with `registerHumanizeNumberFormatter` (see Formatting).
- Removed deprecated `ByteConverter` members; use the `display`, `storage`, `rate`, `output` namespaces.
- Removed `RelativeTime`, `NaturalTimeDelta`, `SINumber`, `ByteOrdinal`; advanced helpers moved to `byte_converter_full.dart`.
- Fixes: `999999` → `1 MB` (was `1000 KB`), IEC beyond TiB, `fromJson` with ints, large-value equality, `KiB`/`Mbit`/`1,234` parsing, singular full-form names.

See the repository changelog for the full migration table.

## 2.3.1

### Fixed

- Parsing gracefully falls back across SI, IEC, and JEDEC symbols so expressions with mixed units resolve under any selected standard.

## 2.3.0

### Added / Improved

- **Locale-aware humanize formatting** via new `ByteFormatOptions.locale` and `useGrouping` controls, powered by `intl`
- **Optional `byte_converter_intl.dart` entry** enables locale formatting without forcing `intl` on the default import
- **Built-in localized unit-name maps** (en, de, fr) plus `registerLocalizedUnitNames`/`clearLocalizedUnitNames` helpers for custom translations
- **Non-throwing `tryParse` methods** for `ByteConverter`, `BigByteConverter`, and `DataRate` that return detailed diagnostics
- Shared humanize pipeline now caches `NumberFormat` instances and gracefully falls back to legacy formatting if locale data is missing
- Added comprehensive regression tests covering localized output and grouping toggles for sizes and rates

### Notes

- Requires the `intl` package (already listed in `pubspec.yaml`). Consumers can ignore `byte_converter_intl.dart` to avoid the extra dependency in their build output.

## 2.2.0

- BigInt support enhancements
- Unified parsing improvements
- Advanced formatting options (min/max fraction digits, spacer, signed, forceUnit)
- Locale-friendly number parsing: NBSP, underscores, and mixed decimal/group separators

## 2.1.x

- DataRate improvements and parsing updates
- BigInt support with extended units (EB, ZB, YB)

## 2.0.0

- Dart 3 support
- Public API refinements
- Immutable design with cached calculations

(For the full, accurate history, always refer to the repo CHANGELOG.)
