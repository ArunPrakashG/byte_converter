library;

import 'src/humanize_number_format.dart';
import 'src/humanize_options.dart';
import 'src/locale_separators.dart';
import 'src/number_text.dart';

export 'byte_converter.dart';

/// Registers a number formatter without the intl dependency.
///
/// Since 3.1.0 the package writes the separators of about 45 locales on its
/// own whenever `locale` is set, so most apps no longer need this. The one
/// difference: with this formatter an unknown locale is written like English
/// instead of without grouping.
void enableByteConverterLite() => registerHumanizeNumberFormatter(_format);

/// Removes the formatter registered by [enableByteConverterLite].
void disableByteConverterLite() => clearHumanizeNumberFormatter();

String _format(double value, HumanizeOptions options) {
  final locale = options.locale;
  // An empty result tells the caller to use its default formatting.
  if (locale == null || locale.isEmpty || !value.isFinite) return '';

  final min = clampDigits(options.minimumFractionDigits ?? 0);
  final max = clampDigits(options.maximumFractionDigits ??
      options.minimumFractionDigits ??
      options.precision);
  return applySeparators(
    fixedText(value, max < min ? min : max, min),
    separatorsFor(locale) ?? const LocaleSeparators('.', ','),
    grouping: options.useGrouping,
  );
}
