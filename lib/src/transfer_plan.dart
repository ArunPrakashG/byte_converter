import 'byte_converter_base.dart';
import 'data_rate.dart';

/// Simple transfer planning model for estimating ETAs and progress.
class TransferPlan {
  /// Creates a new plan for transferring [totalBytes] at a nominal [rate].
  /// Optional [transferredBytes] or [elapsed] allow seeding the current state.
  TransferPlan({
    required this.totalBytes,
    required this.rate,
    ByteConverter? transferredBytes,
    Duration? elapsed,
  })  : _transferredBytes = transferredBytes,
        _elapsed = elapsed {
    if (rate.bitsPerSecond < 0) {
      throw ArgumentError('Transfer rate cannot be negative');
    }
    if (totalBytes.bytes < 0) {
      throw ArgumentError('Total bytes cannot be negative');
    }
  }

  /// Total payload to be transferred.
  final ByteConverter totalBytes;

  /// Nominal transfer rate.
  /// Nominal data rate used for duration estimates.
  final DataRate rate;
  final ByteConverter? _transferredBytes;
  final Duration? _elapsed;
  bool _paused = false;
  double _throttle = 1.0; // 0..1 multiplier

  // Variable schedule support
  final List<RateWindow> _schedule = [];

  /// Bytes transferred so far; either provided or derived from [elapsed].
  ByteConverter get transferredBytes {
    final existing = _transferredBytes;
    if (existing != null) {
      return _clampToTotal(existing);
    }
    final elapsed = _elapsed;
    if (elapsed == null) {
      return ByteConverter(0);
    }
    final seconds = elapsed.inMicroseconds / 1e6;
    if (_schedule.isNotEmpty) {
      return _clampToTotal(ByteConverter(_bitsAfter(seconds) / 8));
    }
    final bytes = rate.bytesPerSecond * seconds;
    return _clampToTotal(ByteConverter(bytes));
  }

  /// Elapsed time; either provided or derived from [transferredBytes].
  Duration get elapsed {
    final existing = _elapsed;
    if (existing != null) return existing;
    final transferred = _transferredBytes;
    if (transferred == null) return Duration.zero;
    if (_schedule.isNotEmpty) {
      final seconds = _walk(transferred.bytes * 8.0, 0, _throttle);
      return seconds == null
          ? Duration.zero
          : Duration(microseconds: (seconds * 1e6).round());
    }
    if (rate.bitsPerSecond == 0) return Duration.zero;
    final seconds = transferred.bytes / rate.bytesPerSecond;
    return Duration(microseconds: (seconds * 1e6).round());
  }

  /// Progress as a fraction in [0,1].
  double get progressFraction {
    final total = totalBytes.bytes;
    if (total <= 0) return 1;
    return (transferredBytes.bytes / total).clamp(0.0, 1.0);
  }

  /// Progress as percent in [0,100].
  double get percentComplete => progressFraction * 100;

  /// Remaining bytes to transfer (never negative).
  ByteConverter get remainingBytes {
    final remaining = totalBytes.bytes - transferredBytes.bytes;
    return remaining <= 0 ? ByteConverter(0) : ByteConverter(remaining);
  }

  /// Estimated total duration at the effective rate (may be null if paused/zero rate).
  Duration? get estimatedTotalDuration {
    final seconds = _secondsFor(totalBytes, 0, _throttle);
    if (seconds == null) return null;
    return Duration(microseconds: (seconds * 1e6).round());
  }

  /// Estimated remaining duration (may be null if paused/zero rate).
  Duration? get remainingDuration {
    final seconds = _secondsFor(remainingBytes, _position, _throttle);
    if (seconds == null) return null;
    return Duration(microseconds: (seconds * 1e6).ceil());
  }

  // Seconds into the schedule; irrelevant for a constant rate.
  double get _position => _schedule.isEmpty ? 0 : elapsed.inMicroseconds / 1e6;

  /// Seconds needed for [size] starting [from] seconds into the plan, or null
  /// when it would never finish.
  double? _secondsFor(ByteConverter size, double from, double factor) =>
      _paused ? null : _walk(size.bytes * 8.0, from, factor);

  double? _walk(double bits, double from, double factor) {
    var left = bits;
    var skip = from;
    var seconds = 0.0;
    for (final window in _schedule) {
      var length = window.duration.inMicroseconds / 1e6;
      if (skip >= length) {
        skip -= length;
        continue;
      }
      length -= skip;
      skip = 0;
      final bps = window.rate.bitsPerSecond * factor;
      if (left <= bps * length) {
        return bps == 0 ? seconds : seconds + left / bps;
      }
      left -= bps * length;
      seconds += length;
    }
    final bps = rate.bitsPerSecond * factor;
    return bps == 0 ? null : seconds + left / bps;
  }

  double _bitsAfter(double seconds) {
    var left = seconds;
    var bits = 0.0;
    for (final window in _schedule) {
      final length = window.duration.inMicroseconds / 1e6;
      final bps = window.rate.bitsPerSecond * _throttle;
      if (left <= length) return bits + bps * left;
      bits += bps * length;
      left -= length;
    }
    return bits + rate.bitsPerSecond * _throttle * left;
  }

  /// Humanized ETA such as "3d 1h", "2h 5m" or "42s". Returns [pending] if
  /// unknown, [done] if complete.
  String etaString({String pending = 'pending', String done = 'done'}) {
    final remaining = remainingDuration;
    if (remaining == null) return pending;
    if (remaining.inMicroseconds <= 0) return done;
    final days = remaining.inDays;
    final hours = remaining.inHours.remainder(24);
    final minutes = remaining.inMinutes.remainder(60);
    final seconds = remaining.inSeconds.remainder(60);
    if (days > 0) {
      return '${days}d ${hours}h';
    }
    if (hours > 0) {
      return '${hours}h ${minutes}m';
    }
    if (minutes > 0) {
      return '${minutes}m ${seconds}s';
    }
    return '${seconds}s';
  }

  /// Returns a new plan with selected fields replaced.
  TransferPlan copyWith({
    ByteConverter? total,
    DataRate? rate,
    ByteConverter? transferred,
    Duration? elapsed,
  }) {
    final plan = TransferPlan(
      totalBytes: total ?? totalBytes,
      rate: rate ?? this.rate,
      transferredBytes: transferred ?? _transferredBytes,
      elapsed: elapsed ?? _elapsed,
    );
    plan._schedule.addAll(_schedule);
    plan._paused = _paused;
    plan._throttle = _throttle;
    return plan;
  }

  ByteConverter _clampToTotal(ByteConverter value) {
    final max = totalBytes.bytes;
    final bytes = value.bytes;
    if (bytes <= 0) return ByteConverter(0);
    if (bytes >= max) return totalBytes;
    return value;
  }
}

/// ByteConverter helpers for transfer planning.
extension ByteConverterTransfer on ByteConverter {
  /// Creates a [TransferPlan] assuming transfer at [rate].
  TransferPlan estimateTransfer(
    DataRate rate, {
    Duration? elapsed,
    ByteConverter? transferredBytes,
  }) {
    return TransferPlan(
      totalBytes: this,
      rate: rate,
      transferredBytes: transferredBytes,
      elapsed: elapsed,
    );
  }
}

/// DataRate helpers for planning.
extension DataRatePlanning on DataRate {
  /// Returns the maximum transferable bytes in the given [window] at this rate.
  ByteConverter transferableBytes(Duration window) {
    final seconds = window.inMicroseconds / 1e6;
    final bytes = bytesPerSecond * seconds;
    return ByteConverter(bytes);
  }
}

/// Represents a window of rate over a time span, for planning variable schedules.
class RateWindow {
  /// A window of [rate] sustained for [duration].
  RateWindow({required this.rate, required this.duration});

  /// Data rate for this window.
  final DataRate rate;

  /// Duration for which [rate] applies. Must be positive.
  final Duration duration; // duration > 0
}

/// Advanced controls: schedules, pause/resume, and throttling.
extension TransferPlanAdvanced on TransferPlan {
  /// Adds a [RateWindow] to the end of the schedule.
  ///
  /// Windows run one after another from the start of the transfer. Whatever is
  /// left when the last one ends moves at the plan's nominal rate.
  void addRateWindow(RateWindow window) {
    if (window.duration <= Duration.zero) {
      throw ArgumentError('RateWindow duration must be positive');
    }
    _schedule.add(window);
  }

  /// Removes all scheduled rate windows.
  void clearSchedule() => _schedule.clear();

  /// Pauses the plan; effective rate becomes zero.
  void pause() => _paused = true;

  /// Resumes the plan after a [pause].
  void resume() => _paused = false;

  /// Applies a multiplicative throttle [factor] in [0,1] to the effective rate.
  void setThrottle(double factor) {
    if (factor.isNaN || factor.isInfinite || factor < 0 || factor > 1) {
      throw ArgumentError('Throttle must be between 0 and 1');
    }
    _throttle = factor;
  }
}

/// Overhead-aware duration estimations.
extension TransferPlanOverhead on TransferPlan {
  /// Estimated total duration considering a simple overhead fraction.
  ///
  /// The [overheadFraction] reduces the effective throughput by that fraction.
  Duration? estimatedTotalDurationWithOverhead(double overheadFraction) {
    final factor = _throttle * (1.0 - overheadFraction.clamp(0.0, 1.0));
    final seconds = _secondsFor(totalBytes, 0, factor);
    if (seconds == null) return null;
    return Duration(microseconds: (seconds * 1e6).round());
  }

  /// Estimated remaining duration considering a simple overhead fraction.
  Duration? remainingDurationWithOverhead(double overheadFraction) {
    final factor = _throttle * (1.0 - overheadFraction.clamp(0.0, 1.0));
    final seconds = _secondsFor(remainingBytes, _position, factor);
    if (seconds == null) return null;
    return Duration(microseconds: (seconds * 1e6).ceil());
  }
}
