import '_parsing.dart';
import 'big_byte_converter.dart';
import 'byte_converter_base.dart';
import 'byte_enums.dart';
import 'locale_separators.dart';
import 'localized_unit_names.dart';
import 'parse_result.dart';

/// Abstract view over an auto-parsed byte size, which may be backed by a
/// regular-precision or BigInt-precision implementation depending on size.
abstract class ParsedByteSize {
  /// Default const constructor for subclasses.
  ///
  /// Enables using `const` for lightweight wrapper instances when appropriate.
  const ParsedByteSize();

  /// True when the parsed value uses BigInt precision.
  bool get isBig;

  /// Byte count as a double for quick comparisons/thresholding.
  double get bytes;
}

/// Normal-sized parsed result backed by a [ByteConverter].
class ParsedNormal extends ParsedByteSize {
  /// Creates a [ParsedNormal] carrying a [ByteConverter] value.
  const ParsedNormal(this.value);

  /// The parsed value using double-based precision.
  final ByteConverter value;
  @override
  bool get isBig => false;
  @override
  double get bytes => value.asBytes().toDouble();
}

/// Parsed result carrying a [BigByteConverter] for very large magnitudes.
/// Large parsed result backed by a [BigByteConverter].
class ParsedBig extends ParsedByteSize {
  /// Creates a [ParsedBig] carrying a [BigByteConverter] value.
  const ParsedBig(this.value);

  /// The parsed value using BigInt precision for very large magnitudes.
  final BigByteConverter value;
  @override
  bool get isBig => true;
  @override
  double get bytes => value.asBytes.toDouble();
}

/// Parses [input] and returns either [ByteConverter] or [BigByteConverter]
/// depending on [thresholdBytes]. Useful when inputs may exceed 64-bit range.
/// Values >= [thresholdBytes] are parsed and returned as [ParsedBig].
ParsedByteSize parseByteSizeAuto(
  String input, {
  ByteStandard standard = ByteStandard.si,
  RoundingMode rounding = RoundingMode.round,
  double thresholdBytes = 9.22e18, // ~2^63 for practical split
}) {
  final (:bytes, :info) =
      parseSizeExact(input: input, standard: standard, rounding: rounding);
  return info.valueInBytes.abs() >= thresholdBytes
      ? ParsedBig(BigByteConverter(bytes))
      : ParsedNormal(ByteConverter(info.valueInBytes));
}

/// Parses a size written for [locale]: its decimal and grouping separators and
/// its unit words ("1,5 Go" and "1,5 gigaoctets" in French, "1,5 ГБ" in
/// Russian, "1.234,5 MB" in German).
///
/// Units resolve through [resolveLocalizedUnitSymbol], then as the symbols
/// [ByteConverter.parse] knows. Failures are returned, never thrown.
ParseResult<ByteConverter> parseLocalized(
  String input, {
  String? locale,
  ByteStandard standard = ByteStandard.si,
}) {
  final text = input.trim();
  if (text.isEmpty) {
    return ParseResult.failure(
      originalInput: input,
      error: const ParseError(message: 'Empty input'),
    );
  }
  try {
    final r = parseLocalizedSize(
      text,
      standard,
      decimal: locale == null ? null : separatorsFor(locale)?.decimal,
      resolveUnit: (word) => resolveLocalizedUnitSymbol(word, locale: locale),
    );
    if (r.valueInBytes < 0) {
      return ParseResult.failure(
        originalInput: input,
        error: const ParseError(message: 'Bytes cannot be negative'),
        normalizedInput: r.normalizedInput,
      );
    }
    return ParseResult.success(
      originalInput: input,
      value: ByteConverter(r.valueInBytes),
      normalizedInput: r.normalizedInput,
      detectedUnit: r.unitSymbol,
      isBitInput: r.isBitInput,
      parsedNumber: r.rawValue,
    );
  } on FormatException catch (e) {
    return ParseResult.failure(
      originalInput: input,
      error: ParseError(
        message: e.message,
        position: e.offset,
        exception: e,
      ),
      normalizedInput: text,
    );
  }
}
