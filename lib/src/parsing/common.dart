part of '../_parsing.dart';

String _trimAndNormalize(String input) {
  // Collapse whitespace (including NBSP) to single spaces and trim ends
  return input.replaceAll(RegExp(r'[\u00A0\s]+'), ' ').trim();
}

bool _containsExpressionOperators(String input) {
  var previousNonSpace = '';
  for (var i = 0; i < input.length; i++) {
    final ch = input[i];
    switch (ch) {
      case '+':
      case '*':
      case '/':
        if (_isExponentSign(input, i)) continue;
        final suffix = _rateSuffixLength(input, i);
        if (suffix > 0) {
          i += suffix - 1;
          continue;
        }
        return true;
      case '(':
      case ')':
        return true;
      case '-':
        if (_isExponentSign(input, i)) continue;
        if (previousNonSpace.isEmpty || '+-*/('.contains(previousNonSpace)) {
          // Unary minus, continue scanning.
        } else {
          return true;
        }
        break;
      default:
        if (ch.trim().isNotEmpty) {
          previousNonSpace = ch;
        }
        break;
    }
  }
  return false;
}

/// Renders [v], already rounded to [q] / 10^[digits], for the locale in [opt]:
/// the registered formatter first, then the built-in separators.
String _formatHumanizedNumber(
  double v,
  double q,
  int digits,
  int minDigits,
  HumanizeOptions opt,
) {
  final locale = opt.locale;
  final localized = locale != null && locale.isNotEmpty;
  if (localized) {
    final formatter = humanizeNumberFormatter;
    if (formatter != null) {
      try {
        final formatted = formatter(v, opt);
        if (formatted.isNotEmpty) return formatted;
      } catch (_) {
        // A failing formatter must not break output: use the built-in one.
      }
    }
  }
  final plain = scaledText(q, digits, minDigits);
  final separators = localized ? separatorsFor(locale) : null;
  if (separators != null) {
    return applySeparators(
      plain,
      separators,
      grouping: opt.useGrouping,
      decimal: opt.separator,
    );
  }
  final decimal = opt.separator;
  return decimal == null || decimal == '.'
      ? plain
      : plain.replaceFirst('.', decimal);
}

String _fullFormName(String symbol, bool bits, {String? locale}) {
  final localized = localizedUnitName(
    bits ? symbol.toLowerCase() : symbol,
    locale: locale,
  );
  if (localized != null) {
    return localized;
  }

  // English defaults (fallback)
  final map = localizedUnitNameMapForDefaultLocale();
  final key = bits ? symbol.toLowerCase() : symbol;
  return map[key] ?? symbol;
}

/// Resolves the effective [ByteStandard] from [HumanizeOptions] and policy.
ByteStandard _selectEffectiveStandard(HumanizeOptions opt) {
  if (opt.policy == null || opt.policy == UnitPolicy.auto) {
    return opt.standard;
  }
  switch (opt.policy!) {
    case UnitPolicy.preferBinaryPowers:
    case UnitPolicy.memory:
      return ByteStandard.iec;
    case UnitPolicy.storage:
      return ByteStandard.jedec;
    case UnitPolicy.network:
      return ByteStandard.si;
    case UnitPolicy.auto:
      return opt.standard;
  }
}

String _computeSpace(HumanizeOptions opt) {
  if (opt.spacer != null) return opt.spacer!;
  if (!opt.showSpace) return '';
  return opt.nonBreakingSpace ? '\u00A0' : ' ';
}

String _signedPrefixFor(double v, HumanizeOptions opt) {
  if (!opt.signed) return '';
  if (v > 0) return '+';
  if (v < 0) return '-';
  return ' ';
}
