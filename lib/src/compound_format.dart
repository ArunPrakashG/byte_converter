import 'humanize_number_format.dart';
import 'humanize_options.dart';

import 'byte_enums.dart';
import 'locale_separators.dart';
import 'localized_unit_names.dart';

/// Options controlling compound mixed-unit formatting, e.g. "1 GiB 234 MiB 12 KiB".
///
/// Compound formatting decomposes a total quantity (bytes or bits) into a
/// sequence of integral unit-part pairs, from the largest applicable unit down
/// to smaller units, up to [maxParts] parts. Values are always whole numbers
/// per unit (no fractional parts).
///
/// Key behaviors:
/// - [standard]: Choose SI (powers of 1000), IEC (powers of 1024), or JEDEC.
/// - [useBits]: When true, the decomposition is performed in bits (symbols are
///   lowercase), otherwise bytes (uppercase where applicable).
/// - [maxParts]: Maximum number of parts to include (default 2).
/// - [separator]: String between parts (default single space).
/// - [spacer]: String between the integer value and the unit text (default space).
/// - [zeroSuppress]: When true (default), leading zero-valued higher units are
///   omitted; the first emitted part will always have a positive count unless
///   [smallestUnit] forces inclusion.
/// - [smallestUnit]: Stop decomposition at this unit (inclusive). If omitted,
///   decomposition stops at the last non-zero remainder.
/// - [fullForm]: When true, unit symbols are replaced with localized full
///   names using [localizedUnitName] (bytes symbols remain uppercase, bits
///   lowercase). Optional [fullForms] can override per-name text.
/// - [locale] and [useGrouping]: If [useGrouping] is true, integer values are
///   written with the thousands separators of [locale]. This mainly affects
///   IEC where unit counts can reach 1,023. SI counts are in 0..999 by
///   construction and typically do not display grouping.
class CompoundFormatOptions {
  /// Creates compound-format options controlling decomposition and output.
  const CompoundFormatOptions({
    this.standard = ByteStandard.iec,
    this.useBits = false,
    this.maxParts = 2,
    this.separator = ' ',
    this.spacer = ' ',
    this.zeroSuppress = true,
    this.smallestUnit,
    this.fullForm = false,
    this.fullForms,
    this.locale,
    this.useGrouping = true,
  });

  /// Unit standard used to decompose the quantity (SI/IEC/JEDEC).
  final ByteStandard standard;

  /// When true, decompose in bits (lowercase symbols) instead of bytes.
  final bool useBits;

  /// Maximum number of parts returned, from largest to smallest.
  final int maxParts;

  /// String inserted between each unit part.
  final String separator;

  /// String inserted between the integer value and the unit text.
  final String spacer;

  /// When true, omit leading zero-valued larger units.
  final bool zeroSuppress;

  /// Force the smallest unit displayed (e.g., 'B' or 'b'). If null, stops at last non-zero.
  final String? smallestUnit;

  /// Whether to output localized full unit names instead of symbols.
  final bool fullForm;

  /// Overrides for localized full unit names.
  final Map<String, String>? fullForms;

  /// Optional locale for grouping when [useGrouping] is true.
  final String? locale;

  /// Whether to format integers using grouping separators.
  final bool useGrouping;
}

String _pluralize(String symbol, int value, bool bits,
    {String? locale, Map<String, String>? overrides}) {
  if (!bits) {
    final n = localizedUnitName(symbol, locale: locale) ?? symbol;
    final name =
        overrides != null && overrides.containsKey(n) ? overrides[n]! : n;
    return name;
  } else {
    final n = localizedUnitName(symbol.toLowerCase(), locale: locale) ??
        symbol.toLowerCase();
    final name =
        overrides != null && overrides.containsKey(n) ? overrides[n]! : n;
    return name;
  }
}

const _prefixes = ['', 'K', 'M', 'G', 'T', 'P', 'E', 'Z', 'Y', 'R', 'Q'];

const double _maxExact = 9007199254740992.0; // 2^53

String _symbol(int power, CompoundFormatOptions opt) {
  final i = power > 0 && opt.standard == ByteStandard.iec ? 'i' : '';
  final symbol = '${_prefixes[power]}${i}B';
  return opt.useBits ? symbol.toLowerCase() : symbol;
}

/// Splits a quantity into (count, symbol) pairs, largest unit first.
///
/// Works on whole numbers only, so the parts always add up to the input:
/// [whole] below 2^53, otherwise [quantity].
List<(int, String)> _decompose(
  int? whole,
  BigInt? quantity,
  CompoundFormatOptions opt,
) {
  final si = opt.standard == ByteStandard.si;
  final ratio = si ? 1000 : 1024;
  final top = si ? 10 : 8;

  var smallest = 0;
  final wanted = opt.smallestUnit?.toLowerCase();
  if (wanted != null) {
    for (var p = 0; p <= top; p++) {
      if (_symbol(p, opt).toLowerCase() == wanted) smallest = p;
    }
  }

  final parts = <(int, String)>[];
  var big = quantity ?? BigInt.zero;
  var small = whole;
  for (var p = top; p >= smallest; p--) {
    final int count;
    if (small == null) {
      final base = BigInt.from(ratio).pow(p);
      count = (big ~/ base).toInt();
      big = big % base;
      if (big.toDouble() < _maxExact) small = big.toInt();
    } else {
      final base = _power(ratio, p);
      if (base > small) {
        count = 0;
      } else {
        final b = base.toInt();
        count = small ~/ b;
        small -= count * b;
      }
    }
    // The last unit is written even when empty if it was asked for by name.
    final forced = p == smallest && wanted != null;
    if (count > 0 || (forced && (!opt.zeroSuppress || parts.isNotEmpty))) {
      parts.add((count, _symbol(p, opt)));
    }
    if (parts.length >= opt.maxParts) break;
  }
  if (parts.isEmpty) parts.add((0, _symbol(smallest, opt)));
  return parts;
}

double _power(int ratio, int power) {
  var r = 1.0;
  for (var i = 0; i < power; i++) {
    r *= ratio;
  }
  return r;
}

/// Formats an integer part, grouping thousands for the locale. A registered
/// [HumanizeNumberFormatter] wins over the built-in separators.
String _formatCompoundNumber(int value, CompoundFormatOptions opt) {
  if (!opt.useGrouping || value < 1000) return value.toString();
  final locale = opt.locale;
  final formatter = humanizeNumberFormatter;
  if (formatter != null && locale != null && locale.isNotEmpty) {
    try {
      final out = formatter(
        value.toDouble(),
        HumanizeOptions(
          locale: locale,
          precision: 0,
          minimumFractionDigits: 0,
          maximumFractionDigits: 0,
        ),
      );
      if (out.isNotEmpty) return out;
    } catch (_) {
      // fall through to the default grouping
    }
  }
  final sep = (locale == null ? null : separatorsFor(locale)) ??
      const LocaleSeparators('.', ',');
  return applySeparators('$value', sep);
}

/// Formats a byte quantity (in bytes) to a compound mixed-unit string.
///
/// The [opt.useBits] flag toggles bit-based output (lowercase symbols). Unit
/// labels can be localized via [CompoundFormatOptions.fullForm] and
/// [CompoundFormatOptions.fullForms]. When [CompoundFormatOptions.useGrouping]
/// is true, integer values >= 1000 will be grouped using the specified
/// [CompoundFormatOptions.locale] (if provided) or the default locale.
String formatCompound(double bytes, CompoundFormatOptions opt) {
  final quantity = opt.useBits ? (bytes * 8.0) : bytes;
  return quantity < _maxExact
      ? _joinParts(_decompose(quantity.floor(), null, opt), opt)
      : formatCompoundExact(BigInt.from(quantity), opt);
}

/// Like [formatCompound] for a whole [quantity] of any size, counted in bits
/// when [CompoundFormatOptions.useBits] is set and in bytes otherwise.
String formatCompoundExact(BigInt quantity, CompoundFormatOptions opt) {
  final small = quantity.toDouble() < _maxExact ? quantity.toInt() : null;
  return _joinParts(_decompose(small, quantity, opt), opt);
}

String _joinParts(List<(int, String)> parts, CompoundFormatOptions opt) {
  final locale = opt.locale;
  final fullForms = opt.fullForms;
  final unitTexts = parts.map((p) {
    final value = p.$1;
    final sym = p.$2;
    final name = opt.fullForm
        ? _pluralize(sym, value, opt.useBits,
            locale: locale, overrides: fullForms)
        : sym;
    final numStr = _formatCompoundNumber(value, opt);
    return '$numStr${opt.spacer}$name';
  }).toList();
  return unitTexts.join(opt.separator);
}
