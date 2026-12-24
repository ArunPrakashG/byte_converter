import 'number_text.dart';

const _siBytes = [
  'B', 'KB', 'MB', 'GB', 'TB', 'PB', 'EB', 'ZB', 'YB', 'RB', 'QB', //
];
const _iecBytes = [
  'B', 'KiB', 'MiB', 'GiB', 'TiB', 'PiB', 'EiB', 'ZiB', 'YiB', //
];
const _siBits = [
  'b', 'Kb', 'Mb', 'Gb', 'Tb', 'Pb', 'Eb', 'Zb', 'Yb', 'Rb', 'Qb', //
];

String _fast(double x, double ratio, List<String> symbols, int precision) {
  final last = symbols.length - 1;
  final size = x.abs();
  var i = 0;
  var base = 1.0;
  while (i < last && size >= base * ratio) {
    base *= ratio;
    i++;
  }
  final d = fitDigits(x / base, clampDigits(precision));
  var q = roundScaled(x, base, d);
  if (i < last && q.abs() >= ratio * kPow10[d]) {
    q = roundScaled(x, base * ratio, d);
    i++;
  }
  return '${scaledText(q, d)} ${symbols[i]}';
}

double _seconds(String per) => switch (per) {
      'ms' => 1e-3,
      'min' => 60.0,
      'h' => 3600.0,
      _ => 1.0,
    };

/// Formats [bytes] in SI units (B, KB, MB ... QB) with up to [precision]
/// decimals, trailing zeros trimmed. No locale, grouping or other options.
String fastHumanizeSiBytes(double bytes, {int precision = 2}) =>
    _fast(bytes, 1000, _siBytes, precision);

/// Formats [bytes] in IEC units (B, KiB, MiB ... YiB) with up to [precision]
/// decimals, trailing zeros trimmed.
String fastHumanizeIecBytes(double bytes, {int precision = 2}) =>
    _fast(bytes, 1024, _iecBytes, precision);

/// Formats [bytes] as SI bits (b, Kb, Mb ... Qb) with up to [precision]
/// decimals, trailing zeros trimmed.
String fastHumanizeSiBits(double bytes, {int precision = 2}) =>
    _fast(bytes * 8.0, 1000, _siBits, precision);

/// Formats a byte rate in SI units ("12.5 MB/s") with up to [precision]
/// decimals. [per] is the time base: 's', 'ms', 'min' or 'h'.
String fastHumanizeSiRateBytesPerSecond(double bytesPerSecond,
        {int precision = 2, String per = 's'}) =>
    '${_fast(bytesPerSecond * _seconds(per), 1000, _siBytes, precision)}/$per';

/// Formats a bit rate in SI units ("100 Mb/s") with up to [precision]
/// decimals. [per] is the time base: 's', 'ms', 'min' or 'h'.
String fastHumanizeSiRateBitsPerSecond(double bitsPerSecond,
        {int precision = 2, String per = 's'}) =>
    '${_fast(bitsPerSecond * _seconds(per), 1000, _siBits, precision)}/$per';
