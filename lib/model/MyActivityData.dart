import '../features/user/services/scan_summary.dart';

/// Scans made at one place.
class ScanPlace {
  final double latitude, longitude;
  final String name;

  /// Newest first.
  final List<ScanSummary> scans;
  ScanPlace(this.latitude, this.longitude, this.name, this.scans);
}

/// The figures on My Activity and in the report.
class ActivityData {
  /// Newest first.
  final List<ScanSummary> scans;
  ActivityData(this.scans);

  int get total => scans.length;
  int get clear => scans.where((s) => s.clear).length;
  int get diseased => total - clear;

  /// How often each disease was found, by id. Scans with none count under
  /// `clear`.
  Map<String, int> get found {
    final counts = <String, int>{};
    for (final s in scans) {
      for (final id in s.clear ? ['clear'] : s.findings.map((f) => f.id)) {
        counts[id] = (counts[id] ?? 0) + 1;
      }
    }
    return Map.fromEntries(
        counts.entries.toList()..sort((a, b) => b.value.compareTo(a.value)));
  }

  /// Places within about 100 m count as one.
  List<ScanPlace> get places {
    final places = <String, ScanPlace>{};
    for (final s in scans) {
      final record = s.scan['record'] as Map;
      final lat = (record['latitude'] as num?)?.toDouble();
      final lng = (record['longitude'] as num?)?.toDouble();
      if (lat == null || lng == null) continue;
      final key = '${lat.toStringAsFixed(3)},${lng.toStringAsFixed(3)}';
      places
          .putIfAbsent(
              key,
              () => ScanPlace(
                  lat,
                  lng,
                  record['location_name'] as String? ??
                      '${lat.toStringAsFixed(4)}, ${lng.toStringAsFixed(4)}',
                  []))
          .scans
          .add(s);
    }
    return places.values.toList();
  }
}
