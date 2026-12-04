import 'package:axis_showcase_trace_cleaner/trace_cleaner.dart';
import 'package:test/test.dart';

void main() {
  final t0 = DateTime.utc(2026, 3, 1, 12, 0, 0);
  Sample at(int seconds, {double lat = 0, double lon = 0, double accuracy = 5}) {
    return Sample(
      latitude: lat,
      longitude: lon,
      time: t0.add(Duration(seconds: seconds)),
      accuracyMeters: accuracy,
    );
  }

  test('drops a poor fix and a point inside a pause', () {
    final cleaner = TraceCleaner();
    final cleaned = cleaner.apply(
      [
        at(0),
        at(10, accuracy: 80),
        at(20, lat: 0.0001),
      ],
      pauses: [
        Pause(start: t0.add(const Duration(seconds: 20)), end: t0.add(const Duration(seconds: 30))),
      ],
    );
    expect(cleaned.map((sample) => sample.time), [t0]);
  });

  test('drops an impossible jump and keeps a later point', () {
    final cleaner = TraceCleaner();
    final cleaned = cleaner.apply([
      at(0, lat: 0),
      at(1, lat: 1),
      at(30, lat: 0.0002),
    ]);
    expect(cleaned.length, 2);
    expect(cleaned.first.latitude, 0);
    expect(cleaned.last.latitude, 0.0002);
  });

  test('distance ignores a sample the filter dropped', () {
    final cleaner = TraceCleaner();
    final raw = [
      at(0, lon: 0),
      at(1, lon: 1),
      at(20, lon: 0.001),
    ];
    final cleaned = cleaner.apply(raw);
    expect(cleaner.distanceMeters(cleaned), lessThan(cleaner.distanceMeters(raw)));
    expect(cleaned.length, 2);
  });

  test('one degree of longitude at the equator is about 111 km', () {
    final cleaner = TraceCleaner();
    final meters = cleaner.distanceMeters([
      at(0, lat: 0, lon: 0),
      at(100, lat: 0, lon: 1),
    ]);
    expect(meters, closeTo(111195, 50));
  });
}
