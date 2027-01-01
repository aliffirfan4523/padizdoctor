import 'package:cloud_firestore/cloud_firestore.dart' show Timestamp;

import '../l10n/tr.dart';

// A scan here is the map LocalScanStore saves: `record`, `results` and so on.
// A follow-up names the earlier scan in `record.follow_up_of`, and a scan to be
// checked again has `record.remind_at`.

String scanId(Map<String, dynamic> scan) =>
    scan['record']['image_id'].toString();

DateTime? scanTime(Map<String, dynamic> scan) =>
    (scan['record']['timestamp'] as Timestamp?)?.toDate();

DateTime? remindAt(Map<String, dynamic> scan) =>
    (scan['record']['remind_at'] as Timestamp?)?.toDate();

/// Scans waiting to be checked again, the soonest first.
List<Map<String, dynamic>> toCheckAgain(List<Map<String, dynamic>> scans) {
  final checked = {for (final s in scans) s['record']['follow_up_of']};
  return [
    for (final s in scans)
      if (remindAt(s) != null && !checked.contains(scanId(s))) s
  ]..sort((a, b) => remindAt(a)!.compareTo(remindAt(b)!));
}

/// "Check today", "Check tomorrow" or "Check in 3 days".
String checkWhen(DateTime due, {DateTime? now}) {
  now ??= DateTime.now();
  final days = DateTime.utc(due.year, due.month, due.day)
      .difference(DateTime.utc(now.year, now.month, now.day))
      .inDays;
  return days <= 0
      ? tr('Check today')
      : days == 1
          ? tr('Check tomorrow')
          : tr('Check in {n} days', {'n': days});
}

/// The number of marks of each disease in a scan.
Map<String, int> marksByDisease(Map<String, dynamic> scan) {
  final marks = <String, int>{};
  for (final result in scan['results'] as List) {
    final id = result['disease_id'] as String?;
    if (id == null || id == 'Healthy') continue;
    marks[id] =
        (marks[id] ?? 0) + ((result['bounding_boxes'] as List?)?.length ?? 0);
  }
  return marks;
}

/// What changed between two scans of the same spot, in one sentence.
String compareScans(Map<String, dynamic> earlier, Map<String, dynamic> later,
    String Function(String diseaseId) name) {
  final before = marksByDisease(earlier), after = marksByDisease(later);
  if (after.isEmpty) {
    return before.isEmpty
        ? tr('No disease was found either time.')
        : tr('No disease marks were found this time.');
  }
  final fresh = [
    for (final id in after.keys)
      if (!before.containsKey(id)) id
  ];
  if (fresh.isNotEmpty) {
    return tr('Found this time but not before: {names}.',
        {'names': fresh.map(name).join(', ')});
  }
  int total(Map<String, int> marks) => marks.values.fold(0, (a, b) => a + b);
  final x = total(before), y = total(after);
  return y > x
      ? tr('More marks than before: {x} then, {y} now.', {'x': x, 'y': y})
      : y < x
          ? tr('Fewer marks than before: {x} then, {y} now.', {'x': x, 'y': y})
          : tr('The same number of marks as before: {y}.', {'y': y});
}
