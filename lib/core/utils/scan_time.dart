import '../l10n/tr.dart';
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
  return day == 'Today'
      ? tr('Today, {time}', {'time': DateFormat.Hm().format(time)})
      : day;
}

/// "today at 08:12" or "29 Dec at 08:12", for the middle of a sentence.
String scanTimeInText(DateTime time, {DateTime? now}) {
  final day = _day(time, now ?? DateTime.now(), today: 'today');
  return tr('{day} at {time}', {
    'day': day == 'today' ? tr('today') : day,
    'time': DateFormat.Hm().format(time)
  });
}

String greeting(DateTime now) => now.hour < 12
    ? tr('Good morning')
    : now.hour < 18
        ? tr('Good afternoon')
        : tr('Good evening');
