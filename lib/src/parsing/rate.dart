part of '../_parsing.dart';

/// Result of parsing a data rate literal or expression.
class RateParsingResult {
  /// Aggregate result of parsing a rate literal.
  const RateParsingResult({
    required this.bitsPerSecond,
    required this.normalizedInput,
    required this.unitSymbol,
    required this.isBitInput,
    required this.rawValue,
  });

  /// Bits per second value of the parsed input.
  final double bitsPerSecond;

  /// Canonical normalized representation (e.g., "10 MB/s").
  final String normalizedInput;

  /// Canonical unit symbol (e.g., MB, MiB, kb).
  final String unitSymbol;

  /// Whether the input unit was expressed in bits.
  final bool isBitInput;

  /// Numeric component before applying unit multiplier.
  final double rawValue;
}

final _perSecond = RegExp(
  r'(?:\s*/\s*|\s*\bper\s+)(?:s|secs?|seconds?)$|ps$',
  caseSensitive: false,
);

/// Reads "number unit/s", or returns null when the text is not that simple.
/// Without a unit the number is bits per second.
RateParsingResult? _rateFromLiteral(_Literal literal, ByteStandard standard) {
  var end = literal.unitEnd;
  if (literal.hasUnit) {
    final match = _perSecond.firstMatch(literal.unitText);
    if (match != null) end = literal.unitStart + match.start;
  }
  final unit = end == literal.unitStart
      ? _siBitUnits[0]
      : _resolveUnit(literal.source, literal.unitStart, end, standard);
  if (unit == null) return null;
  // IEC has no KB/MB, and a rate gives no other hint about which was meant.
  if (standard == ByteStandard.iec &&
      !unit.isBits &&
      !unit.binary &&
      unit.power > 0) {
    return null;
  }
  final bits = literal.times(unit.bytes * 8);
  if (!bits.isFinite) {
    throw FormatException('Number out of range: ${literal.source}');
  }
  return RateParsingResult(
    bitsPerSecond: bits,
    normalizedInput: '${literal.numberText} ${unit.symbol}/s',
    unitSymbol: unit.symbol,
    isBitInput: unit.isBits,
    rawValue: literal.value,
  );
}

final _lettersAndSlash = RegExp(r'^[A-Za-z/ ]+$');

/// Parses rates such as "100 Mbps", "12.5 MB/s", "10 MB per second" and
/// expressions like "2 GiB / 5s".
RateParsingResult parseRate({
  required String input,
  required ByteStandard standard,
}) {
  final literal = _Literal(input);
  final scanned = literal.scan();
  if (scanned) {
    final rate = _rateFromLiteral(literal, standard);
    if (rate != null) return rate;
  }
  _checkTrailingDuration(input);
  final normalized = _trimAndNormalize(input);
  if (_containsExpressionOperators(normalized)) {
    return _RateExpressionEvaluator(input: normalized, standard: standard)
        .evaluate();
  }
  if (scanned && _lettersAndSlash.hasMatch(literal.unitText)) {
    throw FormatException(
        'Unknown rate unit: ${literal.unitText}', input, literal.unitStart);
  }
  throw FormatException('Invalid rate format: $input');
}

class _RateExpressionEvaluator {
  _RateExpressionEvaluator({required this.input, required this.standard});

  final String input;
  final ByteStandard standard;

  RateParsingResult evaluate() {
    final value = _ExpressionParser(
      input: input,
      literalResolver: _resolveLiteral,
    ).parse();
    if (value.sizePower != 1 || value.timePower != -1) {
      throw FormatException(
          'Expression does not resolve to a data rate', input);
    }
    return RateParsingResult(
      bitsPerSecond: value.value * 8.0,
      normalizedInput: input,
      unitSymbol: 'expression',
      isBitInput: false,
      rawValue: value.value,
    );
  }

  _ExprValue _resolveLiteral(_Token token) {
    final literal = _Literal(token.lexeme);
    // "Mbps" and "MB/s" before durations, which also end in "s".
    final scanned = literal.scan() && literal.hasUnit;
    if (scanned && _perSecond.hasMatch(literal.unitText)) {
      final rate = _rateFromLiteral(literal, standard);
      if (rate != null) return _ExprValue(rate.bitsPerSecond / 8.0, 1, -1);
    }
    if (_looksLikeDurationLiteral(token.lexeme)) {
      try {
        return _ExprValue(_parseDurationLiteral(token.lexeme), 0, 1);
      } on FormatException catch (e) {
        // "5 Gbits" ends like a duration too; let the size parser decide.
        if (!e.message.startsWith('Unknown duration unit')) {
          throw FormatException(e.message, input, token.start);
        }
      }
    }
    // "1 Kb/min" has to agree with "1 Kb/s", where bits are decimal in JEDEC.
    if (scanned) {
      final unit = _resolveUnit(
          literal.source, literal.unitStart, literal.unitEnd, standard);
      if (unit != null && unit.isBits) {
        return _ExprValue(literal.times(unit.bytes), 1, 0);
      }
    }
    return _resolveSizeLiteral(token, input, standard, false);
  }
}
