part of '../_parsing.dart';

final _trailingDivisor = RegExp(r'/\s*([A-Za-zµμ]+)\s*$');

/// "10 MB / parsec": report the unknown duration instead of a unit error.
void _checkTrailingDuration(String input) {
  final match = _trailingDivisor.firstMatch(input);
  if (match == null) return;
  try {
    _parseDurationLiteral(match.group(1)!);
  } on FormatException catch (e) {
    if (e.message.startsWith('Unknown duration unit')) rethrow;
  }
}

/// Parses a size [input] like [parseSize], with [BigSizeUnit] metadata.
ByteParsingResult<BigSizeUnit> parseSizeBig({
  required String input,
  required ByteStandard standard,
  bool strictBits = false,
}) {
  _checkTrailingDuration(input);
  return _parseSizeWith(input, standard, strictBits, _toBigSizeUnit);
}

/// Parses [input] to a whole number of bytes without going through a double.
///
/// Literals are exact for any number of digits. Expressions are evaluated in
/// double precision.
({BigInt bytes, ByteParsingResult<BigSizeUnit> info}) parseSizeExact({
  required String input,
  required ByteStandard standard,
  required RoundingMode rounding,
  bool strictBits = false,
}) {
  final literal = _Literal(input);
  if (literal.scan()) {
    final unit = _sizeUnitOf(literal, standard);
    if (unit != null) {
      final info = _sizeResult(literal, unit, _toBigSizeUnit, strictBits);
      return (bytes: literal.exactBytes(unit, rounding), info: info);
    }
  }
  final info =
      parseSizeBig(input: input, standard: standard, strictBits: strictBits);
  final v = info.valueInBytes;
  if (!v.isFinite) {
    throw FormatException('Invalid numeric value in input: $input');
  }
  final whole = switch (rounding) {
    RoundingMode.floor => v.floorToDouble(),
    RoundingMode.ceil => v.ceilToDouble(),
    RoundingMode.round => v.roundToDouble(),
  };
  return (bytes: BigInt.from(whole), info: info);
}
