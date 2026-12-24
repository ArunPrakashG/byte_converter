import '_parsing.dart';
import 'byte_converter_base.dart';
import 'byte_enums.dart';
import 'compound_format.dart';
// ignore_for_file: non_constant_identifier_names, avoid_equals_and_hash_code_on_mutable_classes, prefer_constructors_over_static_methods
import 'format_options.dart';
import 'number_text.dart';
import 'parse_result.dart';
import 'storage_profile.dart';

/// High-performance byte unit converter using BigInt for arbitrary precision.
///
/// Suitable for extremely large sizes without precision loss. Mirrors most of
/// [ByteConverter]'s surface with BigInt-backed storage and exact arithmetic.
class BigByteConverter implements Comparable<BigByteConverter> {
  /// Creates a converter from a [bytes] BigInt value.
  BigByteConverter(BigInt bytes) : this._(bytes, bytes * BigInt.from(8));

  // Private constructor
  BigByteConverter._(this._bytes, this._bits) {
    if (_bytes.isNegative) throw ArgumentError('Bytes cannot be negative');
  }

  /// Creates a converter from [bits] (BigInt).
  factory BigByteConverter.withBits(BigInt bits) {
    if (bits.isNegative) throw ArgumentError('Bits cannot be negative');
    return BigByteConverter._(bits ~/ BigInt.from(8), bits);
  }

  // Named constructors for decimal units
  /// Creates from kilobytes (SI, 1000^1) as BigInt.
  BigByteConverter.fromKiloBytes(BigInt value) : this(value * _KB);

  /// Creates from megabytes (SI, 1000^2) as BigInt.
  BigByteConverter.fromMegaBytes(BigInt value) : this(value * _MB);

  /// Creates from gigabytes (SI, 1000^3) as BigInt.
  BigByteConverter.fromGigaBytes(BigInt value) : this(value * _GB);

  /// Creates from terabytes (SI, 1000^4) as BigInt.
  BigByteConverter.fromTeraBytes(BigInt value) : this(value * _TB);

  /// Creates from petabytes (SI, 1000^5) as BigInt.
  BigByteConverter.fromPetaBytes(BigInt value) : this(value * _PB);

  /// Creates from exabytes (SI, 1000^6) as BigInt.
  BigByteConverter.fromExaBytes(BigInt value) : this(value * _EB);

  /// Creates from zettabytes (SI, 1000^7) as BigInt.
  BigByteConverter.fromZettaBytes(BigInt value) : this(value * _ZB);

  /// Creates from yottabytes (SI, 1000^8) as BigInt.
  BigByteConverter.fromYottaBytes(BigInt value) : this(value * _YB);

  // Named constructors for binary units
  /// Creates from kibibytes (IEC, 1024^1) as BigInt.
  BigByteConverter.fromKibiBytes(BigInt value) : this(value * _KIB);

  /// Creates from mebibytes (IEC, 1024^2) as BigInt.
  BigByteConverter.fromMebiBytes(BigInt value) : this(value * _MIB);

  /// Creates from gibibytes (IEC, 1024^3) as BigInt.
  BigByteConverter.fromGibiBytes(BigInt value) : this(value * _GIB);

  /// Creates from tebibytes (IEC, 1024^4) as BigInt.
  BigByteConverter.fromTebiBytes(BigInt value) : this(value * _TIB);

  /// Creates from pebibytes (IEC, 1024^5) as BigInt.
  BigByteConverter.fromPebiBytes(BigInt value) : this(value * _PIB);

  /// Creates from exbibytes (IEC, 1024^6) as BigInt.
  BigByteConverter.fromExbiBytes(BigInt value) : this(value * _EIB);

  /// Creates from zebibytes (IEC, 1024^7) as BigInt.
  BigByteConverter.fromZebiBytes(BigInt value) : this(value * _ZIB);

  /// Creates from yobibytes (IEC, 1024^8) as BigInt.
  BigByteConverter.fromYobiBytes(BigInt value) : this(value * _YIB);

  // Factory constructor for JSON deserialization
  /// Reconstructs a [BigByteConverter] from a JSON map produced by [toJson].
  /// `bytes` may be a string or a whole JSON number.
  ///
  /// Throws [FormatException] if `bytes` is not a whole number.
  factory BigByteConverter.fromJson(Map<String, dynamic> json) {
    final raw = json['bytes'];
    final value = switch (raw) {
      String s => BigInt.tryParse(s),
      int n => BigInt.from(n),
      double d when d.isFinite && d == d.truncateToDouble() => BigInt.from(d),
      _ => null,
    };
    if (value == null) {
      throw FormatException('Expected a whole "bytes" value, got: $raw');
    }
    return BigByteConverter(value);
  }

  // Factory constructor from regular ByteConverter
  /// Creates a [BigByteConverter] from a regular [ByteConverter]. A fraction of
  /// a byte is dropped.
  factory BigByteConverter.fromByteConverter(ByteConverter converter) {
    return BigByteConverter(BigInt.from(converter.bytes.truncateToDouble()));
  }

  // Unit conversion constants (using BigInt)
  static final _KB = BigInt.from(1000);
  static final _MB = _KB * BigInt.from(1000);
  static final _GB = _MB * BigInt.from(1000);
  static final _TB = _GB * BigInt.from(1000);
  static final _PB = _TB * BigInt.from(1000);
  static final _EB = _PB * BigInt.from(1000);
  static final _ZB = _EB * BigInt.from(1000);
  static final _YB = _ZB * BigInt.from(1000);
  static final _RB = _YB * BigInt.from(1000); // Ronnabyte 10^27
  static final _QB = _RB * BigInt.from(1000); // Quettabyte 10^30

  static final _KIB = BigInt.from(1024);
  static final _MIB = _KIB * BigInt.from(1024);
  static final _GIB = _MIB * BigInt.from(1024);
  static final _TIB = _GIB * BigInt.from(1024);
  static final _PIB = _TIB * BigInt.from(1024);
  static final _EIB = _PIB * BigInt.from(1024);
  static final _ZIB = _EIB * BigInt.from(1024);
  static final _YIB = _ZIB * BigInt.from(1024);

  // Storage constants
  static final _SECTOR_SIZE = BigInt.from(512); // Traditional sector size
  static final _BLOCK_SIZE = BigInt.from(4096); // Common filesystem block
  static final _PAGE_SIZE = BigInt.from(4096); // Memory page size
  static final _WORD_SIZE = BigInt.from(8); // 64-bit word

  // Core data
  final BigInt _bytes;
  final BigInt _bits;

  // Storage units
  /// Number of sectors (512 B) rounding up.
  BigInt get sectors => (_bytes + _SECTOR_SIZE - BigInt.one) ~/ _SECTOR_SIZE;

  /// Number of blocks (4096 B) rounding up.
  BigInt get blocks => (_bytes + _BLOCK_SIZE - BigInt.one) ~/ _BLOCK_SIZE;

  /// Number of pages (4096 B) rounding up.
  BigInt get pages => (_bytes + _PAGE_SIZE - BigInt.one) ~/ _PAGE_SIZE;

  /// Number of 64-bit words (8 B) rounding up.
  BigInt get words => (_bytes + _WORD_SIZE - BigInt.one) ~/ _WORD_SIZE;

  // Network rates - return double for practical use
  /// Bits per second when interpreting this value as a per-second payload.
  BigInt get bitsPerSecond => _bits;

  /// Kilobits per second (SI).
  double get kiloBitsPerSecond => _bits.toDouble() / 1000;

  /// Megabits per second (SI).
  double get megaBitsPerSecond => kiloBitsPerSecond / 1000;

  /// Gigabits per second (SI).
  double get gigaBitsPerSecond => megaBitsPerSecond / 1000;

  // Time-based methods
  /// Estimated duration to transfer this payload at [bitsPerSecond].
  Duration transferTimeAt(double bitsPerSecond) => Duration(
        microseconds: (_bits.toDouble() / bitsPerSecond * 1000000).ceil(),
      );

  /// Estimated duration to download this payload at [bytesPerSecond].
  Duration downloadTimeAt(double bytesPerSecond) => Duration(
        microseconds: (_bytes.toDouble() / bytesPerSecond * 1000000).ceil(),
      );

  // Convenience getters
  /// True if [_bytes] is aligned to a 512-byte sector.
  bool get isWholeSector => _bytes % _SECTOR_SIZE == BigInt.zero;

  /// True if [_bytes] is aligned to a 4 KiB block.
  bool get isWholeBlock => _bytes % _BLOCK_SIZE == BigInt.zero;

  /// True if [_bytes] is aligned to a 4 KiB page.
  bool get isWholePage => _bytes % _PAGE_SIZE == BigInt.zero;

  /// True if [_bytes] is a multiple of an 8-byte word.
  bool get isWholeWord => _bytes % _WORD_SIZE == BigInt.zero;

  // Unit getters - return double for practical calculations
  /// Exact bytes as BigInt.
  BigInt get asBytes => _bytes;

  /// Exact bits as BigInt.
  BigInt get bits => _bits;

  /// Exact bytes as BigInt (alias of [asBytes]).
  BigInt get bytes => _bytes;

  // Decimal unit getters
  /// Decimal kilobytes (1000^1).
  double get kiloBytes => _bytes.toDouble() / _KB.toDouble();

  /// Decimal megabytes (1000^2).
  double get megaBytes => _bytes.toDouble() / _MB.toDouble();

  /// Decimal gigabytes (1000^3).
  double get gigaBytes => _bytes.toDouble() / _GB.toDouble();

  /// Decimal terabytes (1000^4).
  double get teraBytes => _bytes.toDouble() / _TB.toDouble();

  /// Decimal petabytes (1000^5).
  double get petaBytes => _bytes.toDouble() / _PB.toDouble();

  /// Decimal exabytes (1000^6).
  double get exaBytes => _bytes.toDouble() / _EB.toDouble();

  /// Decimal zettabytes (1000^7).
  double get zettaBytes => _bytes.toDouble() / _ZB.toDouble();

  /// Decimal yottabytes (1000^8).
  double get yottaBytes => _bytes.toDouble() / _YB.toDouble();

  /// Decimal ronnabytes (1000^9).
  double get ronnaBytes => _bytes.toDouble() / _RB.toDouble();

  /// Decimal quettabytes (1000^10).
  double get quettaBytes => _bytes.toDouble() / _QB.toDouble();

  // Binary unit getters
  /// Binary kibibytes (1024^1).
  double get kibiBytes => _bytes.toDouble() / _KIB.toDouble();

  /// Binary mebibytes (1024^2).
  double get mebiBytes => _bytes.toDouble() / _MIB.toDouble();

  /// Binary gibibytes (1024^3).
  double get gibiBytes => _bytes.toDouble() / _GIB.toDouble();

  /// Binary tebibytes (1024^4).
  double get tebiBytes => _bytes.toDouble() / _TIB.toDouble();

  /// Binary pebibytes (1024^5).
  double get pebiBytes => _bytes.toDouble() / _PIB.toDouble();

  /// Binary exbibytes (1024^6).
  double get exbiBytes => _bytes.toDouble() / _EIB.toDouble();

  /// Binary zebibytes (1024^7).
  double get zebiBytes => _bytes.toDouble() / _ZIB.toDouble();

  /// Binary yobibytes (1024^8).
  double get yobiBytes => _bytes.toDouble() / _YIB.toDouble();

  // Exact BigInt unit getters for precise calculations
  /// Truncated decimal kilobytes (1000^1).
  BigInt get kiloBytesExact => _bytes ~/ _KB;

  /// Truncated decimal megabytes (1000^2).
  BigInt get megaBytesExact => _bytes ~/ _MB;

  /// Truncated decimal gigabytes (1000^3).
  BigInt get gigaBytesExact => _bytes ~/ _GB;

  /// Truncated decimal terabytes (1000^4).
  BigInt get teraBytesExact => _bytes ~/ _TB;

  /// Truncated decimal petabytes (1000^5).
  BigInt get petaBytesExact => _bytes ~/ _PB;

  /// Truncated decimal exabytes (1000^6).
  BigInt get exaBytesExact => _bytes ~/ _EB;

  /// Truncated decimal zettabytes (1000^7).
  BigInt get zettaBytesExact => _bytes ~/ _ZB;

  /// Truncated decimal yottabytes (1000^8).
  BigInt get yottaBytesExact => _bytes ~/ _YB;

  /// Truncated decimal ronnabytes (1000^9).
  BigInt get ronnaBytesExact => _bytes ~/ _RB;

  /// Truncated decimal quettabytes (1000^10).
  BigInt get quettaBytesExact => _bytes ~/ _QB;

  /// Truncated binary kibibytes (1024^1).
  BigInt get kibiBytesExact => _bytes ~/ _KIB;

  /// Truncated binary mebibytes (1024^2).
  BigInt get mebiBytesExact => _bytes ~/ _MIB;

  /// Truncated binary gibibytes (1024^3).
  BigInt get gibiBytesExact => _bytes ~/ _GIB;

  /// Truncated binary tebibytes (1024^4).
  BigInt get tebiBytesExact => _bytes ~/ _TIB;

  /// Truncated binary pebibytes (1024^5).
  BigInt get pebiBytesExact => _bytes ~/ _PIB;

  /// Truncated binary exbibytes (1024^6).
  BigInt get exbiBytesExact => _bytes ~/ _EIB;

  /// Truncated binary zebibytes (1024^7).
  BigInt get zebiBytesExact => _bytes ~/ _ZIB;

  /// Truncated binary yobibytes (1024^8).
  BigInt get yobiBytesExact => _bytes ~/ _YIB;

  // Math operations
  /// Adds two byte magnitudes.
  BigByteConverter operator +(BigByteConverter other) {
    return BigByteConverter._(
      _bytes + other._bytes,
      _bits + other._bits,
    );
  }

  /// Subtracts [other] from this magnitude.
  BigByteConverter operator -(BigByteConverter other) {
    return BigByteConverter._(
      _bytes - other._bytes,
      _bits - other._bits,
    );
  }

  /// Multiplies this magnitude by an integer [factor].
  BigByteConverter operator *(BigInt factor) =>
      BigByteConverter(_bytes * factor);

  /// Truncating division by [divisor].
  BigByteConverter operator ~/(BigInt divisor) =>
      BigByteConverter(_bytes ~/ divisor);

  // Comparison operators
  /// True when this value is greater than [other].
  bool operator >(BigByteConverter other) => _bits > other._bits;

  /// True when this value is less than [other].
  bool operator <(BigByteConverter other) => _bits < other._bits;

  /// True when this value is less than or equal to [other].
  bool operator <=(BigByteConverter other) => _bits <= other._bits;

  /// True when this value is greater than or equal to [other].
  bool operator >=(BigByteConverter other) => _bits >= other._bits;

  // Rounding methods
  /// Rounds up to the next sector boundary (512 bytes).
  BigByteConverter roundToSector() => BigByteConverter(sectors * _SECTOR_SIZE);

  /// Rounds up to the next filesystem block (4 KiB).
  BigByteConverter roundToBlock() => BigByteConverter(blocks * _BLOCK_SIZE);

  /// Rounds up to the next memory page (4 KiB).
  BigByteConverter roundToPage() => BigByteConverter(pages * _PAGE_SIZE);

  /// Rounds up to the next 64-bit word.
  BigByteConverter roundToWord() => BigByteConverter(words * _WORD_SIZE);

  /// Rounds according to a [StorageProfile] (block size and rounding mode).
  BigByteConverter roundToProfile(
    StorageProfile profile, {
    String? alignment,
    RoundingMode? rounding,
  }) {
    final resolved = profile.resolve(alignment);
    final blockSize = BigInt.from(resolved.blockSizeBytes);
    final mode = profile.roundingFor(
      alignment: alignment,
      override: rounding,
    );
    final remainder = _bytes % blockSize;
    if (remainder == BigInt.zero) {
      return BigByteConverter(_bytes);
    }
    final quotient = _bytes ~/ blockSize;
    final floorAligned = BigByteConverter(blockSize * quotient);
    switch (mode) {
      case RoundingMode.floor:
        return floorAligned;
      case RoundingMode.ceil:
        return BigByteConverter(blockSize * (quotient + BigInt.one));
      case RoundingMode.round:
        final half = blockSize >> 1;
        final shouldRoundUp = remainder >= half;
        return shouldRoundUp
            ? BigByteConverter(blockSize * (quotient + BigInt.one))
            : floorAligned;
    }
  }

  /// Returns the unused bytes left after aligning this value to [profile].
  BigByteConverter alignmentSlack(
    StorageProfile profile, {
    String? alignment,
    RoundingMode? rounding,
  }) {
    final aligned = roundToProfile(
      profile,
      alignment: alignment,
      rounding: rounding,
    );
    final diff = aligned._bytes - _bytes;
    return BigByteConverter(diff.isNegative ? BigInt.zero : diff);
  }

  /// Whether this value is already aligned to the specified [profile] bucket.
  bool isAligned(
    StorageProfile profile, {
    String? alignment,
  }) {
    final blockSize = BigInt.from(profile.blockSizeBytes(alignment));
    if (blockSize == BigInt.zero) return false;
    return _bytes % blockSize == BigInt.zero;
  }

  @override
  int compareTo(BigByteConverter other) => _bits.compareTo(other._bits);

  // String formatting
  /// Formats this value using an explicit [unit] and [precision].
  String toHumanReadable(BigSizeUnit unit, {int precision = 2}) {
    final text = precision < 0
        ? _convertToUnit(unit).toString()
        : exactQuotientText(
            _bytes, _KB.pow(BigSizeUnit.B.index - unit.index), precision);
    return '$text ${unit.name}';
  }

  /// Formats this value by automatically selecting the best unit according to
  /// the provided options. Supports SI/IEC/JEDEC and bits.
  String toHumanReadableAuto({
    ByteStandard standard = ByteStandard.si,
    bool useBits = false,
    int precision = 2,
    bool showSpace = true,
    bool nonBreakingSpace = false,
    bool fullForm = false,
    Map<String, String>? fullForms,
    String? separator,
    String? spacer,
    int? minimumFractionDigits,
    int? maximumFractionDigits,
    bool truncate = false,
    bool signed = false,
    String? forceUnit,
    String? locale,
    bool useGrouping = true,
    SiKSymbolCase siKSymbolCase = SiKSymbolCase.upperK,
    int? fixedWidth,
    bool includeSignInWidth = false,
    Map<String, String>? symbols,
    String? zeroValue,
  }) {
    final res = humanize(
      _bytes.toDouble(),
      HumanizeOptions(
        standard: standard,
        useBits: useBits,
        precision: precision,
        showSpace: showSpace,
        nonBreakingSpace: nonBreakingSpace,
        fullForm: fullForm,
        fullForms: fullForms,
        separator: separator,
        spacer: spacer,
        minimumFractionDigits: minimumFractionDigits,
        maximumFractionDigits: maximumFractionDigits,
        truncate: truncate,
        signed: signed,
        forceUnit: forceUnit,
        locale: locale,
        useGrouping: useGrouping,
        siKSymbolCase: siKSymbolCase,
        fixedWidth: fixedWidth,
        includeSignInWidth: includeSignInWidth,
        symbols: symbols,
        zeroValue: zeroValue,
      ),
    );
    return res.text;
  }

  /// Convenience overload using ByteFormatOptions.
  String toHumanReadableAutoWith(ByteFormatOptions options) =>
      toHumanReadableAuto(
        standard: options.standard,
        useBits: !(options.useBytes ?? true),
        precision: options.precision,
        showSpace: options.showSpace,
        nonBreakingSpace: options.nonBreakingSpace,
        fullForm: options.fullForm,
        fullForms: options.fullForms,
        separator: options.separator,
        spacer: options.spacer,
        minimumFractionDigits: options.minimumFractionDigits,
        maximumFractionDigits: options.maximumFractionDigits,
        truncate: options.truncate,
        signed: options.signed,
        forceUnit: options.forceUnit,
        locale: options.locale,
        useGrouping: options.useGrouping,
        siKSymbolCase: options.siKSymbolCase,
        fixedWidth: options.fixedWidth,
        includeSignInWidth: options.includeSignInWidth,
        symbols: options.symbols,
        zeroValue: options.zeroValue,
      );

  /// Compound mixed-unit formatting for Big values.
  String toHumanReadableCompound(
      {CompoundFormatOptions options = const CompoundFormatOptions()}) {
    return formatCompoundExact(options.useBits ? _bits : _bytes, options);
  }

  double _convertToUnit(BigSizeUnit unit) => switch (unit) {
        BigSizeUnit.QB => quettaBytes,
        BigSizeUnit.RB => ronnaBytes,
        BigSizeUnit.YB => yottaBytes,
        BigSizeUnit.ZB => zettaBytes,
        BigSizeUnit.EB => exaBytes,
        BigSizeUnit.PB => petaBytes,
        BigSizeUnit.TB => teraBytes,
        BigSizeUnit.GB => gigaBytes,
        BigSizeUnit.MB => megaBytes,
        BigSizeUnit.KB => kiloBytes,
        BigSizeUnit.B => _bytes.toDouble(),
      };

  // Override Object methods
  @override
  String toString() {
    var power = 0;
    var base = BigInt.one;
    while (power < 10 && _bytes >= base * _KB) {
      base *= _KB;
      power++;
    }
    var text = exactQuotientText(_bytes, base, 2);
    if (text == '1000' && power < 10) {
      text = '1';
      power++;
    }
    return '$text ${BigSizeUnit.values[BigSizeUnit.B.index - power].name}';
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is BigByteConverter && _bits == other._bits;

  @override
  int get hashCode => _bits.hashCode;

  // JSON serialization
  /// Serializes this value to a JSON map containing the byte count as string.
  Map<String, dynamic> toJson() => {'bytes': _bytes.toString()};

  // Conversion to regular ByteConverter (may lose precision)
  /// Converts to a double-based [ByteConverter]. May lose precision for very large values.
  ByteConverter toByteConverter() {
    return ByteConverter(_bytes.toDouble());
  }

  /// Pattern-based formatter. See [ByteConverter.formatWith] for token set.
  String formatWith(String pattern,
          {ByteFormatOptions options = const ByteFormatOptions()}) =>
      formatPattern(_bytes.toDouble(), pattern, options);

  /// Convenience that returns full-word localized unit names.
  String toFullWords({ByteFormatOptions options = const ByteFormatOptions()}) {
    return toHumanReadableAuto(
      standard: options.standard,
      useBits: false,
      precision: options.precision,
      showSpace: options.showSpace,
      nonBreakingSpace: options.nonBreakingSpace,
      fullForm: true,
      fullForms: options.fullForms,
      separator: options.separator,
      spacer: options.spacer,
      minimumFractionDigits: options.minimumFractionDigits,
      maximumFractionDigits: options.maximumFractionDigits,
      truncate: options.truncate,
      signed: options.signed,
      forceUnit: options.forceUnit,
      locale: options.locale,
      useGrouping: options.useGrouping,
      siKSymbolCase: options.siKSymbolCase,
    );
  }

  /// Returns the largest whole-number unit and its integer value using the
  /// given [standard]. For example, 1536 B under SI becomes (1, 'KB').
  ({int value, String symbol}) largestWholeNumber(
      {ByteStandard standard = ByteStandard.si, bool useBytes = true}) {
    return largestWholeUnit(useBytes ? _bytes : _bits, standard,
        useBits: !useBytes);
  }

  /// Parses a size string into BigByteConverter using the given standard.
  /// If the parsed number is fractional, rounding is applied as per mode.
  static BigByteConverter parse(
    String input, {
    ByteStandard standard = ByteStandard.si,
    RoundingMode rounding = RoundingMode.round,
    bool strictBits = false,
  }) {
    return BigByteConverter(parseSizeExact(
      input: input,
      standard: standard,
      rounding: rounding,
      strictBits: strictBits,
    ).bytes);
  }

  /// Safe parsing variant that returns diagnostics instead of throwing exceptions.
  static ParseResult<BigByteConverter> tryParse(
    String input, {
    ByteStandard standard = ByteStandard.si,
    RoundingMode rounding = RoundingMode.round,
    bool strictBits = false,
  }) {
    try {
      final (:bytes, info: r) = parseSizeExact(
        input: input,
        standard: standard,
        rounding: rounding,
        strictBits: strictBits,
      );
      if (bytes.isNegative) {
        return ParseResult.failure(
          originalInput: input,
          error: const ParseError(message: 'Bytes cannot be negative'),
          normalizedInput: r.normalizedInput,
        );
      }
      final value = BigByteConverter(bytes);
      return ParseResult.success(
        originalInput: input,
        value: value,
        normalizedInput: r.normalizedInput,
        detectedUnit: r.unitSymbol,
        isBitInput: r.isBitInput,
        parsedNumber: r.rawValue,
      );
    } on FormatException catch (e) {
      return ParseResult.failure(
        originalInput: input,
        error: ParseError(
          message: e.message,
          position: e.offset,
          exception: e,
        ),
        normalizedInput: input.trim().isEmpty ? null : input.trim(),
      );
    }
  }
}
