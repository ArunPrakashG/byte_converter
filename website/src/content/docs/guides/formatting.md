---
title: Formatting 🎛️
---
Formatting is powered by the **display namespace** (`size.display.auto()`, `.pattern()`, `.inUnit()`, `.compound()`, …). `DataRate` and `BigByteConverter` keep their own `toHumanReadableAuto(...)`.

## Namespace API (Recommended)

```dart
final img = ByteConverter.fromMegaBytes(1536);

// Auto-scale formatting
img.display.auto();                           // "1.54 GB"
img.display.auto(standard: ByteStandard.iec); // "1.43 GiB"

// Specialized formats
img.display.fuzzy();       // "about 1.54 GB"
img.display.scientific();  // "1.54 × 10⁹ B"
img.display.gnu();           // "1.5G"
img.display.compound();    // "1 GiB 440 MiB"

// Specific unit
img.display.inUnit(SizeUnit.megaBytes);  // "1536 MB"
```

## ByteFormatOptions

```dart
class ByteFormatOptions {
  const ByteFormatOptions({
    ByteStandard standard = ByteStandard.si,
    bool useBytes = false,
    int precision = 2,
    bool showSpace = true,
    bool nonBreakingSpace = false,
    bool fullForm = false,
    Map<String, String>? fullForms,
    String? separator,
    String? spacer,
    int? minimumFractionDigits,
    int? maximumFractionDigits,
    bool truncate = false,
    bool signed = false,
    String? forceUnit,
    String? locale,              // locale-aware number formatting
    bool useGrouping = true,     // thousands grouping when locale is set
    SiKSymbolCase siKSymbolCase = SiKSymbolCase.upperK, // "KB" vs "kB" for SI
    int? fixedWidth,             // pad numeric portion to at least this width
    bool includeSignInWidth = false, // include sign in fixedWidth calculation
    Map<String, String>? symbols, // replace unit symbols, e.g. {'MB': 'Mo'}
    String? zeroValue,           // text for exactly zero, e.g. '-'
  });
}
```

### Key behaviors

- standard: SI | IEC | JEDEC
- useBytes: false means format using bits ("Mb", "Gi b", etc.)
- precision: decimal rounding if min/max fraction digits are not specified
- minimumFractionDigits / maximumFractionDigits: precise control of fraction digits
- showSpace/spacer: control spacing between number and unit (e.g., "1.5GB" vs "1.5 GB")
- fullForm/fullForms: use full words like "megabytes" and optionally override them
- signed: include "+" or space prefix for alignment
- forceUnit: pin to a specific unit (e.g., "MiB", "MB", "Gb"); disables auto-scaling
- nonBreakingSpace: if true, insert NBSP (\u00A0) between number and unit
- truncate: when using min/max fraction digits, cut off extra digits instead of rounding
- siKSymbolCase: for SI kilo, choose "KB" (default) or "kB"
- fixedWidth: left-pad only the numeric portion to align in tables; unit is unaffected
- includeSignInWidth: when fixedWidth is set and signed=true, count the sign in the width
- locale: locale code for decimal and grouping separators (e.g., "de_DE", "fr_FR")
- useGrouping: toggle thousands separators when locale is set (default: true)
- symbols / zeroValue: custom unit symbols, and a custom text for zero

### Examples

```dart
final img = ByteConverter.fromMegaBytes(1536);

// Auto-scale SI
img.display.auto();

// IEC with full form
img.display.auto(
  standard: ByteStandard.iec,
  fullForm: true,
); // "1.43 gibibytes"

// Locale-ish: comma decimal separator and min/max digits
img.display.auto(
  separator: ',',
  minimumFractionDigits: 1,
  maximumFractionDigits: 1,
);

// Force unit to MB regardless of value
img.display.auto(forceUnit: 'MB');
```

### Spaces, NBSP, and truncation

```dart
// Non-breaking space (NBSP) between number and unit
ByteConverter(2048).display.auto(nonBreakingSpace: true); // e.g., "2.05\u00A0KB"

// Truncate vs rounding when using min/max fraction digits
ByteConverter(1550).display.auto(minimumFractionDigits: 1, maximumFractionDigits: 1); // 1.6 KB
ByteConverter(1550).display.auto(minimumFractionDigits: 1, maximumFractionDigits: 1, truncate: true); // 1.5 KB
```

### SI k-case styling

```dart
// Default renders "KB"; opt into "kB" via:
ByteConverter(1500).display.auto(siKSymbolCase: SiKSymbolCase.lowerK); // 1.5 kB
```

### Fixed width alignment

```dart
// Pad the numeric portion with spaces for alignment in tables/CLIs
ByteConverter(1500).display.auto(forceUnit: 'KB', fixedWidth: 6); // "   1.5 KB"

// Signed alignment: include the sign in the width calculation
ByteConverter(1500).display.auto(
  forceUnit: 'KB',
  fixedWidth: 6,
  signed: true,
  includeSignInWidth: true,
); // "  +1.5 KB" (sign + number padded to width 6)
```

### Pattern formatting

- Tokens:
  - `u`: unit symbol (e.g., KB, MiB, Mb)
  - `U`: full unit words (localized when available)
  - `S`: sign character ('+', '-', or space when signed=true; empty when signed=false)
- Numeric placeholder: any token matching `0[#0.,]*` is replaced with the numeric text.

```dart
ByteConverter(1500).display.pattern('0.0 u'); // "1.5 KB"
ByteConverter(1500).display.pattern('0 U', options: const ByteFormatOptions(fullForm: true)); // e.g., "1 kilobytes"
ByteConverter(1500).display.pattern('0000 u', options: const ByteFormatOptions(forceUnit: 'KB', fixedWidth: 4)); // zero-padded pattern is ignored; fixedWidth controls padding
// Explicit sign with pattern token 'S'
ByteConverter(1500).display.pattern('S0.0 u', options: const ByteFormatOptions(signed: true)); // "+1.5 KB"
```

## Fast formatting (ultra-low overhead)

When you only need the fastest possible string for common cases, use the public fast API. These functions bypass advanced features (locale, grouping, NBSP, fullForm, fixedWidth, signed) and take the shortest path.

Constraints:

- SI bytes: units B to QB
- IEC bytes: units B to YiB
- SI bits: units b to Qb
- Precision controls decimal places; trailing zeros and decimal point are trimmed

```dart
import 'package:byte_converter/byte_converter_full.dart';

void main() {
  // SI bytes (fastest path)
  print(fastHumanizeSiBytes(123456789));      // "123.46 MB"
  print(fastHumanizeSiBytes(1024, precision: 0)); // "1 KB"

  // IEC bytes (fastest path)
  print(fastHumanizeIecBytes(123456789));     // "117.74 MiB"

  // SI bits (fastest path)
  print(fastHumanizeSiBits(123456789));       // "987.65 Mb"
}
```

Use these when you want microsecond-level throughput and don’t need features like locale-aware grouping or full-word units. For everything else, prefer `display.auto(...)`, which supports the full option set.

### Performance tips

- If your workloads frequently pin a unit (forceUnit), e.g., always `GB` for sizes or `Mb` for rates, you’ll benefit from the micro fast-paths for forced units in the formatter. Keep options simple (no locale/fullForm/fixedWidth) and pass the exact symbol you want (e.g., `KB` for JEDEC, `KiB` for IEC) to hit the lowest-overhead branch.

## Locale-aware formatting

Pass `locale:` to any formatting call. The separators of about 45 languages are built in, with no setup and no dependency:

```dart
final size = ByteConverter(123456789);
size.display.auto(locale: 'de_DE'); // "123,46 MB"

final n = ByteConverter(1234567);
n.display.auto(locale: 'de', forceUnit: 'B');    // "1.234.567 B"
n.display.auto(locale: 'en-IN', forceUnit: 'B'); // "12,34,567 B"

// Unit words come from the locale too
ByteConverter(2000).display.auto(locale: 'fr_FR', fullForm: true); // "2 kilooctets"

// Without grouping
n.display.auto(locale: 'en', forceUnit: 'B', useGrouping: false); // "1234567 B"
```

A language that is not built in is written like no locale at all. Use `package:intl` when you need every locale, or native digits.

### Using intl instead

```dart
import 'package:byte_converter/byte_converter.dart';
import 'package:intl/intl.dart'; // add `intl` to YOUR pubspec

void enableIntlFormatting() {
  registerHumanizeNumberFormatter((value, o) {
    final locale = o.locale;
    if (locale == null || locale.isEmpty) return ''; // '' = use the default
    final f = NumberFormat.decimalPattern(locale)
      ..minimumFractionDigits = o.minimumFractionDigits ?? 0
      ..maximumFractionDigits =
          o.maximumFractionDigits ?? o.minimumFractionDigits ?? o.precision;
    if (!o.useGrouping) f.turnOffGrouping();
    return f.format(value);
  });
}
```

Call `enableIntlFormatting()` once at startup (and `clearHumanizeNumberFormatter()` to undo). While it is registered it is used instead of the built-in separators.

### byte_converter_lite.dart

Before 3.1 the built-in separators had to be switched on with `enableByteConverterLite()`. The call still works and writes unknown locales the English way, but you no longer need it.

### Built-in localized unit names

Three locales ship by default:

- **en**: English (kilobytes, megabytes, etc.)
- **de**: German (Kilobyte, Megabyte, etc.)
- **fr**: French (kilooctets, mégaoctets, etc.)

### Custom unit name translations

```dart
import 'package:byte_converter/byte_converter_full.dart';

// Register custom translations for Spanish
registerLocalizedUnitNames('es', {
  'KB': 'kilobytes-es',
  'MB': 'megabytes-es',
  'kb': 'kilobits-es',
  'mb': 'megabits-es',
});

// Use with fullForm
final size = ByteConverter(1024);
print(size.display.auto(
  locale: 'es_ES',
  fullForm: true,
  forceUnit: 'KB',
)); // Output: 1 kilobytes-es

// Clear custom translations when done
clearLocalizedUnitNames('es');
```
