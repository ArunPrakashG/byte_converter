import 'dart:convert';
import 'dart:math';

import 'package:byte_converter/byte_converter.dart';
import 'package:test/test.dart';

const _onWeb = identical(1, 1.0);

void main() {
  test('is an int at run time and a separate type at compile time', () {
    const limit = ByteSize.mebibytes(10);
    expect(limit.inBytes, 10485760);
    expect(jsonEncode({'limit': limit}), '{"limit":10485760}');
    final sizes = [3.kb, 1.kib, 2.b(), 1.mb]..sort();
    expect(sizes.map((s) => s.inBytes), [2, 1024, 3000, 1000000]);
    expect({1.kib: 'a'}[const ByteSize(1024)], 'a');
  });

  test('num extensions are exact for whole numbers and round fractions', () {
    expect(10.mb.inBytes, 10000000);
    expect(1.5.gib.inBytes, 1610612736);
    expect(1.005.kb.inBytes, 1005);
    expect(9.007199254740991.pb.inBytes, 9007199254740991);
    expect(() => 1e10.pb, throwsRangeError);
    expect(() => 10000.pb, throwsRangeError);
    expect(() => double.nan.kb, throwsRangeError);
  });

  test('arithmetic, including below zero', () {
    final diff = 1.mb - 3.mb;
    expect(diff.format(), '-2 MB');
    expect(diff.isNegative, isTrue);
    expect(diff.abs(), 2.mb);
    expect(-diff, 2.mb);
    expect(3.mb * 2, 6.mb);
    expect(3.mb * 0.5, const ByteSize(1500000));
    expect(1.kb / 3, const ByteSize(333));
    expect(1.kb ~/ 3, const ByteSize(333));
    expect(10.kb % 4.kb, 2.kb);
    expect(5.mb.clamp(1.mb, 2.mb), 2.mb);
    expect([1.mb, 500.kb].total, const ByteSize(1500000));
    expect(<ByteSize>[].total, ByteSize.zero);
    expect(1.mb.percentOf(4.mb), 25);
    expect(1.mb.percentOf(ByteSize.zero), 0);
    expect(10.mb.chunks(4.mb), 3);
    expect(8.mb.chunks(4.mb), 2);
    expect(() => 1.mb.chunks(ByteSize.zero), throwsArgumentError);
    expect(() => 1.mb / 0, throwsRangeError);
  });

  test('speed and time', () {
    expect(50.mb.per(const Duration(seconds: 4)).toHumanReadableAuto(),
        '100 Mb/s');
    expect(
        100.mb.timeAt(DataRate.parse('100 Mbps')), const Duration(seconds: 8));
    expect(() => 1.mb.per(Duration.zero), throwsArgumentError);
    expect(() => 1.mb.timeAt(const DataRate.bitsPerSecond(0)),
        throwsArgumentError);
  });

  test('format', () {
    expect(const ByteSize(1536000).format(), '1.54 MB');
    expect(const ByteSize(1536).format(standard: ByteStandard.iec), '1.5 KiB');
    expect(const ByteSize(999999).format(), '1 MB');
    expect(const ByteSize(1005).format(), '1.01 KB');
    expect(const ByteSize(1005).format(precision: 3), '1.005 KB');
    expect(const ByteSize(-1500).format(locale: 'de'), '-1,5 KB');
    expect(
        1234567
            .b()
            .formatWith(const ByteFormatOptions(forceUnit: 'B', locale: 'en')),
        '1,234,567 B');
  });

  test('format agrees with the general formatter', () {
    final random = Random(4);
    for (var i = 0; i < 20000; i++) {
      final bits = 1 + random.nextInt(52);
      var n = (random.nextDouble() * pow(2, bits)).floor();
      if (i.isEven) n = (n ~/ 500) * 5; // more exact halves
      if (i % 3 == 0) n = -n;
      final size = ByteSize(n);
      for (final standard in ByteStandard.values) {
        for (var precision = 0; precision <= 4; precision++) {
          expect(
            size.format(standard: standard, precision: precision),
            size.formatWith(
                ByteFormatOptions(standard: standard, precision: precision)),
            reason: '$n $standard $precision',
          );
        }
      }
    }
  });

  test('parse', () {
    expect(ByteSize.parse('1.5 GB').inBytes, 1500000000);
    expect(ByteSize.parse('10M', standard: ByteStandard.iec), 10.mib);
    expect(ByteSize.parse('-1.5 KB').inBytes, -1500);
    expect(ByteSize.parse('1 GB + 512 MB').inBytes, 1512000000);
    expect(ByteSize.parse('12 b').inBytes, 2);
    expect(ByteSize.parse('1234').inBytes, 1234);
    expect(() => ByteSize.parse('5 foo'), throwsFormatException);
    expect(() => ByteSize.parse(''), throwsFormatException);
    expect(() => ByteSize.parse('1 YB'), throwsFormatException);
    expect(() => ByteSize.parse('9 EB * 5'), throwsFormatException);
    for (final bad in [
      '',
      'x',
      '5 foo',
      '1 YB',
      '1e99999 B',
      '1 +',
      '9 EB * 5'
    ]) {
      expect(ByteSize.tryParse(bad), isNull, reason: bad);
    }
  });

  test('parse keeps every byte up to the limit of int', () {
    expect(ByteSize.parse('9007199254740993 B').inBytes.toString(),
        '9007199254740993');
    expect(ByteSize.parse('8.000000000000000001 EB').inBytes.toString(),
        '8000000000000000001');
    expect(ByteSize.tryParse('8 EiB'), isNull);
    expect(
        ByteSize.parse('8191 PiB').format(standard: ByteStandard.iec), '8 EiB');
  }, skip: _onWeb ? 'web integers are exact up to 2^53' : false);

  test('converts to and from the other types', () {
    expect(1.5.mb.toConverter().display.fuzzy(), 'about 1.5 MB');
    expect(ByteConverter(1.6).toByteSize().inBytes, 2);
    expect(1.gb.toBig().toByteSize(), 1.gb);
    expect(() => BigByteConverter.fromYottaBytes(BigInt.one).toByteSize(),
        throwsRangeError);
    expect(() => (-1).kb.toConverter(), throwsArgumentError);
  });

  test('options leave sizes in bytes and rates in bits', () {
    const options = ByteFormatOptions(precision: 1);
    expect(ByteConverter(1500000).display.format(options), '1.5 MB');
    expect(
        BigByteConverter(BigInt.from(1500000)).toHumanReadableAutoWith(options),
        '1.5 MB');
    expect(DataRate.megaBitsPerSecond(1.5).toHumanReadableAutoWith(options),
        '1.5 Mb/s');
  });
}

extension on int {
  ByteSize b() => ByteSize(this);
}
