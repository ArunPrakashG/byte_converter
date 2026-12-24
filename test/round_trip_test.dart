// Random sizes must survive formatting and parsing on every platform.
import 'dart:math' as math;

import 'package:byte_converter/byte_converter_full.dart';
import 'package:test/test.dart';

void main() {
  final random = math.Random(20261224);

  double randomBytes() =>
      (random.nextDouble() * math.pow(10, random.nextInt(16))).floorToDouble();

  test('format then parse stays within the printed precision', () {
    for (var i = 0; i < 20000; i++) {
      final bytes = randomBytes();
      for (final standard in ByteStandard.values) {
        final text =
            ByteConverter(bytes).display.auto(standard: standard, precision: 3);
        final back = ByteConverter.parse(text, standard: standard).bytes;
        // Half a unit in the third decimal of a number that is at least 1.
        expect((back - bytes).abs(), lessThanOrEqualTo(bytes * 0.000501),
            reason: '$bytes -> $text -> $back');
      }
    }
  });

  test('the number part is always below the next unit', () {
    for (var i = 0; i < 20000; i++) {
      // Close to a unit boundary, where rounding used to overflow.
      final power = 1 + random.nextInt(5);
      final si = random.nextBool();
      final edge = math.pow(si ? 1000.0 : 1024.0, power).toDouble();
      final bytes = (edge * (1 - random.nextDouble() * 1e-4)).floorToDouble();
      final standard = si ? ByteStandard.si : ByteStandard.iec;
      final text = ByteConverter(bytes).display.auto(standard: standard);
      final number = double.parse(text.split(' ').first);
      expect(number, lessThan(si ? 1000 : 1024), reason: '$bytes -> $text');
    }
  });

  test('exact byte counts survive in every supported locale', () {
    const locales = ['en', 'de', 'fr', 'es', 'ru', 'pl', 'de-CH', 'en-IN'];
    for (var i = 0; i < 5000; i++) {
      final bytes = randomBytes();
      final locale = locales[random.nextInt(locales.length)];
      final text =
          ByteConverter(bytes).display.auto(forceUnit: 'B', locale: locale);
      final back = parseLocalized(text, locale: locale);
      expect(back.value?.bytes, bytes, reason: '$locale: $bytes -> $text');
    }
  });

  test('BigByteConverter reads back any whole number of units', () {
    for (var i = 0; i < 2000; i++) {
      var n = BigInt.zero;
      for (var d = 0; d < 1 + random.nextInt(40); d++) {
        n = n * BigInt.from(10) + BigInt.from(random.nextInt(10));
      }
      expect(BigByteConverter.parse('$n B').bytes, n);
      expect(
          BigByteConverter.parse('$n GiB').bytes, n * BigInt.from(1024).pow(3));
      final compound = BigByteConverter(n).toHumanReadableCompound(
          options: const CompoundFormatOptions(
              standard: ByteStandard.si, maxParts: 20, useGrouping: false));
      final sum = compound.split(RegExp('(?<=B) ')).fold(BigInt.zero,
          (BigInt sum, part) => sum + BigByteConverter.parse(part).bytes);
      expect(sum, n, reason: compound);
    }
  });

  test('compound parts add up to the size', () {
    for (var i = 0; i < 5000; i++) {
      final bytes = randomBytes();
      final text = ByteConverter(bytes)
          .display
          .compound(options: const CompoundFormatOptions(maxParts: 10));
      final sum = text
          .split(RegExp('(?<=B) '))
          .fold(0.0, (double sum, p) => sum + ByteConverter.parse(p).bytes);
      expect(sum, bytes, reason: text);
    }
  });
}
