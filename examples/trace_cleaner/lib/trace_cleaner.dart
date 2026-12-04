/// Filters a fictional location trace.
///
/// Cutoffs here are not the Axis recorder's thresholds.
library;

import 'dart:math';

class Sample {
  const Sample({
    required this.latitude,
    required this.longitude,
    required this.time,
    required this.accuracyMeters,
  });

  final double latitude;
  final double longitude;
  final DateTime time;
  final double accuracyMeters;
}

class Pause {
  const Pause({required this.start, required this.end});

  /// Half-open interval [start, end).
  final DateTime start;
  final DateTime end;

  bool contains(DateTime time) => !time.isBefore(start) && time.isBefore(end);
}

class TraceCleaner {
  const TraceCleaner({
    this.accuracyLimitMeters = 30,
    this.spikeSpeedMps = 45,
  });

  final double accuracyLimitMeters;
  final double spikeSpeedMps;

  List<Sample> apply(List<Sample> samples, {List<Pause> pauses = const []}) {
    final kept = <Sample>[];
    for (final sample in samples) {
      if (sample.accuracyMeters <= 0) continue;
      if (sample.accuracyMeters > accuracyLimitMeters) continue;
      if (pauses.any((pause) => pause.contains(sample.time))) continue;
      if (kept.isNotEmpty && _speed(kept.last, sample) > spikeSpeedMps) {
        continue;
      }
      kept.add(sample);
    }
    return kept;
  }

  double distanceMeters(List<Sample> samples) {
    var total = 0.0;
    for (var i = 1; i < samples.length; i++) {
      total += haversineMeters(samples[i - 1], samples[i]);
    }
    return total;
  }

  double _speed(Sample a, Sample b) {
    final seconds = b.time.difference(a.time).inMilliseconds / 1000.0;
    if (seconds <= 0) return double.infinity;
    return haversineMeters(a, b) / seconds;
  }

  static double haversineMeters(Sample a, Sample b) {
    const earth = 6371000.0;
    final lat1 = a.latitude * pi / 180;
    final lat2 = b.latitude * pi / 180;
    final dLat = (b.latitude - a.latitude) * pi / 180;
    final dLon = (b.longitude - a.longitude) * pi / 180;
    final h = pow(sin(dLat / 2), 2) +
        cos(lat1) * cos(lat2) * pow(sin(dLon / 2), 2);
    return 2 * earth * asin(min(1, sqrt(h)));
  }
}
