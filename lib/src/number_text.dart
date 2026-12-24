/// Number rounding and rendering shared by every formatter in the package.
library;

/// Exact powers of ten (10^0 to 10^22 are all exact doubles).
const List<double> kPow10 = [
  1.0, 1e1, 1e2, 1e3, 1e4, 1e5, 1e6, 1e7, 1e8, 1e9, 1e10, 1e11, //
  1e12, 1e13, 1e14, 1e15, 1e16, 1e17, 1e18, 1e19, 1e20, 1e21, 1e22,
];

const double _maxExact = 9007199254740992.0; // 2^53

/// How [roundScaled] treats the part that does not fit.
enum ScaledRounding {
  /// Halves away from zero.
  halfAway,

  /// Halves to the nearest even digit.
  halfEven,

  /// Toward zero.
  truncate,
}

/// Fraction digits limited to what `toStringAsFixed` supports.
int clampDigits(int digits) => digits < 0 ? 0 : (digits > 20 ? 20 : digits);

/// Computes `x / base` rounded to [digits] decimals, returned multiplied by
/// `10^digits` (so the result is a whole number).
///
/// The division is done on integers when [x] and [base] are whole and small
/// enough, so ties are decided on the true value: 1005 B is exactly 1.005 KB
/// and rounds to 1.01, which plain double arithmetic gets wrong.
double roundScaled(
  double x,
  double base,
  int digits, [
  ScaledRounding mode = ScaledRounding.halfAway,
]) {
  final n = x * kPow10[digits];
  if (n <= _maxExact && n >= -_maxExact && base <= _maxExact) {
    final ni = n.toInt();
    if (ni == n && x == x.truncateToDouble()) {
      final bi = base.toInt();
      final q = ni ~/ bi;
      final rem = ni - q * bi;
      if (rem == 0 || mode == ScaledRounding.truncate) return q.toDouble();
      final twice = rem < 0 ? -rem * 2 : rem * 2;
      final up = twice > bi ||
          (twice == bi && (mode == ScaledRounding.halfAway || q.isOdd));
      return (up ? (ni < 0 ? q - 1 : q + 1) : q).toDouble();
    }
  }
  final scaled = x / base * kPow10[digits];
  switch (mode) {
    case ScaledRounding.halfAway:
      return scaled.roundToDouble();
    case ScaledRounding.truncate:
      return scaled.truncateToDouble();
    case ScaledRounding.halfEven:
      final floor = scaled.floorToDouble();
      if (scaled - floor == 0.5) return floor % 2 == 0 ? floor : floor + 1;
      return scaled.roundToDouble();
  }
}

/// [digits], or fewer when a double as large as [value] cannot hold that many
/// decimals. Printing them would only show floating point noise.
int fitDigits(double value, int digits) {
  final v = value.abs();
  var d = digits;
  while (d > 0 && v * kPow10[d] > _maxExact) {
    d--;
  }
  return d;
}

/// Renders a value produced by [roundScaled], keeping between [minDigits] and
/// [digits] decimals.
String scaledText(double q, int digits, [int minDigits = 0]) {
  if (digits <= 15 && q <= _maxExact && q >= -_maxExact) {
    final negative = q < 0;
    final n = (negative ? -q : q).toInt();
    final sign = negative ? '-' : '';
    if (digits == 0 && minDigits == 0) return '$sign$n';
    final f = kPow10[digits].toInt();
    final whole = n ~/ f;
    var frac = n - whole * f;
    if (frac == 0 && minDigits == 0) return '$sign$whole';
    var d = digits;
    while (d > minDigits && frac % 10 == 0) {
      frac ~/= 10;
      d--;
    }
    final text = d == 0 ? '' : frac.toString().padLeft(d, '0');
    return '$sign$whole.${text.padRight(minDigits, '0')}';
  }
  return fixedText(q / kPow10[digits], digits, minDigits);
}

/// [v] with at most [digits] and at least [minDigits] decimals, never in
/// exponent notation and never limited to 64 bits.
String fixedText(double v, int digits, [int minDigits = 0]) {
  if (v.abs() >= 1e21) {
    final whole = BigInt.from(v).toString();
    return minDigits == 0 ? whole : '$whole.${'0' * minDigits}';
  }
  final s = v.toStringAsFixed(digits);
  if (digits == minDigits) return s;
  if (digits < minDigits) {
    final start = digits == 0 ? '$s.' : s;
    return start.padRight(start.length + minDigits - digits, '0');
  }
  final keep = s.length - (digits - minDigits);
  var end = s.length;
  while (end > keep && s.codeUnitAt(end - 1) == 0x30) {
    end--;
  }
  if (s.codeUnitAt(end - 1) == 0x2E) end--;
  return s.substring(0, end);
}

/// [value] rounded to [precision] decimals. Whole results come back as `int`
/// when they fit; a negative [precision] returns [value] untouched.
num roundTo(double value, int precision) {
  if (precision < 0) return value;
  if (value == value.truncateToDouble()) {
    return value.abs() < 9e18 ? value.toInt() : value;
  }
  final f = kPow10[clampDigits(precision)];
  final scaled = value * f;
  return scaled.abs() >= _maxExact ? value : scaled.roundToDouble() / f;
}

/// Power of ten of the leading digit of a positive [x] (1000 gives 3).
int decimalExponent(double x) {
  final s = x.toStringAsExponential();
  return int.parse(s.substring(s.indexOf('e') + 1));
}

/// Rounds [bytes] / [base] to at most [digits] decimals with integers only.
String exactQuotientText(BigInt bytes, BigInt base, int digits) {
  final d = clampDigits(digits);
  final scale = BigInt.from(10).pow(d);
  final q = (bytes * scale * BigInt.two + base) ~/ (base * BigInt.two);
  final whole = (q ~/ scale).toString();
  final rest = q % scale;
  if (rest == BigInt.zero) return whole;
  final fraction =
      rest.toString().padLeft(d, '0').replaceFirst(RegExp(r'0+$'), '');
  return '$whole.$fraction';
}
