import 'package:intl/intl.dart';

String _day(DateTime time, DateTime now, {required String today}) {
  final days = DateTime.utc(now.year, now.month, now.day)
      .difference(DateTime.utc(time.year, time.month, time.day))
      .inDays;
  if (days == 0) return today;
  return DateFormat(time.year == now.year ? 'd MMM' : 'd MMM yyyy')
      .format(time);
}

/// "Today, 08:12" or "29 Dec".
String shortScanTime(DateTime time, {DateTime? now}) {
  final day = _day(time, now ?? DateTime.now(), today: 'Today');
  return day == 'Today' ? 'Today, ${DateFormat.Hm().format(time)}' : day;
}

/// "today at 08:12" or "29 Dec at 08:12", for the middle of a sentence.
String scanTimeInText(DateTime time, {DateTime? now}) =>
    '${_day(time, now ?? DateTime.now(), today: 'today')} '
    'at ${DateFormat.Hm().format(time)}';

String greeting(DateTime now) => now.hour < 12
    ? 'Good morning'
    : now.hour < 18
        ? 'Good afternoon'
        : 'Good evening';
