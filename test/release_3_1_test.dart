// Regression cases for the bugs fixed in 3.1.0.
import 'dart:math' as math;

import 'package:byte_converter/byte_converter_full.dart';
import 'package:test/test.dart';

double bytesOf(String s, [ByteStandard standard = ByteStandard.si]) =>
    ByteConverter.parse(s, standard: standard).bytes;

BigInt bigOf(String s) => BigByteConverter.parse(s).bytes;

void main() {
  group('parsing', () {
    test('expressions keep SI units decimal', () {
      expect(bytesOf('1 GB + 500 MB'), 1.5e9);
      expect(bytesOf('1 GB + 512 MB'), 1.512e9);
      expect(bytesOf('1000 MB + 0 GB'), 1e9);
      expect(bytesOf('1 GB - 1000 MB'), 0);
      expect(bigOf('1 GB + 512 MB'), BigInt.from(1512000000));
    });

    test('short units, exponents and any case of binary units', () {
      expect(bytesOf('10M'), 1e7);
      expect(bytesOf('5k'), 5000);
      expect(bytesOf('2G', ByteStandard.jedec), 2 * math.pow(1024, 3));
      expect(bytesOf('2G', ByteStandard.iec), 2 * math.pow(1024, 3));
      expect(bytesOf('4Gi'), 4 * math.pow(1024, 3));
      expect(bytesOf('1e3 KB'), 1e6);
      expect(bytesOf('1.5e9'), 1.5e9);
      expect(bytesOf('1 KIB'), 1024);
      expect(bytesOf('1 EB'), 1e18);
      expect(bytesOf('1 TB', ByteStandard.jedec), math.pow(1024, 4));
    });

    test('malformed numbers are rejected', () {
      for (final s in ['1.2.3 GB', '. GB', '1 2 3 MB', '', 'GB', '1 XB']) {
        expect(ByteConverter.tryParse(s).isSuccess, isFalse, reason: s);
        expect(BigByteConverter.tryParse(s).isSuccess, isFalse, reason: s);
        expect(() => ByteConverter.parse(s), throwsFormatException, reason: s);
      }
    });

    test('BigByteConverter is exact for fractions of large units', () {
      expect(bigOf('1.000000000000000000000001 YB'),
          BigInt.parse('1000000000000000000000001'));
      expect(bigOf('123456789012345678901234567890'),
          BigInt.parse('123456789012345678901234567890'));
      expect(bigOf('1 YB'), BigInt.from(10).pow(24));
      expect(BigByteConverter.tryParse('1e999999 GB').isSuccess, isFalse);
    });

    test('rates', () {
      expect(DataRate.parse('1,234,567 KB/s').bytesPerSecond, 1234567000);
      expect(DataRate.parse('10 MB per second').bytesPerSecond, 1e7);
      expect(DataRate.parse('10 Mb/sec').bitsPerSecond, 1e7);
      expect(DataRate.parse('1 KB / 1 s').bytesPerSecond, 1000);
      expect(() => DataRate.parse('-5 Mbps'), throwsFormatException);
      for (final standard in ByteStandard.values) {
        double rate(String s) =>
            DataRate.parse(s, standard: standard).bitsPerSecond;
        for (final unit in ['Kb', 'Mb', 'MiB', 'Gbit']) {
          expect(rate('60 $unit/min'), closeTo(rate('1 $unit/s'), 1e-3),
              reason: '$standard $unit');
        }
      }
    });

    test('BigByteConverter tells bits from bytes', () {
      expect(bigOf('8 b'), BigInt.one);
      expect(bigOf('8 B'), BigInt.from(8));
    });
  });

  group('parseLocalized', () {
    double? local(String s, [String? locale]) =>
        parseLocalized(s, locale: locale).value?.bytes;

    test('reads local separators and units', () {
      expect(local('1,5 Go', 'fr'), 1.5e9);
      expect(local('1,5 gigaoctets', 'fr-FR'), 1.5e9);
      expect(local('2 Kio', 'fr'), 2048);
      expect(local('1.234 MB', 'de'), 1.234e9);
      expect(local('1.234.567 B', 'de'), 1234567);
      expect(local('1.234,5 KB', 'de'), 1234500);
      expect(local('1,5 ГБ', 'ru'), 1.5e9);
      expect(local('8 Мбит', 'ru'), 1e6);
      expect(local('1.5 GB', 'en'), 1.5e9);
      expect(local('8 Mb', 'en'), 1e6);
    });

    test('fails instead of guessing or throwing', () {
      for (final s in ['5 foo', '-5 MB', 'abc', '']) {
        expect(parseLocalized(s).isSuccess, isFalse, reason: s);
      }
    });
  });

  group('formatting', () {
    String auto(double b, {int? min, int? max, String? locale}) =>
        ByteConverter(b).display.auto(
            minimumFractionDigits: min,
            maximumFractionDigits: max,
            locale: locale);

    test('fraction digits', () {
      expect(auto(1550, max: 2), '1.55 KB');
      expect(auto(1500, min: 0, max: 2), '1.5 KB');
      expect(auto(1000, min: 0, max: 2), '1 KB');
      expect(auto(1234, min: 1, max: 3), '1.234 KB');
      expect(auto(1005), '1.01 KB');
      expect(ByteConverter(1234).display.auto(precision: 25), '1.234 KB');
      expect(ByteConverter(1234).display.auto(precision: -1), '1 KB');
    });

    test('every formatter moves up a unit instead of printing 1000', () {
      final d = ByteConverter(999999).display;
      expect(d.auto(), '1 MB');
      expect(d.gnu(), '1M');
      expect(d.fractional(), '1 MB');
      expect(d.fullWords(), '1 Megabyte');
      expect(d.fuzzy(), 'exactly 1 MB');
      expect(ByteConverter(999999).output.asTuple, (1.0, 'MB'));
      expect(
          ByteConverter(999999).accessibility.screenReader(), 'one megabyte');
      expect(fastHumanizeSiBytes(999999), '1 MB');
      expect(fastHumanizeSiRateBytesPerSecond(999999), '1 MB/s');
    });

    test('units above PB', () {
      final size = ByteConverter(2.5e18);
      expect(size.display.gnu(), '2.5E');
      expect(size.display.fullWords(), '2.5 Exabytes');
      expect(size.output.asTuple, (2.5, 'EB'));
      expect(size.output.largestWholeNumber(), (value: 2, symbol: 'EB'));
      expect(size.accessibility.screenReader(), 'two point five exabytes');
    });

    test('scientific and exponent at powers of ten', () {
      for (final e in [3, 6, 9, 12, 15]) {
        final size = ByteConverter(double.parse('1e$e'));
        expect(size.display.scientific(ascii: true), '1.00e$e B');
        expect(size.output.exponent, e);
      }
      expect(ByteConverter(999999).display.scientific(ascii: true), '1.00e6 B');
    });

    test('built-in locales', () {
      expect(auto(1500, locale: 'de'), '1,5 KB');
      String bytes(String locale) =>
          ByteConverter(1234567).display.auto(forceUnit: 'B', locale: locale);
      expect(bytes('de_DE'), '1.234.567 B');
      expect(bytes('en-IN'), '12,34,567 B');
      expect(bytes('en'), '1,234,567 B');
      expect(ByteConverter(1234567).display.withCommas(locale: 'de'),
          '1.234.567 bytes');
    });

    test('symbols and zeroValue', () {
      const options = ByteFormatOptions(
          useBytes: true, symbols: {'MB': 'Mo'}, zeroValue: 'Empty');
      expect(ByteConverter(1.5e6).display.format(options), '1.5 Mo');
      expect(ByteConverter(0).display.format(options), 'Empty');
      expect(const DataRate.bitsPerSecond(0).toHumanReadableAutoWith(options),
          'Empty');
    });

    test('unknown forced units are refused, known ones honour JEDEC', () {
      final size = ByteConverter(math.pow(1024, 5).toDouble());
      expect(size.display.auto(standard: ByteStandard.jedec, forceUnit: 'PB'),
          '1 PB');
      expect(() => size.display.auto(forceUnit: 'XB'), throwsArgumentError);
    });

    test('compound sizes', () {
      String c(double b, CompoundFormatOptions o) =>
          ByteConverter(b).display.compound(options: o);
      const jedec =
          CompoundFormatOptions(standard: ByteStandard.jedec, maxParts: 3);
      expect(c(math.pow(1024, 5).toDouble(), jedec), '1 PB');
      const si = CompoundFormatOptions(standard: ByteStandard.si, maxParts: 9);
      expect(c(1002003, si), '1 MB 2 KB 3 B');
      expect(c(1e6, si), '1 MB');
      expect(
          BigByteConverter(BigInt.parse('1000000000000000000000001'))
              .toHumanReadableCompound(options: si),
          '1 YB 1 B');
    });

    test('BigByteConverter above 64 bits', () {
      final big = BigByteConverter(BigInt.from(10).pow(20));
      expect(big.toHumanReadable(BigSizeUnit.B), '100000000000000000000 B');
      expect(
          big.toHumanReadableAuto(forceUnit: 'B'), '100000000000000000000 B');
      expect(big.output.asBigInt, BigInt.from(10).pow(20));
      expect(big.toString(), '100 EB');
      expect(BigByteConverter(BigInt.from(999999)).toString(), '1 MB');
      expect(
          BigByteConverter(BigInt.from(10).pow(18) - BigInt.one)
              .largestWholeNumber(),
          (value: 999, symbol: 'PB'));
    });

    test('largest double does not throw', () {
      expect(ByteConverter(double.maxFinite).toString(), endsWith(' QB'));
    });
  });

  group('values', () {
    test('equality and arithmetic use the exact byte count', () {
      expect(ByteConverter(0.1) == ByteConverter(0.12), isFalse);
      expect(ByteConverter(0.01) + ByteConverter(0.01), ByteConverter(0.02));
      expect(ByteConverter(1100.0000000000002).bits, 8800);
      expect({ByteConverter(5), ByteConverter(5)}, hasLength(1));
    });

    test('BigByteConverter.fromJson accepts numbers', () {
      for (final v in [5, '5', 5.0]) {
        expect(BigByteConverter.fromJson({'bytes': v}).bytes, BigInt.from(5));
      }
      expect(() => BigByteConverter.fromJson({'bytes': 1.5}),
          throwsFormatException);
    });

    test('Big alignment slack is the real gap', () {
      final profile = StorageProfile(alignments: const [
        StorageAlignment(name: 'b', blockSizeBytes: 4096)
      ]);
      expect(BigByteConverter(BigInt.from(100)).alignmentSlack(profile).bytes,
          BigInt.from(3996));
    });
  });

  group('bit operations beyond 32 bits (also on the web)', () {
    final eightGiB = ByteConverter(8.0 * math.pow(1024, 3)).bitOps;

    test('queries', () {
      expect(eightGiB.isPowerOfTwo, isTrue);
      expect(eightGiB.popCount, 1);
      expect(eightGiB.trailingZeroBits, 36);
      expect(eightGiB.leadingZeroBits, 27);
      expect(eightGiB.bitLength, 37);
      expect(eightGiB.testBit(36), isTrue);
      expect(eightGiB.testBit(35), isFalse);
      expect(ByteConverter.withBits(1).bitOps.leadingZeroBits, 63);
      expect(ByteConverter.withBits(0).bitOps.leadingZeroBits, 64);
    });

    test('changes', () {
      const twoTo40 = 1099511627776;
      final zero = ByteConverter(0).bitOps;
      expect(zero.setBit(40).bits, twoTo40);
      expect(zero.toggleBit(40).bits, twoTo40);
      expect(ByteConverter.withBits(twoTo40).bitOps.clearBit(40).bits, 0);
      expect(ByteConverter.withBits(1).bitOps.shiftLeft(40).bits, twoTo40);
      expect(ByteConverter.withBits(twoTo40).bitOps.shiftRight(40).bits, 1);
      expect(() => ByteConverter.withBits(1).bitOps.shiftLeft(64),
          throwsArgumentError);
    });

    test('powers of two and alignment', () {
      final nine = ByteConverter(9.0 * math.pow(1024, 3)).bitOps;
      expect(nine.nextPowerOfTwo.bytes, 16.0 * math.pow(1024, 3));
      expect(nine.prevPowerOfTwo.bytes, 8.0 * math.pow(1024, 3));
      expect(ByteConverter(4096.5).bitOps.alignTo(4096).bytes, 8192);
      expect(ByteConverter(1.5e12).bitOps.humanize(), '12.00 Tb');
    });
  });

  group('statistics', () {
    test('BigByteStats.percentile counts samples', () {
      expect(BigByteStats.percentile([1, 2, 3, 4, 100], 50), 3);
    });

    test('standard deviation holds at every scale', () {
      for (final unit in [1e3, 1e6, 1e9, 1e12]) {
        final a = BandwidthAccumulator()
          ..add(ByteConverter(2 * unit))
          ..add(ByteConverter(4 * unit))
          ..add(ByteConverter(6 * unit));
        expect(a.standardDeviation / unit, closeTo(2, 1e-9));
      }
    });

    test('mixing timed and untimed samples', () {
      final t = DateTime(2026);
      final a = BandwidthAccumulator()
        ..addAt(ByteConverter(100), t)
        ..addAt(ByteConverter(200), t.add(const Duration(seconds: 1)))
        ..add(ByteConverter(300));
      expect(a.averageRate!.bytesPerSecond, 200);
    });

    test('quantile estimates stay close on a large sample', () {
      final random = math.Random(7);
      final values = List.generate(20000, (_) => random.nextDouble() * 1e9);
      final digest = StreamingQuantiles.tDigest();
      final p2 = StreamingQuantiles([0.5, 0.95]);
      for (final v in values) {
        digest.add(v);
        p2.add(v);
      }
      for (final p in [50.0, 95.0]) {
        final exact = ByteStats.percentile(values, p);
        expect(digest.estimate(p), closeTo(exact, 1e7));
        expect(p2.estimate(p), closeTo(exact, 2e7));
      }
      expect(digest.estimate(100), values.reduce(math.max));
      expect(digest.estimate(0), values.reduce(math.min));
    });
  });

  group('transfers', () {
    test('a schedule is walked in order', () {
      final plan = ByteConverter(5e6)
          .estimateTransfer(DataRate.megaBytesPerSecond(1))
        ..addRateWindow(RateWindow(
            rate: DataRate.megaBytesPerSecond(1),
            duration: const Duration(seconds: 10)))
        ..addRateWindow(RateWindow(
            rate: DataRate.kiloBytesPerSecond(1),
            duration: const Duration(hours: 1)));
      expect(plan.estimatedTotalDuration, const Duration(seconds: 5));
    });

    test('long ETAs show days', () {
      final plan = ByteConverter(73.0 * 3600)
          .estimateTransfer(DataRate.bytesPerSecond(1));
      expect(plan.etaString(), '3d 1h');
    });

    test('BigDataRate keeps sub-second times', () {
      final rate = BigDataRate.bitsPerSecond(BigInt.from(8000));
      expect(rate.transferTimeForBytes(BigInt.from(1500)),
          const Duration(milliseconds: 1500));
    });
  });
}
