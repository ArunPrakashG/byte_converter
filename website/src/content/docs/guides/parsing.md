---
title: Parsing 🧮
---
Parse user input and strings into concrete converters and rates. Parsing is robust to different locales and spacing.

## Sizes

```dart
// SI (decimal) default
final a = ByteConverter.parse('1.5 GB');

// Binary units always mean 1024
final b = ByteConverter.parse('2 GiB');

// JEDEC: binary sizes with KB/MB/GB symbols
final c = ByteConverter.parse('1 MB', standard: ByteStandard.jedec); // 1 MiB

// Full words, and bits
final d = ByteConverter.parse('1.5 megabytes');
final e = ByteConverter.parse('10 megabits');

// NBSP or underscore grouping, comma as decimal
final f = ByteConverter.parse('1\u00A0234,56 KB');
```

### Short units and exponents

```dart
ByteConverter.parse('10M');    // 10 MB
ByteConverter.parse('5k');     // 5 KB
ByteConverter.parse('4Gi');    // 4 GiB
ByteConverter.parse('1e3 KB'); // 1 MB
ByteConverter.parse('1.5e9');  // 1.5 GB
```

A single letter follows the standard: `2G` is 2 GB by default and 2 GiB with `ByteStandard.iec` or `ByteStandard.jedec`.

### Locale-aware parsing (parseLocalized)

Reads the separators and unit names of a language. Import `byte_converter_full.dart`:

```dart
parseLocalized('1,5 Go', locale: 'fr').value;       // 1.5 GB
parseLocalized('1.234 MB', locale: 'de').value;     // 1234 MB
parseLocalized('1,5 ГБ', locale: 'ru').value;       // 1.5 GB
parseLocalized('5 foo', locale: 'fr').isSuccess;    // false
```

Add your own unit words:

```dart
registerLocalizedUnitNames('xx', {'KB': 'kilox', 'B': 'bytex'});
registerLocalizedSynonyms('xx', {'xk': 'KB', 'byte': 'B'});
```

Fallback order: fr-FR → fr → en (if the default names are enabled).

## Big sizes

```dart
final big = BigByteConverter.parse('1.2 GiB',
  standard: ByteStandard.iec,
  rounding: ByteRoundingMode.floor,
);
```

Rounding modes: `floor`, `ceil`, `round` (applies when the fractional value converts to bytes).

## Unified parse (auto Big/normal)

```dart
final r = parseByteSizeAuto('12.34 ZiB', standard: ByteStandard.iec);
if (r.isBig) {
  // use (r as ParsedBig).value
} else {
  // use (r as ParsedNormal).value
}
```

## Data rates

```dart
final r1 = DataRate.parse('100 Mbps');
final r2 = DataRate.parse('12.5 MB/s');
final r3 = DataRate.parse('1 KiB/s', standard: ByteStandard.iec);
final r4 = DataRate.parse('10 MB per second');
final r5 = DataRate.parse('1,234,567 KB/s');
```

Errors are thrown for invalid formats or units inconsistent with selected standard.

### Strict bits parsing

When `strictBits: true`, fractional bit inputs are rejected (both simple literals and within expressions):

```dart
ByteConverter.tryParse('1.5 Mb', strictBits: true).isSuccess; // false
ByteConverter.tryParse('2 Mb', strictBits: true).isSuccess;   // true

// Expressions
ByteConverter.tryParse('1.5 Mb + 1 Mb', strictBits: true).isSuccess; // false
```

### Expressions support

You can add/subtract/multiply/divide values; parentheses are supported. Rate literals like `/s`, `ps`, and spelled-out `/ second` are treated as units, not division operators.

```dart
ByteConverter.parse('(1 GiB + 512 MiB)');
ByteConverter.parse('1 GB + 512 MB'); // 1512000000 bytes
DataRate.parse('(100 Mbps + 50 Mbps) / 2');
```

## Safe parsing with tryParse (NEW in 2.3.0)

Non-throwing `tryParse` methods return detailed diagnostics instead of throwing exceptions:

```dart
// ByteConverter
final result = ByteConverter.tryParse('1.5 GB');
if (result.isSuccess) {
  final value = result.value!;
  print('Parsed: ${value.gigaBytes} GB');
  print('Normalized input: ${result.normalizedInput}');
  print('Detected unit: ${result.detectedUnit}');
  print('Is bit input: ${result.isBitInput}');
  print('Parsed number: ${result.parsedNumber}');
} else {
  print('Error: ${result.error!.message}');
  if (result.error!.position != null) {
    print('At position: ${result.error!.position}');
  }
}

// BigByteConverter
final bigResult = BigByteConverter.tryParse('1 EB');
if (bigResult.isSuccess) {
  print('Success: ${bigResult.value!.exaBytes} EB');
}

// DataRate
final rateResult = DataRate.tryParse('100 Mbps');
if (rateResult.isSuccess) {
  print('Rate: ${rateResult.value!.megaBitsPerSecond} Mbps');
  print('Unit: ${rateResult.detectedUnit}');
}

// Handling errors gracefully
final failed = ByteConverter.tryParse('invalid input');
if (!failed.isSuccess) {
  print('Failed: ${failed.error!.message}');
  // Can still access normalizedInput if available
  print('Attempted: ${failed.normalizedInput}');
}
```

### ParseResult properties

- `isSuccess`: Boolean indicating successful parse
- `value`: The parsed converter/rate (null on failure)
- `originalInput`: Input string as provided
- `normalizedInput`: Cleaned/canonical form of input
- `detectedUnit`: Unit symbol detected (e.g., "MB", "Gb")
- `isBitInput`: Whether the unit was bits-based
- `parsedNumber`: Numeric value before unit conversion
- `error`: ParseError with message, position, and exception details
