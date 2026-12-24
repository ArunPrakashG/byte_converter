import '_parsing.dart' show parseSize, parseWholeBytes;
import 'big_byte_converter.dart';
import 'byte_converter_base.dart';
import 'byte_enums.dart';
import 'data_rate.dart';
import 'display/byte_display_options.dart';
import 'fast_format.dart' show formatWholeBytes;
import 'format_options.dart';

/// A size in whole bytes that costs nothing over a plain `int`.
///
/// ```dart
/// const limit = ByteSize.megabytes(25);
/// final file = ByteSize(1536000);
///
/// file.format();                // "1.54 MB"
/// file < limit;                 // true
/// (limit - file).format();      // "23.46 MB"
/// ByteSize.parse('1.5 GB');     // 1500000000 bytes
/// 10.mib + 512.kib;             // 11010048 bytes
/// ```
///
/// It is an extension type: the compiler checks that sizes and plain numbers
/// are not mixed up, and at run time only the `int` is left. A
/// `List<ByteSize>` is a list of integers, `jsonEncode` writes a number, and
/// sizes work as map keys and in `sort()`.
///
/// Two things follow from that:
///
/// - `toString()` and `'$size'` give the bare byte count. Call [format] for
///   text meant for people.
/// - The range is that of `int`: up to 8 EiB on native platforms. On the web
///   integers are exact up to 2^53 (9 PB). Use [BigByteConverter] beyond that.
///
/// Sizes can be negative, so the difference of two sizes is a size.
extension type const ByteSize(int inBytes) implements Object {
  /// A size of [value] kilobytes (1000 bytes).
  const ByteSize.kilobytes(int value) : this(value * 1000);

  /// A size of [value] megabytes (1000² bytes).
  const ByteSize.megabytes(int value) : this(value * 1000000);

  /// A size of [value] gigabytes (1000³ bytes).
  const ByteSize.gigabytes(int value) : this(value * 1000000000);

  /// A size of [value] terabytes (1000⁴ bytes).
  const ByteSize.terabytes(int value) : this(value * 1000000000000);

  /// A size of [value] petabytes (1000⁵ bytes).
  const ByteSize.petabytes(int value) : this(value * 1000000000000000);

  /// A size of [value] kibibytes (1024 bytes).
  const ByteSize.kibibytes(int value) : this(value * 1024);

  /// A size of [value] mebibytes (1024² bytes).
  const ByteSize.mebibytes(int value) : this(value * 1048576);

  /// A size of [value] gibibytes (1024³ bytes).
  const ByteSize.gibibytes(int value) : this(value * 1073741824);

  /// A size of [value] tebibytes (1024⁴ bytes).
  const ByteSize.tebibytes(int value) : this(value * 1099511627776);

  /// A size of [value] pebibytes (1024⁵ bytes).
  const ByteSize.pebibytes(int value) : this(value * 1125899906842624);

  /// Parses sizes such as `1.5 GB`, `2GiB`, `10M`, `1e3 KB`, `-5 MB` and
  /// arithmetic on them (`1 GB + 512 MB`).
  ///
  /// A fraction of a byte is rounded to the nearest byte. Single sizes are
  /// exact at any length; arithmetic is exact up to 2^53 bytes.
  ///
  /// Throws a [FormatException] when [input] is not a size or does not fit.
  static ByteSize parse(
    String input, {
    ByteStandard standard = ByteStandard.si,
  }) {
    final bytes = parseWholeBytes(input, standard);
    if (bytes != null) return ByteSize(bytes);
    // Read it again for the error that says what is wrong.
    parseSize<SizeUnit>(input: input, standard: standard);
    throw FormatException('Size out of range', input);
  }

  /// Like [parse], but returns null instead of throwing.
  ///
  /// `ByteConverter.tryParse` reports what was wrong with the input.
  static ByteSize? tryParse(
    String input, {
    ByteStandard standard = ByteStandard.si,
  }) {
    final bytes = parseWholeBytes(input, standard);
    return bytes == null ? null : ByteSize(bytes);
  }

  /// No bytes.
  static const zero = ByteSize(0);

  /// The size in bits.
  int get inBits => inBytes * 8;

  /// The size in kilobytes (1000 bytes).
  double get inKilobytes => inBytes / 1000;

  /// The size in megabytes (1000² bytes).
  double get inMegabytes => inBytes / 1000000;

  /// The size in gigabytes (1000³ bytes).
  double get inGigabytes => inBytes / 1000000000;

  /// The size in terabytes (1000⁴ bytes).
  double get inTerabytes => inBytes / 1000000000000;

  /// The size in petabytes (1000⁵ bytes).
  double get inPetabytes => inBytes / 1000000000000000;

  /// The size in kibibytes (1024 bytes).
  double get inKibibytes => inBytes / 1024;

  /// The size in mebibytes (1024² bytes).
  double get inMebibytes => inBytes / 1048576;

  /// The size in gibibytes (1024³ bytes).
  double get inGibibytes => inBytes / 1073741824;

  /// The size in tebibytes (1024⁴ bytes).
  double get inTebibytes => inBytes / 1099511627776;

  /// The size in pebibytes (1024⁵ bytes).
  double get inPebibytes => inBytes / 1125899906842624;

  /// Whether this is less than zero bytes.
  bool get isNegative => inBytes < 0;

  /// Whether this is exactly zero bytes.
  bool get isZero => inBytes == 0;

  /// The size without its sign.
  ByteSize abs() => ByteSize(inBytes.abs());

  /// The sum of two sizes.
  ByteSize operator +(ByteSize other) => ByteSize(inBytes + other.inBytes);

  /// The difference of two sizes, negative when [other] is larger.
  ByteSize operator -(ByteSize other) => ByteSize(inBytes - other.inBytes);

  /// The size with the opposite sign.
  ByteSize operator -() => ByteSize(-inBytes);

  /// This size [factor] times, rounded to the nearest byte.
  ByteSize operator *(num factor) => factor is int
      ? ByteSize(inBytes * factor)
      : ByteSize(_whole(inBytes * factor.toDouble()));

  /// This size divided by [divisor], rounded to the nearest byte.
  ByteSize operator /(num divisor) => ByteSize(_whole(inBytes / divisor));

  /// This size divided by [divisor], without the rest.
  ByteSize operator ~/(int divisor) => ByteSize(inBytes ~/ divisor);

  /// What is left after taking [other] away as often as it fits.
  ByteSize operator %(ByteSize other) => ByteSize(inBytes % other.inBytes);

  /// Whether this is smaller than [other].
  bool operator <(ByteSize other) => inBytes < other.inBytes;

  /// Whether this is smaller than or equal to [other].
  bool operator <=(ByteSize other) => inBytes <= other.inBytes;

  /// Whether this is larger than [other].
  bool operator >(ByteSize other) => inBytes > other.inBytes;

  /// Whether this is larger than or equal to [other].
  bool operator >=(ByteSize other) => inBytes >= other.inBytes;

  /// Negative, zero or positive as this is smaller than, equal to or larger
  /// than [other].
  int compareTo(ByteSize other) => inBytes.compareTo(other.inBytes);

  /// This size, or the nearest bound when it lies outside [min] to [max].
  ByteSize clamp(ByteSize min, ByteSize max) =>
      ByteSize(inBytes.clamp(min.inBytes, max.inBytes));

  /// How much of [total] this is, in percent. 0 when [total] is zero.
  double percentOf(ByteSize total) =>
      total.inBytes == 0 ? 0 : inBytes / total.inBytes * 100;

  /// The number of chunks of [chunk] bytes needed to hold this size.
  int chunks(ByteSize chunk) {
    if (chunk.inBytes <= 0) {
      throw ArgumentError.value(chunk.inBytes, 'chunk', 'Must be positive');
    }
    final whole = inBytes ~/ chunk.inBytes;
    return inBytes > whole * chunk.inBytes ? whole + 1 : whole;
  }

  /// The speed of moving this size in [time].
  ///
  /// ```dart
  /// final speed = received.per(stopwatch.elapsed);
  /// ```
  DataRate per(Duration time) {
    if (time <= Duration.zero) {
      throw ArgumentError.value(time, 'time', 'Must be positive');
    }
    return DataRate.bytesPerSecond(inBytes * 1e6 / time.inMicroseconds);
  }

  /// The time this size takes at [rate].
  Duration timeAt(DataRate rate) {
    if (rate.bitsPerSecond <= 0) {
      throw ArgumentError.value(rate, 'rate', 'Must be positive');
    }
    return rate.transferTimeForBytes(inBytes.toDouble());
  }

  /// Text for people, in the unit that reads best: `1.5 MB`.
  ///
  /// At most [precision] decimals are shown, without trailing zeros. With a
  /// [locale] such as `de` the number is written the way it is there. See
  /// [formatWith] for every other option.
  String format({
    ByteStandard standard = ByteStandard.si,
    int precision = 2,
    String? locale,
  }) {
    if (locale == null) {
      final text = formatWholeBytes(inBytes, standard, precision);
      if (text != null) return text;
    }
    return ByteDisplayOptions(inBytes.toDouble())
        .auto(standard: standard, precision: precision, locale: locale);
  }

  /// Text for people with every option in [options].
  String formatWith(ByteFormatOptions options) =>
      ByteDisplayOptions(inBytes.toDouble()).format(options);

  /// This size as a [ByteConverter], for its `display`, `storage` and other
  /// helpers. Throws an [ArgumentError] when negative.
  ByteConverter toConverter() => ByteConverter(inBytes.toDouble());

  /// This size as a [BigByteConverter]. Throws an [ArgumentError] when
  /// negative.
  BigByteConverter toBig() => BigByteConverter(BigInt.from(inBytes));
}

const _limit = 9223372036854775808.0; // 2^63

int _whole(double bytes) {
  if (!(bytes.abs() < _limit)) {
    throw RangeError('Size out of range: $bytes bytes');
  }
  return bytes.round();
}

ByteSize _of(num value, int unit) {
  final bytes = value.toDouble() * unit;
  final whole = _whole(bytes);
  return ByteSize(value is int ? value * unit : whole);
}

/// Writes sizes as `10.mb`, `1.5.gib` or `512.kib`.
///
/// `kb`, `mb`, `gb`, `tb` and `pb` are 1000-based; `kib`, `mib`, `gib`,
/// `tib` and `pib` are 1024-based. Fractions are rounded to the nearest byte.
extension ByteSizeNumExtension on num {
  /// This many kilobytes.
  ByteSize get kb => _of(this, 1000);

  /// This many megabytes.
  ByteSize get mb => _of(this, 1000000);

  /// This many gigabytes.
  ByteSize get gb => _of(this, 1000000000);

  /// This many terabytes.
  ByteSize get tb => _of(this, 1000000000000);

  /// This many petabytes.
  ByteSize get pb => _of(this, 1000000000000000);

  /// This many kibibytes.
  ByteSize get kib => _of(this, 1024);

  /// This many mebibytes.
  ByteSize get mib => _of(this, 1048576);

  /// This many gibibytes.
  ByteSize get gib => _of(this, 1073741824);

  /// This many tebibytes.
  ByteSize get tib => _of(this, 1099511627776);

  /// This many pebibytes.
  ByteSize get pib => _of(this, 1125899906842624);
}

/// Adds up sizes.
extension ByteSizeIterableExtension on Iterable<ByteSize> {
  /// The sum of all sizes, zero when there are none.
  ByteSize get total {
    var bytes = 0;
    for (final size in this) {
      bytes += size.inBytes;
    }
    return ByteSize(bytes);
  }
}

/// Turns a [ByteConverter] into a [ByteSize].
extension ByteConverterToByteSize on ByteConverter {
  /// This size in whole bytes, rounded to the nearest byte.
  ByteSize toByteSize() => ByteSize(_whole(bytes));
}

/// Turns a [BigByteConverter] into a [ByteSize].
extension BigByteConverterToByteSize on BigByteConverter {
  /// This size as a [ByteSize]. Throws a [RangeError] when it does not fit.
  ByteSize toByteSize() {
    if (bytes.bitLength > 63) {
      throw RangeError('Size out of range: $bytes bytes');
    }
    return ByteSize(bytes.toInt());
  }
}
