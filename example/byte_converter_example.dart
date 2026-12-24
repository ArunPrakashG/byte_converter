import 'package:byte_converter/byte_converter.dart';

void main() {
  // Sizes
  const limit = ByteSize.megabytes(25);
  final file = ByteSize(1536000);
  print(file.format()); // 1.54 MB
  print(file.format(standard: ByteStandard.iec)); // 1.46 MiB
  print(file.format(locale: 'de')); // 1,54 MB
  print(file < limit); // true
  print((limit - file).format()); // 23.46 MB
  print([3.mb, 700.kb, 1.2.gb].total.format()); // 1.2 GB

  // Parsing
  print(ByteSize.parse('1.5 GB').inBytes); // 1500000000
  print(ByteSize.parse('2 GiB + 512 MiB').format()); // 2.68 GB
  print(ByteSize.tryParse('five')); // null
  print(ByteConverter.tryParse('12 zorks').error?.message);
  // Unknown unit: zorks

  // Speeds and transfer times
  final line = DataRate.parse('100 Mbps');
  print(line.toHumanReadableAuto(useBytes: true)); // 12.5 MB/s
  print(1.5.gb.timeAt(line)); // 0:02:00.000000

  final plan = TransferPlan(
    totalBytes: 1.gb.toConverter(),
    rate: DataRate.megaBytesPerSecond(10),
    transferredBytes: 400.mb.toConverter(),
  );
  print('${plan.percentComplete}%, ${plan.etaString()} left');
  // 40.0%, 1m 0s left

  // Other styles, on ByteConverter
  final display = 1536.mb.toConverter().display;
  print(display.fuzzy()); // about 1.54 GB
  print(display.gnu()); // 1.5G
  print(display.withCommas()); // 1,536,000,000 bytes

  // Sizes past 8 EiB
  final data = BigByteConverter.fromExaBytes(BigInt.from(175000));
  print(data.toHumanReadableAuto()); // 175 ZB
}
