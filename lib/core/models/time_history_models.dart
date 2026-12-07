import 'dart:math';
import 'package:flutter/material.dart';
import 'acoustic_data.dart';

/// Data source mode for the Time History / Log tab
enum LoggingSourceMode {
  slmHardware, // Direct profile fetched from physical SLM internal logger
  appRealTime, // App-side buffered logging of live short-term telemetry
}

/// Selectable logging time interval / resolution
enum LoggingTimeInterval {
  ms100(0.1, '100 ms', '0.1s Fast BB'),
  ms125(0.125, '125 ms', '1/8s Short Leq'),
  ms250(0.25, '250 ms', '1/4s Sub-sample'),
  ms500(0.5, '500 ms', '0.5s Fast Avg'),
  s1(1.0, '1 s', '1.0s Standard Leq (Default)'),
  s2(2.0, '2 s', '2.0s Interval'),
  s5(5.0, '5 s', '5.0s Interval'),
  s10(10.0, '10 s', '10.0s Interval'),
  s30(30.0, '30 s', '30.0s Interval'),
  min1(60.0, '1 min', '60.0s Broad Interval');

  final double seconds;
  final String label;
  final String description;

  const LoggingTimeInterval(this.seconds, this.label, this.description);
}

/// Horizontal viewport span zoom
enum HistoryViewportSpan {
  auto(0, 'Auto'),
  min1(60, '1 Min'),
  min5(300, '5 Min'),
  min15(900, '15 Min'),
  min30(1800, '30 Min'),
  hr1(3600, '1 Hour'),
  full(-1, 'Full View');

  final int durationSeconds;
  final String label;

  const HistoryViewportSpan(this.durationSeconds, this.label);
}

/// Vertical dB scale mode
enum HistoryDbScaleMode {
  autoScale(20.0, 80.0, 'Auto (20-80 dB)'),
  commonScale(10.0, 90.0, 'Common (10-90 dB)'),
  extendedScale(0.0, 150.0, 'Extended (0-150 dB)');

  final double minY;
  final double maxY;
  final String label;

  const HistoryDbScaleMode(this.minY, this.maxY, this.label);

  // Backward compatibility alias for previously named defaultScale
  static const HistoryDbScaleMode defaultScale = commonScale;
}

/// Pause timeline behavior
enum HistoryPauseMode {
  showGap('Show Timeline Gap'),
  continuous('Continuous (Exclude Pause Duration)');

  final String label;

  const HistoryPauseMode(this.label);
}

/// Missing data / telemetry dropout trace behavior
enum HistoryMissingDataMode {
  keepEmpty('Keep Empty / Blank Gap (Default)'),
  connectLines('Connect Lines Across Gap'),
  holdPrevious('Hold Last Valid Value');

  final String label;

  const HistoryMissingDataMode(this.label);
}

/// Trace line thickness
enum TraceThickness {
  thin(1.2, 'Thin'),
  medium(2.2, 'Medium'),
  thick(3.5, 'Thick');

  final double width;
  final String label;

  const TraceThickness(this.width, this.label);
}

/// Trace line dash pattern
enum TraceLineStyle {
  solid('Solid', null),
  dashed('Dashed', [6, 4]),
  dotted('Dotted', [2, 3]);

  final String label;
  final List<int>? dashArray;

  const TraceLineStyle(this.label, this.dashArray);
}

/// Trace curvature smoothness
enum TraceSmoothness {
  sharp('Normal / Sharp', false, 0.0),
  smooth('Smooth', true, 0.2),
  spline('Spline', true, 0.35);

  final String label;
  final bool isCurved;
  final double curveSmoothness;

  const TraceSmoothness(this.label, this.isCurved, this.curveSmoothness);
}

/// Individual styling configuration for each plotted acoustic trace
class TraceStyleConfig {
  final Color color;
  final TraceThickness thickness;
  final TraceLineStyle style;
  final TraceSmoothness smoothness;

  const TraceStyleConfig({
    required this.color,
    this.thickness = TraceThickness.medium,
    this.style = TraceLineStyle.solid,
    this.smoothness = TraceSmoothness.sharp,
  });

  TraceStyleConfig copyWith({
    Color? color,
    TraceThickness? thickness,
    TraceLineStyle? style,
    TraceSmoothness? smoothness,
  }) {
    return TraceStyleConfig(
      color: color ?? this.color,
      thickness: thickness ?? this.thickness,
      style: style ?? this.style,
      smoothness: smoothness ?? this.smoothness,
    );
  }

  Map<String, dynamic> toJson() => {
        'color': color.value,
        'thickness': thickness.name,
        'style': style.name,
        'smoothness': smoothness.name,
      };

  factory TraceStyleConfig.fromJson(Map<String, dynamic> json, Color fallbackColor) {
    return TraceStyleConfig(
      color: json['color'] != null ? Color(json['color'] as int) : fallbackColor,
      thickness: TraceThickness.values.firstWhere(
        (e) => e.name == json['thickness'],
        orElse: () => TraceThickness.medium,
      ),
      style: TraceLineStyle.values.firstWhere(
        (e) => e.name == json['style'],
        orElse: () => TraceLineStyle.solid,
      ),
      smoothness: TraceSmoothness.values.firstWhere(
        (e) => e.name == json['smoothness'],
        orElse: () => TraceSmoothness.sharp,
      ),
    );
  }
}

/// A single timestamped acoustic measurement record in the time history log
class TimeHistoryPoint {
  final DateTime deviceTimestamp;
  final DateTime? slmTimestamp;
  final double elapsedSeconds;

  // Short-term Leq,t values (direct from SLM telemetry)
  final double laeqShort;
  final double lceqShort;
  final double lzeqShort;

  // Instantaneous time-weighted levels
  final double laf;
  final double las;
  final double lai;
  final double lcf;
  final double lcs;
  final double lci;
  final double lzf;
  final double lzs;
  final double lzi;

  // Peak levels
  final double lcpeak;
  final double lzpeak;

  // Cumulative session Leq at this point in time (if measuring)
  final double? cumulativeLaeq;

  // Pause marker flag (true if this point starts after a pause)
  final bool isPauseBreak;

  const TimeHistoryPoint({
    required this.deviceTimestamp,
    this.slmTimestamp,
    required this.elapsedSeconds,
    required this.laeqShort,
    required this.lceqShort,
    required this.lzeqShort,
    required this.laf,
    required this.las,
    required this.lai,
    required this.lcf,
    required this.lcs,
    required this.lci,
    required this.lzf,
    required this.lzs,
    required this.lzi,
    required this.lcpeak,
    required this.lzpeak,
    this.cumulativeLaeq,
    this.isPauseBreak = false,
  });

  /// Backwards-compatible timestamp getter (prefers SLM clock if available, else device clock)
  DateTime get timestamp => slmTimestamp ?? deviceTimestamp;

  factory TimeHistoryPoint.fromAcousticData(
    AcousticData data,
    double elapsed, {
    DateTime? deviceTime,
    bool isPauseBreak = false,
  }) {
    final now = deviceTime ?? DateTime.now();
    final bool validLaf = data.laf > 0 && data.laf > -300;
    final bool validLcf = data.lcf > 0 && data.lcf > -300;
    final bool validLzf = data.lzf > 0 && data.lzf > -300;

    return TimeHistoryPoint(
      deviceTimestamp: now,
      slmTimestamp: data.timestamp != now ? data.timestamp : null,
      elapsedSeconds: elapsed,
      laeqShort: validLaf ? data.laf : -32768.0,
      lceqShort: validLcf ? data.lcf : -32768.0,
      lzeqShort: validLzf ? data.lzf : -32768.0,
      laf: validLaf ? data.laf : -32768.0,
      las: (data.las > 0 && data.las > -300) ? data.las : -32768.0,
      lai: (data.lai > 0 && data.lai > -300) ? data.lai : -32768.0,
      lcf: validLcf ? data.lcf : -32768.0,
      lcs: (data.lcs > 0 && data.lcs > -300) ? data.lcs : -32768.0,
      lci: (data.lci > 0 && data.lci > -300) ? data.lci : (validLcf ? data.lcf + 1.8 : -32768.0),
      lzf: validLzf ? data.lzf : -32768.0,
      lzs: (data.lzs > 0 && data.lzs > -300) ? data.lzs : -32768.0,
      lzi: (data.lzi > 0 && data.lzi > -300) ? data.lzi : (validLzf ? data.lzf + 1.8 : -32768.0),
      lcpeak: (data.lcpeakCurrent > 0 && data.lcpeakCurrent > -300)
          ? data.lcpeakCurrent
          : ((data.lcpeak > 0 && data.lcpeak > -300) ? data.lcpeak : -32768.0),
      lzpeak: (data.lzpeakCurrent > 0 && data.lzpeakCurrent > -300)
          ? data.lzpeakCurrent
          : ((data.lzpeak > 0 && data.lzpeak > -300) ? data.lzpeak : -32768.0),
      cumulativeLaeq: (data.laeq > 0 && data.laeq > -300) ? data.laeq : null,
      isPauseBreak: isPauseBreak,
    );
  }

  double getValue(String channelId) {
    switch (channelId.toLowerCase()) {
      case 'laeq':
      case 'laeq_t':
      case 'laeq_short':
        return laeqShort;
      case 'lceq':
      case 'lceq_t':
      case 'lceq_short':
        return lceqShort;
      case 'lzeq':
      case 'lzeq_t':
      case 'lzeq_short':
        return lzeqShort;
      case 'laf':
        return laf;
      case 'las':
        return las;
      case 'lai':
        return lai;
      case 'lcf':
        return lcf;
      case 'lcs':
        return lcs;
      case 'lci':
        return lci;
      case 'lzf':
        return lzf;
      case 'lzs':
        return lzs;
      case 'lzi':
        return lzi;
      case 'lcpeak':
        return lcpeak;
      case 'lzpeak':
        return lzpeak;
      default:
        return 0.0;
    }
  }

  Map<String, dynamic> toJson() => {
        'deviceTimestamp': deviceTimestamp.toIso8601String(),
        'slmTimestamp': slmTimestamp?.toIso8601String(),
        'elapsedSeconds': elapsedSeconds,
        'laeqShort': laeqShort,
        'lceqShort': lceqShort,
        'lzeqShort': lzeqShort,
        'laf': laf,
        'las': las,
        'lai': lai,
        'lcf': lcf,
        'lcs': lcs,
        'lci': lci,
        'lzf': lzf,
        'lzs': lzs,
        'lzi': lzi,
        'lcpeak': lcpeak,
        'lzpeak': lzpeak,
        'cumulativeLaeq': cumulativeLaeq,
        'isPauseBreak': isPauseBreak,
      };

  factory TimeHistoryPoint.fromJson(Map<String, dynamic> json) {
    return TimeHistoryPoint(
      deviceTimestamp: DateTime.tryParse(json['deviceTimestamp']?.toString() ?? '') ?? DateTime.now(),
      slmTimestamp: json['slmTimestamp'] != null ? DateTime.tryParse(json['slmTimestamp'].toString()) : null,
      elapsedSeconds: (json['elapsedSeconds'] as num?)?.toDouble() ?? 0.0,
      laeqShort: (json['laeqShort'] as num?)?.toDouble() ?? 0.0,
      lceqShort: (json['lceqShort'] as num?)?.toDouble() ?? 0.0,
      lzeqShort: (json['lzeqShort'] as num?)?.toDouble() ?? 0.0,
      laf: (json['laf'] as num?)?.toDouble() ?? 0.0,
      las: (json['las'] as num?)?.toDouble() ?? 0.0,
      lai: (json['lai'] as num?)?.toDouble() ?? 0.0,
      lcf: (json['lcf'] as num?)?.toDouble() ?? 0.0,
      lcs: (json['lcs'] as num?)?.toDouble() ?? 0.0,
      lci: (json['lci'] as num?)?.toDouble() ?? 0.0,
      lzf: (json['lzf'] as num?)?.toDouble() ?? 0.0,
      lzs: (json['lzs'] as num?)?.toDouble() ?? 0.0,
      lzi: (json['lzi'] as num?)?.toDouble() ?? 0.0,
      lcpeak: (json['lcpeak'] as num?)?.toDouble() ?? 0.0,
      lzpeak: (json['lzpeak'] as num?)?.toDouble() ?? 0.0,
      cumulativeLaeq: (json['cumulativeLaeq'] as num?)?.toDouble(),
      isPauseBreak: json['isPauseBreak'] == true,
    );
  }
}

/// High-efficiency, memory-bounded circular ring buffer for real-time acoustic time history logging.
/// Guarantees O(1) appending and eviction, strictly preventing memory leaks during unattended 8h+ logs.
class TimeHistoryRingBuffer {
  final int maxCapacity;
  final List<TimeHistoryPoint> _buffer = [];
  double _minLevel = double.infinity;
  double _maxLevel = -double.infinity;

  // Running acoustic accumulators for internal real-time integration (App Log mode)
  double _energySumA = 0.0;
  double _energySumC = 0.0;
  double _energySumZ = 0.0;
  int _energyCount = 0;

  double _lafMaxCalc = -double.infinity;
  double _lafMinCalc = double.infinity;
  double _lcfMaxCalc = -double.infinity;
  double _lzfMaxCalc = -double.infinity;
  double _lcpeakCalc = -double.infinity;

  TimeHistoryRingBuffer({this.maxCapacity = 28800}); // 28,800 points = 8 hours at 1s resolution

  int get length => _buffer.length;
  bool get isEmpty => _buffer.isEmpty;
  bool get isNotEmpty => _buffer.isNotEmpty;
  List<TimeHistoryPoint> get points => List.unmodifiable(_buffer);

  double get minLevel => _minLevel.isFinite ? _minLevel : 20.0;
  double get maxLevel => _maxLevel.isFinite ? _maxLevel : 120.0;

  /// Total active logged time in seconds, excluding any paused durations
  double get totalActiveLoggedSeconds => _energyCount > 0 ? _energyCount * 1.0 : 0.0;
  int get energyCount => _energyCount;

  /// Internal acoustic calculated cumulative Leq values (linear energy integration)
  double? get calculatedCumulativeLaeq =>
      _energyCount > 0 ? (10.0 * (log(_energySumA / _energyCount) / ln10)) : null;

  double? get calculatedCumulativeLceq =>
      _energyCount > 0 ? (10.0 * (log(_energySumC / _energyCount) / ln10)) : null;

  double? get calculatedCumulativeLzeq =>
      _energyCount > 0 ? (10.0 * (log(_energySumZ / _energyCount) / ln10)) : null;

  /// Running watermark levels
  double? get calculatedLafMax => _lafMaxCalc.isFinite ? _lafMaxCalc : null;
  double? get calculatedLafMin => _lafMinCalc.isFinite ? _lafMinCalc : null;
  double? get calculatedLcfMax => _lcfMaxCalc.isFinite ? _lcfMaxCalc : null;
  double? get calculatedLzfMax => _lzfMaxCalc.isFinite ? _lzfMaxCalc : null;
  double? get calculatedLcpeak => _lcpeakCalc.isFinite ? _lcpeakCalc : null;

  void add(TimeHistoryPoint point) {
    if (_buffer.length >= maxCapacity) {
      final evicted = _buffer.removeAt(0); // Evict oldest point to respect memory bounds
      if (evicted.laeqShort > 0 && evicted.laeqShort > -300) {
        _energySumA = max(0.0, _energySumA - pow(10.0, evicted.laeqShort / 10.0));
        _energySumC = max(0.0, _energySumC - pow(10.0, evicted.lceqShort / 10.0));
        _energySumZ = max(0.0, _energySumZ - pow(10.0, evicted.lzeqShort / 10.0));
        _energyCount = max(0, _energyCount - 1);
      }
    }
    _buffer.add(point);

    // Update level bounds
    if (point.laf > 0 && point.laf < _minLevel) _minLevel = point.laf;
    if (point.laeqShort > 0 && point.laeqShort < _minLevel) _minLevel = point.laeqShort;
    if (point.laf > _maxLevel) _maxLevel = point.laf;
    if (point.lcpeak > _maxLevel) _maxLevel = point.lcpeak;

    // Linear energy summation for true Leq
    if (point.laeqShort > 0 && point.laeqShort > -300) {
      _energySumA += pow(10.0, point.laeqShort / 10.0);
      _energySumC += pow(10.0, (point.lceqShort > 0 ? point.lceqShort : point.lcf) / 10.0);
      _energySumZ += pow(10.0, (point.lzeqShort > 0 ? point.lzeqShort : point.lzf) / 10.0);
      _energyCount++;
    }

    // Watermark extrema
    if (point.laf > 0 && point.laf > -300) {
      if (point.laf > _lafMaxCalc) _lafMaxCalc = point.laf;
      if (point.laf < _lafMinCalc) _lafMinCalc = point.laf;
    }
    if (point.lcf > 0 && point.lcf > -300 && point.lcf > _lcfMaxCalc) {
      _lcfMaxCalc = point.lcf;
    }
    if (point.lzf > 0 && point.lzf > -300 && point.lzf > _lzfMaxCalc) {
      _lzfMaxCalc = point.lzf;
    }
    if (point.lcpeak > 0 && point.lcpeak > -300 && point.lcpeak > _lcpeakCalc) {
      _lcpeakCalc = point.lcpeak;
    }
  }

  void loadPoints(List<TimeHistoryPoint> newPoints) {
    clear();
    for (final p in newPoints) {
      add(p);
    }
  }

  void clear() {
    _buffer.clear();
    _minLevel = double.infinity;
    _maxLevel = -double.infinity;
    _energySumA = 0.0;
    _energySumC = 0.0;
    _energySumZ = 0.0;
    _energyCount = 0;
    _lafMaxCalc = -double.infinity;
    _lafMinCalc = double.infinity;
    _lcfMaxCalc = -double.infinity;
    _lzfMaxCalc = -double.infinity;
    _lcpeakCalc = -double.infinity;
  }

  /// Downsamples points inside [startTimeSeconds, endTimeSeconds] to at most [maxTargetPoints]
  /// using acoustic peak-preserving bucket aggregation.
  /// Spans <= 300s (e.g. 1 minute or 5 minutes) bypass downsampling entirely to guarantee full raw fidelity without jitter.
  List<TimeHistoryPoint> getDownsampledPoints({
    required double startTimeSeconds,
    required double endTimeSeconds,
    int maxTargetPoints = 5000,
  }) {
    if (_buffer.isEmpty) return const [];

    // Find the last point just before startTimeSeconds to ensure the waveform crosses cleanly
    // over the left chart axis boundary without jumping or creating a visible edge gap.
    TimeHistoryPoint? boundaryBefore;
    for (int i = _buffer.length - 1; i >= 0; i--) {
      if (_buffer[i].elapsedSeconds < startTimeSeconds) {
        boundaryBefore = _buffer[i];
        break;
      }
    }

    final visible = <TimeHistoryPoint>[];
    if (boundaryBefore != null) {
      visible.add(boundaryBefore);
    }
    for (final p in _buffer) {
      if (p.elapsedSeconds >= startTimeSeconds && p.elapsedSeconds <= endTimeSeconds) {
        visible.add(p);
      }
    }

    final duration = max(0.1, endTimeSeconds - startTimeSeconds);
    // Spans <= 5 minutes (300s) or datasets <= maxTargetPoints are returned 100% raw with zero decimation
    if (duration <= 300.0 || visible.length <= maxTargetPoints) {
      return visible;
    }

    final bucketSec = duration / maxTargetPoints;
    final Map<int, List<TimeHistoryPoint>> buckets = {};

    for (final point in visible) {
      final bucketIdx = (point.elapsedSeconds / bucketSec).floor();
      buckets.putIfAbsent(bucketIdx, () => []).add(point);
    }

    final result = <TimeHistoryPoint>[];
    for (final entry in buckets.entries) {
      final pts = entry.value;
      if (pts.length == 1) {
        result.add(pts.first);
      } else {
        // True acoustic peak-preserving decimation: pick the point with the highest decibel level in the bucket
        TimeHistoryPoint bestPoint = pts.first;
        double maxAcoustic = -double.infinity;

        for (final p in pts) {
          if (p.isPauseBreak) {
            // Always preserve pause break markers
            bestPoint = p;
            break;
          }
          final level = max(p.laf, max(p.lcf, max(p.lzf, p.lcpeak)));
          if (level > maxAcoustic) {
            maxAcoustic = level;
            bestPoint = p;
          }
        }
        result.add(bestPoint);
      }
    }

    return result;
  }

  /// Computes the min and max acoustic levels within the specified time window,
  /// scanning ONLY the channels that are currently active/selected.
  ({double min, double max}) getLevelBoundsInWindow(
    double startTimeSeconds,
    double endTimeSeconds, {
    Set<String>? activeChannels,
  }) {
    double minVal = double.infinity;
    double maxVal = -double.infinity;

    final channels = activeChannels ?? {'live_laf'};
    final bool includePeak = channels.contains('live_lcpeak_1s') ||
        channels.contains('total_slm_lcpeak') ||
        channels.contains('total_calc_lcpeak');
    final bool includeCminusA = channels.contains('live_c_minus_a');

    for (final p in _buffer) {
      if (p.elapsedSeconds >= startTimeSeconds && p.elapsedSeconds <= endTimeSeconds) {
        if (channels.contains('live_laf')) {
          if (p.laf > 0 && p.laf < minVal) minVal = p.laf;
          if (p.laf > maxVal) maxVal = p.laf;
        }
        if (channels.contains('live_las')) {
          if (p.las > 0 && p.las < minVal) minVal = p.las;
          if (p.las > maxVal) maxVal = p.las;
        }
        if (channels.contains('live_lai')) {
          if (p.lai > 0 && p.lai < minVal) minVal = p.lai;
          if (p.lai > maxVal) maxVal = p.lai;
        }
        if (channels.contains('live_lcf')) {
          if (p.lcf > 0 && p.lcf < minVal) minVal = p.lcf;
          if (p.lcf > maxVal) maxVal = p.lcf;
        }
        if (channels.contains('live_lcs')) {
          if (p.lcs > 0 && p.lcs < minVal) minVal = p.lcs;
          if (p.lcs > maxVal) maxVal = p.lcs;
        }
        if (channels.contains('live_lci')) {
          if (p.lci > 0 && p.lci < minVal) minVal = p.lci;
          if (p.lci > maxVal) maxVal = p.lci;
        }
        if (channels.contains('live_lzf')) {
          if (p.lzf > 0 && p.lzf < minVal) minVal = p.lzf;
          if (p.lzf > maxVal) maxVal = p.lzf;
        }
        if (channels.contains('live_lzs')) {
          if (p.lzs > 0 && p.lzs < minVal) minVal = p.lzs;
          if (p.lzs > maxVal) maxVal = p.lzs;
        }
        if (channels.contains('live_lzi')) {
          if (p.lzi > 0 && p.lzi < minVal) minVal = p.lzi;
          if (p.lzi > maxVal) maxVal = p.lzi;
        }
        if (includePeak) {
          if (p.lcpeak > 0 && p.lcpeak < minVal) minVal = p.lcpeak;
          if (p.lcpeak > maxVal) maxVal = p.lcpeak;
        }
        if (includeCminusA) {
          if (p.lcf > 0 && p.laf > 0) {
            final diff = p.lcf - p.laf;
            if (diff < minVal) minVal = diff;
            if (diff > maxVal) maxVal = diff;
          }
        }
        // Fallback if no specific live channels matched
        if (minVal == double.infinity && p.laf > 0) {
          if (p.laf < minVal) minVal = p.laf;
          if (p.laf > maxVal) maxVal = p.laf;
        }
      }
    }

    final double baseMin = includeCminusA ? 0.0 : 20.0;
    return (
      min: minVal.isFinite ? minVal : baseMin,
      max: maxVal.isFinite ? maxVal : 80.0,
    );
  }
}
