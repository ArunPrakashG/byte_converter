# byte_converter

[![pub package](https://img.shields.io/pub/v/byte_converter)](https://pub.dev/packages/byte_converter)
[![License: MIT](https://img.shields.io/badge/license-MIT-green.svg)](LICENSE)

Byte sizes and data rates for Dart and Flutter. Format them, parse them, add and
compare them, and work out how long a transfer takes. Works on every platform,
with no dependencies.

**[Documentation](https://docs.arunprakashg.com/byte_converter/)**

```dart
import 'package:byte_converter/byte_converter.dart';

void main() {
  const limit = ByteSize.megabytes(25);
  final file = ByteSize(1536000);

  print(file.format()); // 1.54 MB
  print(file < limit); // true
  print((limit - file).format()); // 23.46 MB
  print(ByteSize.parse('2 GiB + 512 MiB').format()); // 2.68 GB
}
```

## Install

```sh
dart pub add byte_converter
```

Needs Dart 3.3 (Flutter 3.19) or newer.

## Sizes

`ByteSize` is a whole number of bytes. At run time it is only an `int`, so it
costs nothing extra, and the compiler still stops you from mixing sizes with
plain numbers.

```dart
10.mb; // 10,000,000 bytes
1.5.gib; // 1,610,612,736 bytes
const ByteSize.megabytes(25);

final size = 1.5.gb;
size.format(); // 1.5 GB
size.format(standard: ByteStandard.iec); // 1.4 GiB
size.format(locale: 'de'); // 1,5 GB
size.inMegabytes; // 1500.0

[3.mb, 700.kb].total.format(); // 3.7 MB
400.mb.percentOf(1.gb); // 40.0
```

`print(size)` gives the bare byte count. Call `format()` for text meant for
people. [More about sizes](https://docs.arunprakashg.com/byte_converter/sizes/)

## Parsing

```dart
ByteSize.tryParse('1.5 GB'); // 1500000000
ByteSize.tryParse('10M'); // 10000000
ByteSize.tryParse('1e3 KB'); // 1000000
ByteSize.tryParse('1,234 bytes'); // 1234
ByteSize.tryParse('five'); // null
```

`ByteConverter.tryParse` also tells you what was wrong with the text.
[More about parsing](https://docs.arunprakashg.com/byte_converter/parsing/)

## Speeds and transfer times

```dart
final line = DataRate.parse('100 Mbps');

line.toHumanReadableAuto(useBytes: true); // 12.5 MB/s
1.5.gb.timeAt(line); // 0:02:00.000000
250.mb.per(const Duration(seconds: 20)); // 100 Mb/s
```

There are [transfer plans](https://docs.arunprakashg.com/byte_converter/rates/#progress-and-time-left)
with progress, time left, pauses and changing speeds.

## Which units

| `ByteStandard` | One "kilo" is | Written as | Used by |
|---|---|---|---|
| `si` (default) | 1000 | KB, MB, GB | macOS, disk makers |
| `iec` | 1024 | KiB, MiB, GiB | Linux tools |
| `jedec` | 1024 | KB, MB, GB | Windows |

## Also in the package

- [`BigByteConverter`](https://docs.arunprakashg.com/byte_converter/big-sizes/) for sizes past 8 EiB, exact to the byte.
- [`ByteConverter`](https://docs.arunprakashg.com/byte_converter/converter/) for fractions of a byte, disk blocks,
  comparisons and output for screen readers.
- About 45 languages for number signs, and
  [your own unit symbols](https://docs.arunprakashg.com/byte_converter/formatting/#languages).
- [Percentiles, histograms and stream meters](https://docs.arunprakashg.com/byte_converter/statistics/) in
  `byte_converter_full.dart`.
- A [`bytec` command](https://docs.arunprakashg.com/byte_converter/command-line/) for the terminal.

## Speed

Compiled code on a Linux desktop, one call:

| | Time |
|---|---|
| `ByteSize.format()` | 140 ns |
| `filesize(bytes)`, `filesize` package 2.0.1 | 330 ns |
| `ByteSize.parse('1.54 GB')` | 115 ns |
| Adding two sizes | 7 ns |

[How this was measured](https://docs.arunprakashg.com/byte_converter/performance/)

## Support

If this package helps you, you can [buy me a coffee](https://buymeacoffee.com/arunprakashg).

## Upgrading

From 3.x: most apps only need Dart 3.3. From the `filesize` package: use
`ByteSize(n).format(standard: ByteStandard.jedec)`. See
[Upgrading](https://docs.arunprakashg.com/byte_converter/upgrading/) and the [changelog](CHANGELOG.md).
