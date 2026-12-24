import 'byte_enums.dart';
import 'format_options.dart';
import 'humanize_number_format.dart';
import 'humanize_options.dart';
import 'locale_separators.dart';
import 'localized_unit_names.dart';
import 'number_text.dart';

export 'humanize_options.dart';

part 'parsing/big_size.dart';
part 'parsing/common.dart';
part 'parsing/duration.dart';
part 'parsing/expression.dart';
part 'parsing/literal.dart';
part 'parsing/rate.dart';
part 'parsing/size.dart';
part 'parsing/testing_helpers.dart';

// Typedef used by the expression parser to resolve literals
/// Resolver used by the expression parser to convert tokens into literal
/// values (numbers, identifiers) during evaluation.
typedef _LiteralResolver = _ExprValue Function(_Token token);

/// Internal structure returned by literal parsers containing normalized bytes
/// and metadata about the parsed unit and input.
class ByteParsingResult<TUnit> {
  /// Creates a parsing result with normalized bytes and unit metadata.
  const ByteParsingResult({
    required this.valueInBytes,
    required this.unit,
    required this.isBitInput,
    required this.normalizedInput,
    required this.unitSymbol,
    required this.rawValue,
  });

  /// Parsed value normalized to bytes.
  final double valueInBytes;

  /// The resolved unit type when available (may be null for ambiguous inputs).
  final TUnit? unit;

  /// Whether the input was specified as bits.
  final bool isBitInput;

  /// Canonical representation of the parsed input (trimmed, normalized symbol).
  final String normalizedInput;

  /// Canonical unit symbol detected from input (e.g., `MB`, `MiB`, `kb`).
  final String unitSymbol;

  /// The numeric component parsed from the input before unit conversion.
  final double rawValue;
}

// Local helper to compute unit symbol considering bits and SI k-case
String _unitSymbolFor(
  String chosenSymbol,
  bool useBits,
  ByteStandard effectiveStandard,
  HumanizeOptions opt,
) {
  final sym = chosenSymbol;
  if (useBits) {
    if (sym == 'B') return 'b';
    if (sym.endsWith('B')) return sym.replaceAll('B', 'b');
    if (sym.endsWith('b')) return sym; // already a bit unit like 'Mb'
    return 'b';
  }
  // Apply SI k-case preference only for SI symbols that use K prefix
  if (effectiveStandard == ByteStandard.si &&
      sym.length == 2 &&
      sym.endsWith('B') &&
      sym.startsWith('K')) {
    return opt.siKSymbolCase == SiKSymbolCase.lowerK ? 'kB' : 'KB';
  }
  return sym;
}

List<_Unit> _unitsFor(ByteStandard standard, bool bits) => switch (standard) {
      ByteStandard.si => bits ? _siBitUnits : _siByteUnits,
      ByteStandard.iec => bits ? _iecBitUnits : _iecByteUnits,
      ByteStandard.jedec => bits ? _jedecBitUnits : _jedecByteUnits,
    };

int _unitIndex(double bytes, List<_Unit> units) {
  var i = 0;
  final last = units.length - 1;
  while (i < last && bytes >= units[i + 1].bytes) {
    i++;
  }
  return i;
}

/// A byte count scaled to its natural unit.
/// [value] is unrounded and [rounded] has
/// the requested number of decimals.
typedef ScaledSize = ({
  double value,
  double rounded,
  String symbol,
  int power,
});

/// Picks the unit [bytes] reads best in. A value that would round to the unit
/// ratio at [digits] decimals moves up a unit, so nothing prints as "1000 KB".
ScaledSize scaleToUnit(
  double bytes,
  ByteStandard standard, {
  bool useBits = false,
  int digits = 2,
}) {
  final units = _unitsFor(standard, useBits);
  final d = clampDigits(digits);
  final (unit, q, fitted) = _bestUnit(bytes, units, standard, d);
  return (
    value: bytes / unit.bytes,
    rounded: q / kPow10[fitted],
    symbol: unit.symbol,
    power: unit.power,
  );
}

/// The unit to use, the number scaled by `10^d`, and the `d` it was given.
(_Unit, double, int) _bestUnit(
  double bytes,
  List<_Unit> units,
  ByteStandard standard,
  int digits, [
  ScaledRounding mode = ScaledRounding.halfAway,
]) {
  var i = _unitIndex(bytes.abs(), units);
  var d = fitDigits(bytes / units[i].bytes, digits);
  var q = _roundIn(bytes, units[i], d, mode);
  final ratio = standard == ByteStandard.si ? 1000.0 : 1024.0;
  if (i < units.length - 1 && q.abs() >= ratio * kPow10[d]) {
    i++;
    d = fitDigits(bytes / units[i].bytes, digits);
    q = _roundIn(bytes, units[i], d, mode);
  }
  return (units[i], q, d);
}

/// Largest unit that fits at least once in [quantity] (bytes, or bits with
/// [useBits]) and how many whole times it fits.
({int value, String symbol}) largestWholeUnit(
  BigInt quantity,
  ByteStandard standard, {
  bool useBits = false,
}) {
  final units = _unitsFor(standard, useBits);
  final ratio = BigInt.from(standard == ByteStandard.si ? 1000 : 1024);
  for (var i = units.length - 1; i > 0; i--) {
    final base = ratio.pow(i);
    if (quantity >= base) {
      return (value: (quantity ~/ base).toInt(), symbol: units[i].symbol);
    }
  }
  return (value: quantity.toInt(), symbol: units[0].symbol);
}

/// Fills a pattern such as `0.0 u`. See `ByteConverter.formatWith` for the
/// tokens. The sign token `S` is only read when [signToken] is true.
String formatPattern(
  double bytes,
  String pattern,
  ByteFormatOptions options, {
  bool useBits = false,
  bool signToken = true,
}) {
  // The mask sets the decimals: 0.00 is always two, 0.## up to two, 0 none.
  // Fraction digits in the options take precedence.
  var min = options.minimumFractionDigits;
  var max = options.maximumFractionDigits;
  if (min == null && max == null) {
    final mask = _patternMask.firstMatch(pattern)?[0];
    if (mask != null) {
      final dot = mask.indexOf('.');
      final decimals = dot < 0 ? '' : mask.substring(dot + 1);
      min = decimals.lastIndexOf('0') + 1;
      max = decimals.length;
    }
  }
  final res = humanize(
    bytes,
    HumanizeOptions(
      standard: options.standard,
      useBits: useBits,
      precision: options.precision,
      separator: options.separator,
      spacer: '',
      minimumFractionDigits: min,
      maximumFractionDigits: max,
      truncate: options.truncate,
      signed: options.signed,
      forceUnit: options.forceUnit,
      locale: options.locale,
      useGrouping: options.useGrouping,
      siKSymbolCase: options.siKSymbolCase,
      fixedWidth: options.fixedWidth,
      includeSignInWidth: options.includeSignInWidth,
    ),
  );
  final symbol = res.symbol;
  final value = res.text.substring(0, res.text.length - symbol.length);
  final shown = symbol == 'KB' && options.siKSymbolCase == SiKSymbolCase.lowerK
      ? 'kB'
      : symbol;
  return pattern.replaceAllMapped(_patternToken, (m) {
    switch (m[0]!) {
      case 'u':
        return shown;
      case 'U':
        return localizedUnitName(useBits ? symbol.toLowerCase() : symbol,
                locale: options.locale ?? 'en') ??
            shown;
      case 'S':
        if (!signToken) return 'S';
        if (!options.signed) return '';
        return bytes > 0 ? '+' : (bytes < 0 ? '-' : ' ');
      default:
        return value;
    }
  });
}

final _patternMask = RegExp(r'0[#0,]*(\.[#0]+)?');
final _patternToken = RegExp(r'0[#0,]*(\.[#0]+)?|[UuS]');

/// Parses "number unit" written for one locale. [decimal] is its decimal
/// separator when known, and [resolveUnit] maps a local word to a symbol.
ByteParsingResult<SizeUnit> parseLocalizedSize(
  String input,
  ByteStandard standard, {
  required String? decimal,
  required String? Function(String word) resolveUnit,
}) {
  final literal = _Literal(input, decimal: decimal);
  if (!literal.scan()) throw FormatException('Invalid format: $input');
  if (literal.hasUnit) {
    final word = literal.unitText;
    literal.replaceUnit(resolveUnit(word) ?? word);
    if (_sizeUnitOf(literal, standard) == null) {
      throw FormatException('Unknown unit: $word', input);
    }
  }
  return _sizeResult(
      literal, _sizeUnitOf(literal, standard)!, _toSizeUnit, false);
}

/// True when only standard, bits and precision differ from the defaults.
bool _isPlain(HumanizeOptions o) =>
    o.forceUnit == null &&
    o.locale == null &&
    o.minimumFractionDigits == null &&
    o.maximumFractionDigits == null &&
    !o.fullForm &&
    o.policy == null &&
    o.separator == null &&
    o.spacer == null &&
    o.showSpace &&
    !o.nonBreakingSpace &&
    !o.signed &&
    o.symbols == null &&
    o.zeroValue == null &&
    o.fixedWidth == null &&
    o.siKSymbolCase == SiKSymbolCase.upperK &&
    o.roundingMode == FormattingRoundingMode.halfAwayFromZero;

/// Formats a raw byte quantity according to [opt] producing a value, symbol,
/// and final text. Supports SI/IEC/JEDEC, bits/bytes, locale/grouping, min/max
/// fraction digits, rounding strategies, fixed-width padding, and optional
/// forced units.
///
/// Throws an [ArgumentError] when `forceUnit` is not a known unit.
HumanizeResult humanize(double bytes, HumanizeOptions opt) {
  if (_isPlain(opt)) {
    return _humanizePlain(bytes, opt.standard, opt.useBits, opt.precision);
  }
  if (bytes == 0 && opt.zeroValue != null) {
    return HumanizeResult(0, opt.useBits ? 'b' : 'B', opt.zeroValue!);
  }

  final standard = _selectEffectiveStandard(opt);
  final minGiven = opt.minimumFractionDigits;
  final maxGiven = opt.maximumFractionDigits;
  final minDigits = clampDigits(minGiven ?? 0);
  var digits = clampDigits(maxGiven ?? minGiven ?? opt.precision);
  if (digits < minDigits) digits = minDigits;
  final mode = opt.truncate && (minGiven != null || maxGiven != null)
      ? ScaledRounding.truncate
      : opt.roundingMode == FormattingRoundingMode.halfToEven
          ? ScaledRounding.halfEven
          : ScaledRounding.halfAway;

  final forced = opt.forceUnit;
  final _Unit unit;
  final double q;
  if (forced != null && forced.isNotEmpty) {
    unit = _forcedUnit(forced, standard, opt.useBits);
    digits = fitDigits(bytes / unit.bytes, digits);
    q = _roundIn(bytes, unit, digits, mode);
  } else {
    (unit, q, digits) = _bestUnit(
        bytes, _unitsFor(standard, opt.useBits), standard, digits, mode);
  }

  final v = q / kPow10[digits];
  final symbol = _unitSymbolFor(unit.symbol, unit.isBits, standard, opt);

  // With an explicit sign the number itself is written without one.
  var sign = _signedPrefixFor(v, opt);
  final shown = opt.signed ? v.abs() : v;
  var number = _formatHumanizedNumber(
    shown,
    opt.signed ? q.abs() : q,
    digits,
    minDigits,
    opt,
  );

  final width = opt.fixedWidth ?? 0;
  if (opt.includeSignInWidth && sign.isNotEmpty) {
    final padded = '$sign$number'.padLeft(width);
    sign = '';
    number = padded;
  } else {
    number = number.padLeft(width);
  }

  final name = opt.fullForm
      ? _fullUnitName(symbol, unit.isBits, v, opt)
      : opt.symbols?[symbol] ?? opt.symbols?[unit.symbol] ?? symbol;
  return HumanizeResult(
      v, unit.symbol, '$sign$number${_computeSpace(opt)}$name');
}

double _roundIn(double bytes, _Unit unit, int digits, ScaledRounding mode) =>
    unit.isBits
        ? roundScaled(bytes * 8, unit.bytes * 8, digits, mode)
        : roundScaled(bytes, unit.bytes, digits, mode);

HumanizeResult _humanizePlain(
  double bytes,
  ByteStandard standard,
  bool useBits,
  int precision,
) {
  final (unit, q, digits) = _bestUnit(
      bytes, _unitsFor(standard, useBits), standard, clampDigits(precision));
  return HumanizeResult(bytes / unit.bytes, unit.symbol,
      '${scaledText(q, digits)} ${unit.symbol}');
}

_Unit _forcedUnit(String name, ByteStandard standard, bool useBits) {
  final unit = _resolveUnit(name, 0, name.length, standard);
  if (unit == null) {
    throw ArgumentError.value(name, 'forceUnit', 'Unknown unit');
  }
  if (!useBits || unit.isBits) return unit;
  // "MB" together with useBits means megabits.
  return (unit.binary ? _iecBitUnits : _siBitUnits)[unit.power];
}

String _fullUnitName(String symbol, bool bits, double v, HumanizeOptions opt) {
  final full = _fullFormName(symbol, bits, locale: opt.locale);
  var name = full;
  if (v.abs() == 1.0) {
    final singular =
        localizedUnitSingularName(symbol, locale: opt.locale, bits: bits);
    if (singular != null) name = singular;
    // English has no registered singular forms: derive them ("1 byte").
    final locale = (opt.locale ?? '').toLowerCase();
    final english = locale.isEmpty ||
        locale == 'en' ||
        locale.startsWith('en-') ||
        locale.startsWith('en_');
    if (english && name == full && full != symbol && full.endsWith('s')) {
      name = full.substring(0, full.length - 1);
    }
  }
  final overrides = opt.fullForms;
  return overrides?[name] ?? overrides?[full] ?? name;
}
