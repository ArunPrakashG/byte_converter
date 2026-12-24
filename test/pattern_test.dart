import 'package:byte_converter/byte_converter.dart';
import 'package:test/test.dart';

void main() {
  test('the mask of a pattern sets the decimals', () {
    final d = ByteConverter(1500000).display;
    expect(d.pattern('0.00 u'), '1.50 MB');
    expect(d.pattern('0.## u'), '1.5 MB');
    expect(d.pattern('0.0# u'), '1.5 MB');
    expect(d.pattern('0 u'), '2 MB');
    expect(d.pattern('is 0.0 U.'), 'is 1.5 megabytes.');
    expect(ByteConverter(1234567).display.pattern('0.0 u'), '1.2 MB');
    expect(ByteConverter(999999).display.pattern('0.0 u'), '1.0 MB');
  });

  test('options win over the mask, rates and big sizes follow it', () {
    expect(
      ByteConverter(1234567).display.pattern('0.0 u',
          options: const ByteFormatOptions(maximumFractionDigits: 3)),
      '1.235 MB',
    );
    expect(DataRate.megaBitsPerSecond(12.5).formatWith('0.00 u'), '12.50 Mb/s');
    expect(
      BigByteConverter.fromMegaBytes(BigInt.from(1500)).formatWith('0.00 u'),
      '1.50 GB',
    );
  });
}
