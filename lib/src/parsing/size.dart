part of '../_parsing.dart';

const _sizeUnitByPower = [
  SizeUnit.B,
  SizeUnit.KB,
  SizeUnit.MB,
  SizeUnit.GB,
  SizeUnit.TB,
  SizeUnit.PB,
];

const _bigSizeUnitByPower = [
  BigSizeUnit.B,
  BigSizeUnit.KB,
  BigSizeUnit.MB,
  BigSizeUnit.GB,
  BigSizeUnit.TB,
  BigSizeUnit.PB,
  BigSizeUnit.EB,
  BigSizeUnit.ZB,
  BigSizeUnit.YB,
  BigSizeUnit.RB,
  BigSizeUnit.QB,
];

SizeUnit? _toSizeUnit(_Unit u) =>
    u.isBits || u.power == 0 || u.power > 5 || u.symbol.length != 2
        ? null
        : _sizeUnitByPower[u.power];

BigSizeUnit? _toBigSizeUnit(_Unit u) =>
    u.isBits ? BigSizeUnit.B : _bigSizeUnitByPower[u.power];

final _lettersOnly = RegExp(r'^[A-Za-z]+$');

Never _throwSizeError(_Literal? literal, String input) {
  if (literal != null && _lettersOnly.hasMatch(literal.unitText)) {
    throw FormatException(
        'Unknown unit: ${literal.unitText}', input, literal.unitStart);
  }
  throw FormatException('Invalid size format: $input');
}

/// Reads "number unit", or returns null when [literal] is not that simple.
/// A missing unit means bytes.
_Unit? _sizeUnitOf(_Literal literal, ByteStandard standard) {
  if (!literal.hasUnit) return _siByteUnits[0];
  final unit = _resolveUnit(
      literal.source, literal.unitStart, literal.unitEnd, standard);
  // IEC has no KB, and it is the symbol people mix up most (1000 or 1024).
  if (standard == ByteStandard.iec && unit?.symbol == 'KB') return null;
  // JEDEC's K, M, G are 1024-based for bits as well (memory sizes). Rates stay
  // decimal, so this lives here and not in [_resolveUnit].
  return unit != null &&
          unit.isBits &&
          !unit.binary &&
          standard == ByteStandard.jedec &&
          unit.power < _jedecBitUnits.length
      ? _jedecBitUnits[unit.power]
      : unit;
}

ByteParsingResult<TUnit> _sizeResult<TUnit>(
  _Literal literal,
  _Unit unit,
  TUnit? Function(_Unit) toUnit,
  bool strictBits,
) {
  final raw = literal.value;
  if (strictBits && unit.isBits && raw != raw.truncateToDouble()) {
    throw const FormatException('Fractional bits not allowed');
  }
  final bytes = unit.bytes == 1 ? raw : literal.times(unit.bytes);
  if (!bytes.isFinite) {
    throw FormatException('Number out of range: ${literal.source}');
  }
  final number = literal.numberText;
  return ByteParsingResult<TUnit>(
    valueInBytes: bytes,
    unit: literal.hasUnit ? toUnit(unit) : null,
    isBitInput: unit.isBits,
    normalizedInput: literal.hasUnit ? '$number ${unit.symbol}' : number,
    unitSymbol: unit.symbol,
    rawValue: raw,
  );
}

ByteParsingResult<TUnit> _parseSizeWith<TUnit>(
  String input,
  ByteStandard standard,
  bool strictBits,
  TUnit? Function(_Unit) toUnit,
) {
  final literal = _Literal(input);
  final scanned = literal.scan();
  if (scanned) {
    final unit = _sizeUnitOf(literal, standard);
    if (unit != null) return _sizeResult(literal, unit, toUnit, strictBits);
  }
  final normalized = _trimAndNormalize(input);
  if (_containsExpressionOperators(normalized)) {
    return _SizeExpressionEvaluator(
      input: normalized,
      standard: standard,
      strictBits: strictBits,
    ).evaluate<TUnit>();
  }
  _throwSizeError(scanned ? literal : null, input);
}

/// The byte count [parseSize] finds, without the metadata.
double parseSizeBytes(String input, ByteStandard standard, bool strictBits) {
  if (!strictBits) {
    final literal = _Literal(input);
    if (literal.scan()) {
      final unit = _sizeUnitOf(literal, standard);
      if (unit != null) {
        final bytes = literal.times(unit.bytes);
        if (bytes.isFinite) return bytes;
      }
    }
  }
  return parseSize<SizeUnit>(
          input: input, standard: standard, strictBits: strictBits)
      .valueInBytes;
}

/// [input] in whole bytes, a fraction rounded to the nearest byte. Null when it
/// is not a size or does not fit in 64 bits.
int? parseWholeBytes(String input, ByteStandard standard) {
  const limit = 9223372036854775808.0; // 2^63
  const exact = 9007199254740992.0; // 2^53
  final literal = _Literal(input);
  if (literal.scan()) {
    final unit = _sizeUnitOf(literal, standard);
    if (unit != null) {
      final bytes = literal.times(unit.bytes);
      if (bytes > -exact && bytes < exact) return bytes.round();
      if (!(bytes.abs() <= limit)) return null;
      final whole = literal.exactBytes(unit, RoundingMode.round);
      return whole.bitLength > 63 ? null : whole.toInt();
    }
  }
  if (!_containsExpressionOperators(input)) return null;
  final normalized = _trimAndNormalize(input);
  try {
    final bytes =
        _SizeExpressionEvaluator(input: normalized, standard: standard)
            .evaluate<SizeUnit>()
            .valueInBytes;
    return bytes.abs() < limit ? bytes.round() : null;
  } on FormatException {
    return null;
  }
}

/// Parses sizes such as "1.5 GB", "2GiB", "1e3 KB", "10M", "100 Mbit" and
/// arithmetic on them ("1 GB + 512 MB").
///
/// A lowercase `b` means bits. With [strictBits], fractional bit counts are
/// rejected.
ByteParsingResult<TUnit> parseSize<TUnit>({
  required String input,
  required ByteStandard standard,
  bool strictBits = false,
}) =>
    _parseSizeWith(
        input, standard, strictBits, (u) => _toSizeUnit(u) as TUnit?);

class _SizeExpressionEvaluator {
  _SizeExpressionEvaluator({
    required this.input,
    required this.standard,
    this.strictBits = false,
  });

  final String input;
  final ByteStandard standard;
  final bool strictBits;

  ByteParsingResult<TUnit> evaluate<TUnit>() {
    final value = _ExpressionParser(
      input: input,
      literalResolver: _resolveLiteral,
    ).parse();
    if (value.sizePower != 1 || value.timePower != 0) {
      throw FormatException(
          'Expression does not resolve to a byte size', input);
    }
    return ByteParsingResult<TUnit>(
      valueInBytes: value.value,
      unit: null,
      isBitInput: false,
      normalizedInput: input,
      unitSymbol: 'B',
      rawValue: value.value,
    );
  }

  _ExprValue _resolveLiteral(_Token token) =>
      _resolveSizeLiteral(token, input, standard, strictBits);
}

/// Resolves one operand of an expression to a plain number or a byte size.
_ExprValue _resolveSizeLiteral(
  _Token token,
  String input,
  ByteStandard standard,
  bool strictBits,
) {
  final literal = _Literal(token.lexeme);
  if (literal.scan()) {
    if (!literal.hasUnit) return _ExprValue(literal.value, 0, 0);
    final unit = _sizeUnitOf(literal, standard);
    if (unit != null) {
      final r = _sizeResult(literal, unit, _toSizeUnit, strictBits);
      return _ExprValue(r.valueInBytes, 1, 0);
    }
  }
  final text = token.lexeme.trim();
  // Not a size: a bad duration ("5 parsecs") deserves its own message.
  try {
    _parseDurationLiteral(text);
  } on FormatException catch (e) {
    if (e.message.startsWith('Unknown duration unit')) {
      throw FormatException(e.message, input, token.start);
    }
    throw FormatException('Invalid numeric literal: $text', input, token.start);
  }
  throw FormatException(
      'Unknown unit: ${literal.hasUnit ? literal.unitText : text}',
      input,
      token.start);
}
