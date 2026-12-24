/// Decimal and grouping separators for common locales.
library;

/// Separators used to write numbers in one locale.
class LocaleSeparators {
  /// Creates a separator pair.
  const LocaleSeparators(this.decimal, this.group, {this.indian = false});

  /// Decimal separator.
  final String decimal;

  /// Thousands separator.
  final String group;

  /// Groups of two after the first three digits (12,34,567).
  final bool indian;
}

const _dot = LocaleSeparators('.', ',');
const _comma = LocaleSeparators(',', '.');
const _space = LocaleSeparators(',', ' ');
const _swiss = LocaleSeparators('.', '’');
const _indian = LocaleSeparators('.', ',', indian: true);

const Map<String, LocaleSeparators> _byLocale = {
  'en': _dot, 'ja': _dot, 'zh': _dot, 'ko': _dot, 'th': _dot, //
  'he': _dot, 'ms': _dot,
  'de': _comma, 'es': _comma, 'pt': _comma, 'it': _comma, 'nl': _comma,
  'id': _comma, 'tr': _comma, 'da': _comma, 'el': _comma, 'ro': _comma,
  'hr': _comma, 'sl': _comma, 'sr': _comma, 'vi': _comma, 'ca': _comma,
  'fr': _space, 'ru': _space, 'uk': _space, 'pl': _space, 'cs': _space,
  'sk': _space, 'fi': _space, 'sv': _space, 'nb': _space, 'no': _space,
  'nn': _space, 'hu': _space, 'bg': _space, 'et': _space, 'lv': _space,
  'lt': _space,
  'hi': _indian, 'mr': _indian, 'gu': _indian, 'ta': _indian, 'te': _indian,
  'kn': _indian, 'ml': _indian, 'pa': _indian, 'en-in': _indian,
  // Regions that differ from their language.
  'de-ch': _swiss, 'de-li': _swiss, 'it-ch': _swiss,
  'es-mx': _dot, 'es-us': _dot, 'es-419': _dot,
};

/// Separators for [locale] ("de", "de-DE", "de_DE"), or null when unknown.
LocaleSeparators? separatorsFor(String locale) {
  // Apps format with one locale over and over.
  if (identical(locale, _lastLocale)) return _lastSeparators;
  _lastLocale = locale;
  return _lastSeparators = _lookUp(locale);
}

String? _lastLocale;
LocaleSeparators? _lastSeparators;

LocaleSeparators? _lookUp(String locale) {
  final key = locale.toLowerCase().replaceAll('_', '-');
  final exact = _byLocale[key];
  if (exact != null) return exact;
  final dash = key.indexOf('-');
  return dash == -1 ? null : _byLocale[key.substring(0, dash)];
}

/// Rewrites a plain number such as `-1234567.5` with the separators in [sep].
/// [decimal] overrides the decimal separator.
String applySeparators(
  String plain,
  LocaleSeparators sep, {
  bool grouping = true,
  String? decimal,
}) {
  final negative = plain.startsWith('-');
  final start = negative ? 1 : 0;
  final dot = plain.indexOf('.');
  final end = dot == -1 ? plain.length : dot;
  if (!grouping || end - start <= 3) {
    final mark = decimal ?? sep.decimal;
    return dot == -1 || mark == '.'
        ? plain
        : '${plain.substring(0, dot)}$mark${plain.substring(dot + 1)}';
  }
  final out = StringBuffer(negative ? '-' : '');
  for (var i = start; i < end; i++) {
    final left = end - i;
    final boundary =
        sep.indian ? left == 3 || (left > 3 && left.isOdd) : left % 3 == 0;
    if (i > start && boundary) out.write(sep.group);
    out.write(plain[i]);
  }
  if (dot != -1) {
    out
      ..write(decimal ?? sep.decimal)
      ..write(plain.substring(dot + 1));
  }
  return out.toString();
}
