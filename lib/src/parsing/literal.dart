part of '../_parsing.dart';

const double _k = 1024;

/// A resolved unit: its symbol, prefix power, and size in bytes.
class _Unit {
  const _Unit(this.symbol, this.power, this.bytes,
      {this.binary = false, this.isBits = false});

  final String symbol;
  final int power;
  final double bytes;

  /// Scaled by 1024 instead of 1000.
  final bool binary;
  final bool isBits;
}

const _siByteUnits = [
  _Unit('B', 0, 1),
  _Unit('KB', 1, 1e3),
  _Unit('MB', 2, 1e6),
  _Unit('GB', 3, 1e9),
  _Unit('TB', 4, 1e12),
  _Unit('PB', 5, 1e15),
  _Unit('EB', 6, 1e18),
  _Unit('ZB', 7, 1e21),
  _Unit('YB', 8, 1e24),
  _Unit('RB', 9, 1e27),
  _Unit('QB', 10, 1e30),
];

const _jedecByteUnits = [
  _Unit('B', 0, 1),
  _Unit('KB', 1, _k, binary: true),
  _Unit('MB', 2, _k * _k, binary: true),
  _Unit('GB', 3, _k * _k * _k, binary: true),
  _Unit('TB', 4, _k * _k * _k * _k, binary: true),
  _Unit('PB', 5, _k * _k * _k * _k * _k, binary: true),
  _Unit('EB', 6, _k * _k * _k * _k * _k * _k, binary: true),
  _Unit('ZB', 7, _k * _k * _k * _k * _k * _k * _k, binary: true),
  _Unit('YB', 8, _k * _k * _k * _k * _k * _k * _k * _k, binary: true),
];

const _iecByteUnits = [
  _Unit('B', 0, 1),
  _Unit('KiB', 1, _k, binary: true),
  _Unit('MiB', 2, _k * _k, binary: true),
  _Unit('GiB', 3, _k * _k * _k, binary: true),
  _Unit('TiB', 4, _k * _k * _k * _k, binary: true),
  _Unit('PiB', 5, _k * _k * _k * _k * _k, binary: true),
  _Unit('EiB', 6, _k * _k * _k * _k * _k * _k, binary: true),
  _Unit('ZiB', 7, _k * _k * _k * _k * _k * _k * _k, binary: true),
  _Unit('YiB', 8, _k * _k * _k * _k * _k * _k * _k * _k, binary: true),
];

const _siBitUnits = [
  _Unit('b', 0, 1 / 8, isBits: true),
  _Unit('Kb', 1, 1e3 / 8, isBits: true),
  _Unit('Mb', 2, 1e6 / 8, isBits: true),
  _Unit('Gb', 3, 1e9 / 8, isBits: true),
  _Unit('Tb', 4, 1e12 / 8, isBits: true),
  _Unit('Pb', 5, 1e15 / 8, isBits: true),
  _Unit('Eb', 6, 1e18 / 8, isBits: true),
  _Unit('Zb', 7, 1e21 / 8, isBits: true),
  _Unit('Yb', 8, 1e24 / 8, isBits: true),
  _Unit('Rb', 9, 1e27 / 8, isBits: true),
  _Unit('Qb', 10, 1e30 / 8, isBits: true),
];

const _iecBitUnits = [
  _Unit('b', 0, 1 / 8, isBits: true),
  _Unit('Kib', 1, _k / 8, binary: true, isBits: true),
  _Unit('Mib', 2, _k * _k / 8, binary: true, isBits: true),
  _Unit('Gib', 3, _k * _k * _k / 8, binary: true, isBits: true),
  _Unit('Tib', 4, _k * _k * _k * _k / 8, binary: true, isBits: true),
  _Unit('Pib', 5, _k * _k * _k * _k * _k / 8, binary: true, isBits: true),
  _Unit('Eib', 6, _k * _k * _k * _k * _k * _k / 8, binary: true, isBits: true),
  _Unit('Zib', 7, _k * _k * _k * _k * _k * _k * _k / 8,
      binary: true, isBits: true),
  _Unit('Yib', 8, _k * _k * _k * _k * _k * _k * _k * _k / 8,
      binary: true, isBits: true),
];

const _jedecBitUnits = [
  _Unit('b', 0, 1 / 8, isBits: true),
  _Unit('Kb', 1, _k / 8, binary: true, isBits: true),
  _Unit('Mb', 2, _k * _k / 8, binary: true, isBits: true),
  _Unit('Gb', 3, _k * _k * _k / 8, binary: true, isBits: true),
  _Unit('Tb', 4, _k * _k * _k * _k / 8, binary: true, isBits: true),
  _Unit('Pb', 5, _k * _k * _k * _k * _k / 8, binary: true, isBits: true),
  _Unit('Eb', 6, _k * _k * _k * _k * _k * _k / 8, binary: true, isBits: true),
  _Unit('Zb', 7, _k * _k * _k * _k * _k * _k * _k / 8,
      binary: true, isBits: true),
  _Unit('Yb', 8, _k * _k * _k * _k * _k * _k * _k * _k / 8,
      binary: true, isBits: true),
];

/// Stems of spelled-out units: "mega" + "byte", "gibi" + "bits", "m" + "bit".
const _siStems = <String, int>{
  '': 0, 'kilo': 1, 'mega': 2, 'giga': 3, 'tera': 4, 'peta': 5, //
  'exa': 6, 'zetta': 7, 'yotta': 8, 'ronna': 9, 'quetta': 10,
  'k': 1, 'm': 2, 'g': 3, 't': 4, 'p': 5, 'e': 6, 'z': 7, 'y': 8,
  'r': 9, 'q': 10,
};
const _iecStems = <String, int>{
  'kibi': 1, 'mebi': 2, 'gibi': 3, 'tebi': 4, 'pebi': 5, //
  'exbi': 6, 'zebi': 7, 'yobi': 8,
  'ki': 1, 'mi': 2, 'gi': 3, 'ti': 4, 'pi': 5, 'ei': 6, 'zi': 7, 'yi': 8,
};

int _prefixPower(int codeUnit) => switch (codeUnit | 0x20) {
      0x6B => 1, // k
      0x6D => 2, // m
      0x67 => 3, // g
      0x74 => 4, // t
      0x70 => 5, // p
      0x65 => 6, // e
      0x7A => 7, // z
      0x79 => 8, // y
      0x72 => 9, // r
      0x71 => 10, // q
      _ => 0,
    };

_Unit? _at(List<_Unit> units, int power) =>
    power < units.length ? units[power] : null;

/// "KB", "MB" ... in the given standard. IEC has no such symbols, so they keep
/// their decimal meaning there.
_Unit _plainByteUnit(int power, ByteStandard standard) =>
    standard == ByteStandard.jedec && power < _jedecByteUnits.length
        ? _jedecByteUnits[power]
        : _siByteUnits[power];

/// Resolves the unit written in `s[start, end)`, or null when unknown.
///
/// A lowercase `b` always means bits. A bare prefix ("10M", "5k") is a byte
/// unit of the active standard, and "Mi"/"Gi" are the IEC units.
_Unit? _resolveUnit(String s, int start, int end, ByteStandard standard) {
  final length = end - start;
  if (length <= 0) return null;
  final c0 = s.codeUnitAt(start);
  if (length == 1) {
    if (c0 == 0x42) return _siByteUnits[0];
    if (c0 == 0x62) return _siBitUnits[0];
  }
  if (length <= 3) {
    final power = _prefixPower(c0);
    if (power > 0) {
      if (length == 1) {
        return standard == ByteStandard.iec
            ? _at(_iecByteUnits, power)
            : _plainByteUnit(power, standard);
      }
      final c1 = s.codeUnitAt(start + 1);
      if (length == 2) {
        if (c1 == 0x42) return _plainByteUnit(power, standard);
        if (c1 == 0x62) return _siBitUnits[power];
        if (c1 == 0x69) return _at(_iecByteUnits, power);
      } else if (c1 | 0x20 == 0x69) {
        final c2 = s.codeUnitAt(start + 2);
        if (c2 == 0x42) return _at(_iecByteUnits, power);
        if (c2 == 0x62) return _at(_iecBitUnits, power);
      }
    }
  }
  if (length < 3) return null;
  var word = s.substring(start, end).toLowerCase();
  if (word.endsWith('s')) word = word.substring(0, word.length - 1);
  final bits = word.endsWith('bit');
  if (!bits && !word.endsWith('byte')) return null;
  final stem = word.substring(0, word.length - (bits ? 3 : 4));
  final si = _siStems[stem];
  if (si != null) {
    return bits ? _siBitUnits[si] : _plainByteUnit(si, standard);
  }
  final iec = _iecStems[stem];
  if (iec == null) return null;
  return bits ? _iecBitUnits[iec] : _iecByteUnits[iec];
}

bool _isDigit(int c) => (c ^ 0x30) <= 9;

bool _isSpace(int c) =>
    c == 0x20 ||
    (c >= 0x09 && c <= 0x0D) ||
    c == 0xA0 ||
    c == 0x202F ||
    (c >= 0x2000 && c <= 0x200A);

/// Underscore, apostrophe, or right single quote (Swiss grouping).
bool _isGroupMark(int c) => c == 0x5F || c == 0x27 || c == 0x2019;

/// One pass over "number, optional unit" without regular expressions.
class _Literal {
  _Literal(this.source, {this.decimal});

  String source;

  /// The decimal separator the caller expects ("." or ","), if known.
  final String? decimal;

  bool _negative = false;
  bool _overflow = false;
  int _mantissa = 0;
  int _fraction = 0;
  int _exponent = 0;
  int _signStart = 0;
  int _numberStart = 0;
  int _numberEnd = 0;
  String? _canonical;

  /// Range of everything after the number, without surrounding spaces.
  int unitStart = 0;
  int unitEnd = 0;

  bool get hasUnit => unitEnd > unitStart;
  String get unitText => source.substring(unitStart, unitEnd);

  /// Swaps the unit text for [symbol].
  void replaceUnit(String symbol) {
    source = source.replaceRange(unitStart, unitEnd, symbol);
    unitEnd = unitStart + symbol.length;
  }

  /// Reads the number. Returns false when the text does not start with one.
  bool scan() {
    final s = source;
    final n = s.length;
    var i = _skipSpaces(s, 0, n);
    _signStart = i;
    if (i < n) {
      final c = s.codeUnitAt(i);
      if (c == 0x2D || c == 0x2B) {
        _negative = c == 0x2D;
        i = _skipSpaces(s, i + 1, n);
      }
    }
    _numberStart = i;
    final digits = _readDigits(s, i, n);
    i = _numberEnd;
    if (_needsGrouping(s, i, n)) {
      i = _readGrouped(s, n);
      if (i < 0) return false;
    } else if (digits == 0) {
      return false;
    }
    _numberEnd = i;
    if (i < n && s.codeUnitAt(i) | 0x20 == 0x65) i = _readExponent(s, i, n);
    unitStart = _skipSpaces(s, i, n);
    var end = n;
    while (end > unitStart && _isSpace(s.codeUnitAt(end - 1))) {
      end--;
    }
    unitEnd = end;
    return true;
  }

  static int _skipSpaces(String s, int from, int n) {
    var i = from;
    while (i < n && _isSpace(s.codeUnitAt(i))) {
      i++;
    }
    return i;
  }

  /// Plain digits with at most one dot. Returns the number of digits read.
  int _readDigits(String s, int from, int n, {bool canonical = false}) {
    var i = from;
    var digits = 0;
    var dot = false;
    _mantissa = 0;
    _fraction = 0;
    _overflow = false;
    for (; i < n; i++) {
      final c = s.codeUnitAt(i);
      final d = c ^ 0x30;
      if (d <= 9) {
        if (_mantissa < 100000000000000) {
          _mantissa = _mantissa * 10 + d;
        } else {
          _overflow = true;
        }
        digits++;
        if (dot) _fraction++;
      } else if (c == 0x2E && !dot && (canonical || decimal != ',')) {
        dot = true;
      } else {
        break;
      }
    }
    if (!canonical) _numberEnd = i;
    return digits;
  }

  bool _needsGrouping(String s, int i, int n) {
    if (i >= n) return false;
    final c = s.codeUnitAt(i);
    if (c == 0x2C || c == 0x2E || _isGroupMark(c)) return true;
    if (!_isSpace(c)) return false;
    final j = _skipSpaces(s, i, n);
    return j < n && _isDigit(s.codeUnitAt(j));
  }

  int _readGrouped(String s, int n) {
    var j = _numberStart;
    var end = j;
    while (j < n) {
      final c = s.codeUnitAt(j);
      if (_isSpace(c)) {
        j++;
        continue;
      }
      if (!_isDigit(c) && c != 0x2C && c != 0x2E && !_isGroupMark(c)) break;
      end = ++j;
    }
    final text = _canonicalNumber(s.substring(_numberStart, end), decimal);
    if (text == null) return -1;
    _canonical = text;
    _readDigits(text, 0, text.length, canonical: true);
    return end;
  }

  /// "e3", "E-2". Anything else ("1 EB") is left for the unit.
  int _readExponent(String s, int i, int n) {
    var j = i + 1;
    var negative = false;
    if (j < n) {
      final c = s.codeUnitAt(j);
      if (c == 0x2D || c == 0x2B) {
        negative = c == 0x2D;
        j++;
      }
    }
    if (j >= n || !_isDigit(s.codeUnitAt(j))) return i;
    var e = 0;
    while (j < n && _isDigit(s.codeUnitAt(j))) {
      if (e < 100000) e = e * 10 + (s.codeUnitAt(j) ^ 0x30);
      j++;
    }
    _exponent = negative ? -e : e;
    return j;
  }

  /// Digits and at most one dot, without sign or exponent.
  String get _digitsText {
    var text = _canonical ?? source.substring(_numberStart, _numberEnd);
    if (text.startsWith('.')) text = '0$text';
    if (text.endsWith('.')) text = text.substring(0, text.length - 1);
    return text;
  }

  /// The number in a form `double.parse` accepts.
  String get numberText {
    final sign = _signStart < _numberStart ? (_negative ? '-' : '+') : '';
    final exponent = _exponent == 0 ? '' : 'e$_exponent';
    return '$sign$_digitsText$exponent';
  }

  /// The number multiplied by [factor], exact whenever the result is.
  double times(double factor) {
    final e = _exponent - _fraction;
    double r;
    if (_overflow || e < -22 || e > 22) {
      r = double.parse('${_digitsText}e$_exponent') * factor;
    } else {
      r = _mantissa * factor;
      if (e < 0) {
        r /= kPow10[-e];
      } else if (e > 0) {
        r *= kPow10[e];
      }
    }
    return _negative && r != 0 ? -r : r;
  }

  double get value => times(1);

  /// Byte count of this number in [unit], rounded only once, at the end.
  BigInt exactBytes(_Unit unit, RoundingMode rounding) {
    final text = _digitsText;
    final dot = text.indexOf('.');
    final digits = dot == -1 ? text : text.replaceFirst('.', '');
    final e = _exponent - (dot == -1 ? 0 : text.length - dot - 1);
    if (e.abs() > 4096) throw FormatException('Number out of range: $source');
    var n = BigInt.parse(digits) *
        BigInt.from(unit.binary ? 1024 : 1000).pow(unit.power);
    var d = BigInt.from(unit.isBits ? 8 : 1);
    final scale = BigInt.from(10).pow(e.abs());
    if (e < 0) {
      d *= scale;
    } else {
      n *= scale;
    }
    if (_negative) n = -n;
    final rem = n % d; // never negative
    final floor = (n - rem) ~/ d;
    if (rem == BigInt.zero) return floor;
    final twice = rem * BigInt.two;
    return switch (rounding) {
      RoundingMode.floor => floor,
      RoundingMode.ceil => floor + BigInt.one,
      RoundingMode.round =>
        twice > d || (twice == d && !_negative) ? floor + BigInt.one : floor,
    };
  }
}

final _groupSeparators = RegExp('[ .,]');

/// Turns a grouped or comma-decimal number into plain digits with a dot, or
/// returns null when the separators make no sense ("1.2.3", "1 2 3").
String? _canonicalNumber(String raw, String? decimal) {
  final buf = StringBuffer();
  for (var i = 0; i < raw.length; i++) {
    final c = raw.codeUnitAt(i);
    if (c == 0x5F) {
      if (i == 0 || i == raw.length - 1) return null;
    } else if (_isSpace(c) || _isGroupMark(c)) {
      buf.write(' ');
    } else {
      buf.writeCharCode(c);
    }
  }
  final text = buf.toString();
  final commas = ','.allMatches(text).length;
  final dots = '.'.allMatches(text).length;
  String? point;
  if (commas > 0 && dots > 0) {
    point = text.lastIndexOf(',') > text.lastIndexOf('.') ? ',' : '.';
    if ((point == ',' ? commas : dots) > 1) return null;
  } else if (commas + dots == 1) {
    final mark = commas == 1 ? ',' : '.';
    // A lone comma before exactly three digits reads as English grouping, and
    // so does a lone dot once the caller said the decimal mark is a comma.
    final grouping = (decimal == null ? mark == ',' : mark != decimal) &&
        !text.startsWith('0') &&
        !text.contains(' ') &&
        _isGrouped(text.split(_groupSeparators));
    point = grouping ? null : mark;
  }
  final cut = point == null ? -1 : text.indexOf(point);
  final whole = cut == -1 ? text : text.substring(0, cut);
  final fraction = cut == -1 ? '' : text.substring(cut + 1);
  if (whole.isEmpty && fraction.isEmpty) return null;
  if (fraction.contains(_groupSeparators)) return null;
  final groups = whole.split(_groupSeparators);
  if (groups.length > 1 && !_isGrouped(groups)) return null;
  final digits = whole.isEmpty ? '0' : groups.join();
  return fraction.isEmpty ? digits : '$digits.$fraction';
}

/// 1-3 digits, then groups of three (or two, as in 12,34,567), then three.
bool _isGrouped(List<String> groups) {
  if (groups.first.isEmpty || groups.first.length > 3) return false;
  if (groups.last.length != 3) return false;
  for (var i = 1; i < groups.length - 1; i++) {
    if (groups[i].length != 3 && groups[i].length != 2) return false;
  }
  return true;
}
