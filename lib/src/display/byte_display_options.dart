import '../_parsing.dart' show formatPattern, humanize, scaleToUnit;
import '../byte_converter_base.dart';
import '../byte_enums.dart';
import '../compound_format.dart';
import '../format_options.dart';
import '../humanize_options.dart';
import '../locale_separators.dart';
import '../number_text.dart';

/// Provides alternative display formats for byte values.
///
/// Access via the `display` extension property on [ByteConverter]:
/// ```dart
/// final size = ByteConverter.fromMegaBytes(1.5);
/// print(size.display.fuzzy());       // "about 1.5 MB"
/// print(size.display.scientific());  // "1.5 × 10⁶ B"
/// print(size.display.fractional);  // "1½ MB"
/// print(size.display.gnu());         // "1.5M"
/// ```
class ByteDisplayOptions {
  /// Creates display options for the given byte value.
  ///
  /// Pass [exactBytes] when the count does not fit in a double exactly.
  const ByteDisplayOptions(this._bytes, {BigInt? exactBytes})
      : _exact = exactBytes;

  final double _bytes;
  final BigInt? _exact;

  // Unicode superscript digits
  static const _superscripts = {
    '0': '⁰',
    '1': '¹',
    '2': '²',
    '3': '³',
    '4': '⁴',
    '5': '⁵',
    '6': '⁶',
    '7': '⁷',
    '8': '⁸',
    '9': '⁹',
  };

  // Unicode fraction characters - using final instead of const to avoid double key issues
  static final Map<double, String> _fractions = {
    0.25: '¼',
    0.5: '½',
    0.75: '¾',
    0.33: '⅓',
    0.67: '⅔',
    0.2: '⅕',
    0.4: '⅖',
    0.6: '⅗',
    0.8: '⅘',
    0.17: '⅙',
    0.83: '⅚',
    0.14: '⅐',
    0.13: '⅛',
    0.38: '⅜',
    0.63: '⅝',
    0.88: '⅞',
    0.11: '⅑',
    0.1: '⅒',
  };

  /// Returns a fuzzy/approximate description of the size.
  ///
  /// Examples:
  /// - "about 1.5 MB"
  /// - "almost 2 GB"
  /// - "just over 1 TB"
  /// - "exactly 1 KB"
  ///
  /// Set [locale] for localized output (future support).
  String fuzzy({String? locale}) {
    if (_bytes == 0) return '0 B';

    final (value, unit) = _bestUnit(0);
    final rounded = value.round();
    final diff = value - rounded;
    final absDiff = diff.abs();

    // Determine the fuzzy prefix
    String prefix;
    String displayValue;

    if (absDiff < 0.02) {
      // Very close to exact
      prefix = 'exactly';
      displayValue = rounded.toString();
    } else if (diff > 0 && diff < 0.15) {
      // Just over
      prefix = 'just over';
      displayValue = rounded.toString();
    } else if (diff < 0 && absDiff < 0.15) {
      // Just under
      prefix = 'just under';
      displayValue = rounded.toString();
    } else if (diff > 0 && diff >= 0.15 && diff < 0.35) {
      // About (above)
      prefix = 'about';
      displayValue = _formatValue(value);
    } else if (diff < 0 && absDiff >= 0.15 && absDiff < 0.35) {
      // Almost
      prefix = 'almost';
      displayValue = rounded.toString();
    } else {
      // Generic about
      prefix = 'about';
      displayValue = _formatValue(value);
    }

    return '$prefix $displayValue $unit';
  }

  /// Returns the size in scientific notation.
  ///
  /// Examples:
  /// - "1.5 × 10⁶ B" (default)
  /// - "1.5e6 B" (ascii mode)
  ///
  /// Set [ascii] to true for ASCII-only output (e.g., "1.5e6").
  /// Set [precision] to control decimal places (default: 2).
  String scientific({bool ascii = false, int precision = 2}) {
    if (_bytes == 0) return ascii ? '0e0 B' : '0 × 10⁰ B';
    final text = _bytes.toStringAsExponential(clampDigits(precision));
    final e = text.indexOf('e');
    final mantissa = text.substring(0, e);
    final exponent = int.parse(text.substring(e + 1));
    return ascii
        ? '${mantissa}e$exponent B'
        : '$mantissa × 10${_toSuperscript('$exponent')} B';
  }

  /// Returns the size with fractional Unicode characters.
  ///
  /// Examples:
  /// - "1½ MB"
  /// - "2¾ GB"
  /// - "3 TB" (when no suitable fraction)
  String fractional() {
    if (_bytes == 0) return '0 B';

    final (value, unit) = _bestUnit();
    final whole = value.floor();
    final frac = value - whole;

    // Find the closest fraction character
    String? fracChar;
    double minDiff = 0.05; // Tolerance for matching

    for (final entry in _fractions.entries) {
      final diff = (frac - entry.key).abs();
      if (diff < minDiff) {
        minDiff = diff;
        fracChar = entry.value;
      }
    }

    if (fracChar != null) {
      if (whole == 0) {
        return '$fracChar $unit';
      }
      return '$whole$fracChar $unit';
    }

    // No matching fraction, use regular formatting
    return '${_formatValue(value)} $unit';
  }

  /// Returns the size in GNU short format (like `ls -h` or `du -h`).
  ///
  /// Examples:
  /// - "500K"
  /// - "1.5M"
  /// - "2G"
  /// - "512" (for bytes)
  ///
  /// Set [precision] to control decimal places (default: 1).
  String gnu({int precision = 1}) {
    if (_bytes == 0) return '0';

    final digits = clampDigits(precision);
    final s = scaleToUnit(_bytes, ByteStandard.si, digits: digits);
    if (s.power == 0) return _bytes.round().toString();
    return '${fixedText(s.rounded, digits)}${s.symbol[0]}';
  }

  /// Returns the size with full word unit names.
  ///
  /// Examples:
  /// - "1.5 Megabytes"
  /// - "250 Kilobytes"
  /// - "1 Byte"
  ///
  /// Set [lowercase] to true for lowercase output.
  String fullWords({bool lowercase = false}) {
    if (_bytes == 0) return lowercase ? '0 bytes' : '0 Bytes';

    final (value, unit) = _bestUnit();
    final text = _formatValue(value);
    final name = '${_unitWords[unit]!}byte${text == '1' ? '' : 's'}';
    final result = '$text ${name[0].toUpperCase()}${name.substring(1)}';
    return lowercase ? result.toLowerCase() : result;
  }

  /// Returns the size with comma-separated byte count.
  ///
  /// Examples:
  /// - "1,536,000 bytes"
  /// - "1.536.000 bytes" (German locale)
  ///
  /// Set [locale] for locale-aware separators (for example `de` or `en-IN`).
  String withCommas({String? locale}) {
    final digits = _exact?.toString() ?? fixedText(_bytes.roundToDouble(), 0);
    final sep = (locale == null ? null : separatorsFor(locale)) ??
        const LocaleSeparators('.', ',');
    final unit = digits == '1' ? 'byte' : 'bytes';
    return '${applySeparators(digits, sep)} $unit';
  }

  static const _unitWords = {
    'B': '',
    'KB': 'kilo',
    'MB': 'mega',
    'GB': 'giga',
    'TB': 'tera',
    'PB': 'peta',
    'EB': 'exa',
    'ZB': 'zetta',
    'YB': 'yotta',
    'RB': 'ronna',
    'QB': 'quetta',
  };

  // Values of 10 and above show one decimal, so units are picked with one.
  (double value, String unit) _bestUnit([int digits = 1]) {
    final s = scaleToUnit(_bytes, ByteStandard.si, digits: digits);
    return (s.value, s.symbol);
  }

  // Format value with smart precision
  String _formatValue(double value) => fixedText(value, value >= 10 ? 1 : 2);

  // Convert number string to superscript
  String _toSuperscript(String num) {
    final buffer = StringBuffer();
    for (final char in num.split('')) {
      if (char == '-') {
        buffer.write('⁻');
      } else {
        buffer.write(_superscripts[char] ?? char);
      }
    }
    return buffer.toString();
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Extended API Methods (for namespace consolidation)
  // ─────────────────────────────────────────────────────────────────────────

  /// Formats with automatic unit selection and configurable options.
  ///
  /// This is the namespace equivalent of `ByteConverter.toHumanReadableAuto()`.
  ///
  /// ```dart
  /// final size = ByteConverter.fromGigaBytes(1.5);
  /// print(size.display.auto()); // "1.5 GB"
  /// print(size.display.auto(standard: ByteStandard.iec)); // "1.4 GiB"
  /// print(size.display.auto(minimumFractionDigits: 2)); // "1.50 GB"
  /// ```
  String auto({
    ByteStandard standard = ByteStandard.si,
    bool useBits = false,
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
    String? locale,
    bool useGrouping = true,
    SiKSymbolCase siKSymbolCase = SiKSymbolCase.upperK,
    int? fixedWidth,
    bool includeSignInWidth = false,
    Map<String, String>? symbols,
    String? zeroValue,
  }) {
    final res = humanize(
      _bytes,
      HumanizeOptions(
        standard: standard,
        useBits: useBits,
        precision: precision,
        showSpace: showSpace,
        nonBreakingSpace: nonBreakingSpace,
        fullForm: fullForm,
        fullForms: fullForms,
        separator: separator,
        spacer: spacer,
        minimumFractionDigits: minimumFractionDigits,
        maximumFractionDigits: maximumFractionDigits,
        truncate: truncate,
        signed: signed,
        forceUnit: forceUnit,
        locale: locale,
        useGrouping: useGrouping,
        siKSymbolCase: siKSymbolCase,
        fixedWidth: fixedWidth,
        includeSignInWidth: includeSignInWidth,
        symbols: symbols,
        zeroValue: zeroValue,
      ),
    );
    return res.text;
  }

  /// Formats using [ByteFormatOptions] configuration object.
  ///
  /// ```dart
  /// final size = ByteConverter.fromMegaBytes(100);
  /// final options = ByteFormatOptions(standard: ByteStandard.iec, precision: 1);
  /// print(size.display.format(options)); // "95.4 MiB"
  /// ```
  String format(ByteFormatOptions options) => auto(
        standard: options.standard,
        useBits: !(options.useBytes ?? true),
        precision: options.precision,
        showSpace: options.showSpace,
        nonBreakingSpace: options.nonBreakingSpace,
        fullForm: options.fullForm,
        fullForms: options.fullForms,
        separator: options.separator,
        spacer: options.spacer,
        minimumFractionDigits: options.minimumFractionDigits,
        maximumFractionDigits: options.maximumFractionDigits,
        truncate: options.truncate,
        signed: options.signed,
        forceUnit: options.forceUnit,
        locale: options.locale,
        useGrouping: options.useGrouping,
        siKSymbolCase: options.siKSymbolCase,
        fixedWidth: options.fixedWidth,
        includeSignInWidth: options.includeSignInWidth,
        symbols: options.symbols,
        zeroValue: options.zeroValue,
      );

  /// Compound mixed-unit formatting, e.g., "1 GiB 234 MiB".
  ///
  /// This is the namespace equivalent of `ByteConverter.toHumanReadableCompound()`.
  ///
  /// ```dart
  /// final size = ByteConverter.fromMegaBytes(1536);
  /// print(size.display.compound()); // "1 GiB 440 MiB"
  /// ```
  String compound(
      {CompoundFormatOptions options = const CompoundFormatOptions()}) {
    return formatCompound(_bytes, options);
  }

  /// Formats the size in a specific [unit].
  ///
  /// This is the namespace equivalent of `ByteConverter.toHumanReadable(unit)`.
  ///
  /// ```dart
  /// final size = ByteConverter.fromMegaBytes(1.5);
  /// print(size.display.inUnit(SizeUnit.KB)); // "1500 KB"
  /// print(size.display.inUnit(SizeUnit.GB, precision: 3)); // "0.002 GB"
  /// ```
  String inUnit(SizeUnit unit, {int precision = 2}) {
    final base = kPow10[3 * (SizeUnit.B.index - unit.index)];
    if (precision < 0) return '${_bytes / base} ${unit.name}';
    final d = fitDigits(_bytes / base, clampDigits(precision));
    return '${scaledText(roundScaled(_bytes, base, d), d)} ${unit.name}';
  }

  /// Pattern-based formatting with custom templates.
  ///
  /// Supported tokens:
  /// - `0.00` - the number with exactly two decimals; `0.##` with up to two;
  ///   `0` without decimals
  /// - `u` - unit symbol (KB, MiB, Mb)
  /// - `U` - unit full word (localized when available)
  /// - `S` - sign (+, -, or space when signed is true)
  ///
  /// ```dart
  /// final size = ByteConverter.fromMegaBytes(1.5);
  /// print(size.display.pattern('0.0 u'));   // "1.5 MB"
  /// print(size.display.pattern('0.00 U')); // "1.50 megabytes"
  /// ```
  String pattern(String pattern,
          {ByteFormatOptions options = const ByteFormatOptions()}) =>
      formatPattern(_bytes, pattern, options);
}
