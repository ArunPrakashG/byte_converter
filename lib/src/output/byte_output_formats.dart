import '../_parsing.dart' show largestWholeUnit, scaleToUnit;
import '../byte_converter_base.dart';
import '../byte_enums.dart';
import '../number_text.dart' show decimalExponent, fixedText;

/// Provides structured output formats for programmatic use.
///
/// Access via the `output` extension property on [ByteConverter]:
/// ```dart
/// final size = ByteConverter.fromKiloBytes(1536);
/// print(size.output.asArray);   // [1.5, 'MB']
/// print(size.output.asTuple);   // (1.5, 'MB')
/// print(size.output.asMap);     // {'value': 1.5, 'unit': 'MB', 'standard': 'SI'}
/// print(size.output.exponent);  // 6
/// ```
class ByteOutputFormats {
  /// Creates output formats for the given byte value.
  ///
  /// Pass [exactBytes] when the count does not fit in a double exactly.
  const ByteOutputFormats(
    this._bytes, {
    this.standard = ByteStandard.si,
    BigInt? exactBytes,
  }) : _exact = exactBytes;

  final double _bytes;
  final BigInt? _exact;

  /// The byte standard to use for unit calculations.
  final ByteStandard standard;

  /// Returns the largest unit in which this size is at least one whole unit,
  /// together with the integer part of the value in that unit.
  ///
  /// Uses the [standard] this namespace was created with. With
  /// `useBytes: false` the size is measured in bits instead (symbols `Kb`...).
  /// Example: 1536 B under SI -> `(value: 1, symbol: 'KB')`.
  ({int value, String symbol}) largestWholeNumber({bool useBytes = true}) {
    final exact = _exact;
    final BigInt quantity;
    if (exact != null) {
      quantity = useBytes ? exact : exact * BigInt.from(8);
    } else {
      quantity =
          BigInt.from((useBytes ? _bytes : _bytes * 8.0).floorToDouble());
    }
    return largestWholeUnit(quantity, standard, useBits: !useBytes);
  }

  /// Returns the size as a list: [value, unit].
  ///
  /// Example: `[1.5, 'MB']`
  List<dynamic> get asArray {
    final (value, unit) = _bestUnit();
    return [value, unit];
  }

  /// Returns the size as a Dart 3 record: (value, unit).
  ///
  /// Example: `(1.5, 'MB')`
  (double, String) get asTuple {
    final (value, unit) = _bestUnit();
    return (value, unit);
  }

  /// Returns the size as a map with metadata.
  ///
  /// Example:
  /// ```dart
  /// {
  ///   'value': 1.5,
  ///   'unit': 'MB',
  ///   'standard': 'SI',
  ///   'bytes': 1500000,
  ///   'bits': 12000000
  /// }
  /// ```
  Map<String, dynamic> get asMap {
    final (value, unit) = _bestUnit();
    return {
      'value': value,
      'unit': unit,
      'standard': standard.name.toUpperCase(),
      'bytes': _bytes,
      'bits': (_bytes * 8).round(),
    };
  }

  /// Returns the SI exponent (power of 10) for the byte value.
  ///
  /// Examples:
  /// - KB (10³) → 3
  /// - MB (10⁶) → 6
  /// - GB (10⁹) → 9
  ///
  /// For IEC standard, returns binary exponent (power of 2).
  int get exponent {
    if (_bytes == 0) return 0;
    if (_bytes < 1) return 0;

    if (standard == ByteStandard.iec) {
      var n = 0;
      for (var x = _bytes; x >= 2; x /= 2) {
        n++;
      }
      return n;
    }
    return decimalExponent(_bytes);
  }

  /// Returns the unit exponent level (0 for B, 1 for KB, 2 for MB, etc.).
  ///
  /// This is useful for sorting or grouping by magnitude.
  int get unitLevel => scaleToUnit(_bytes, standard).power;

  /// Returns raw bytes as a BigInt for precision operations.
  BigInt get asBigInt => _exact ?? BigInt.from(_bytes.roundToDouble());

  /// Returns the size formatted for JSON serialization.
  ///
  /// Example:
  /// ```dart
  /// {
  ///   'bytes': 1500000,
  ///   'formatted': '1.5 MB',
  ///   'unit': 'MB',
  ///   'value': 1.5
  /// }
  /// ```
  Map<String, dynamic> get asJson {
    final (value, unit) = _bestUnit();
    final formatted = '${fixedText(value, 2)} $unit';
    return {
      'bytes': _bytes.round(),
      'formatted': formatted,
      'unit': unit,
      'value': value,
    };
  }

  /// Returns the raw byte count as an integer. Counts of 2^63 and above do not
  /// fit; use [asBigInt] for those.
  int get asInt => _bytes.round();

  /// Returns the raw byte count as a double.
  double get asDouble => _bytes;

  (double value, String unit) _bestUnit() {
    final s = scaleToUnit(_bytes, standard);
    return (s.power == 0 ? _bytes : s.rounded, s.symbol);
  }
}
