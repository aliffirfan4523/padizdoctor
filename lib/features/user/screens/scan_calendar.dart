import '../../../core/l10n/tr.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/look.dart';
import '../../../core/widgets/form_page.dart';
import '../../../core/widgets/look_widgets.dart';
import '../services/scan_summary.dart';
import '../widgets/scan_tile.dart';

bool _sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

/// The scans of one day, picked from a month.
class ScanCalendarScreen extends StatefulWidget {
  final List<ScanSummary> scans;
  final void Function(Map<String, dynamic> scan) onOpen;
  final DateTime? today;
  const ScanCalendarScreen(
      {super.key, required this.scans, required this.onOpen, this.today});

  @override
  State<ScanCalendarScreen> createState() => _ScanCalendarScreenState();
}

class _ScanCalendarScreenState extends State<ScanCalendarScreen> {
  late final DateTime _today = widget.today ?? DateTime.now();
  late DateTime _month = DateTime(_today.year, _today.month);
  late DateTime? _day = _today; // Null shows the whole month.

  void _turn(int months) => setState(() {
        _month = DateTime(_month.year, _month.month + months);
        _day = null;
      });

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    final inMonth = [
      for (final s in widget.scans)
        if (s.time?.year == _month.year && s.time?.month == _month.month) s
    ];
    final day = _day;
    final shown = day == null
        ? inMonth
        : [
            for (final s in inMonth)
              if (_sameDay(s.time!, day)) s
          ];
    final isCurrent =
        _month.year == _today.year && _month.month == _today.month;
    final monthName = DateFormat.MMMM().format(_month);

    return FormPage(
      title: tr('Scans by day'),
      children: [
        Row(children: [
          IconButton.filledTonal(
              tooltip: tr('Previous month'),
              icon: const Icon(Icons.chevron_left_rounded),
              onPressed: () => _turn(-1)),
          Expanded(
              child: Text(DateFormat.yMMMM().format(_month),
                  textAlign: TextAlign.center, style: look.rowTitle)),
          IconButton(
              tooltip: tr('Next month'),
              icon: const Icon(Icons.chevron_right_rounded),
              onPressed: isCurrent ? null : () => _turn(1)),
        ]),
        const SizedBox(height: 8),
        _grid(context, inMonth),
        Divider(color: look.line, height: 24),
        Text(
            day == null
                ? tr('All of {month}', {'month': monthName})
                : _sameDay(day, _today)
                    ? tr('Today')
                    : DateFormat('d MMMM').format(day),
            style: look.section),
        const SizedBox(height: 6),
        if (shown.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Text(day == null ? tr('No scans.') : tr('No scans on this day.'),
                style: look.bodyText.copyWith(color: look.muted)),
          ),
        for (final s in shown) ScanRow(s, onTap: () => widget.onOpen(s.scan)),
      ],
      footer: [
        if (day != null) ...[
          const SizedBox(height: 14),
          BigButton(tr('Show all of {month}', {'month': monthName}),
              kind: ButtonKind.soft, onTap: () => setState(() => _day = null)),
        ],
      ],
    );
  }

  Widget _grid(BuildContext context, List<ScanSummary> scans) {
    final look = Look.of(context);
    final days = DateTime(_month.year, _month.month + 1, 0).day;
    final blank = _month.weekday - 1; // Weeks start on Monday.
    final scanned = {for (final s in scans) s.time!.day};

    Widget cell(int number) {
      if (number < 1 || number > days) return const SizedBox(height: 46);
      final date = DateTime(_month.year, _month.month, number);
      final future = date.isAfter(_today);
      final picked = _day != null && _sameDay(date, _day!);
      final has = scanned.contains(number);
      return Semantics(
        button: !future,
        selected: picked,
        label: has
            ? tr('{date}, has scans',
                {'date': DateFormat('d MMMM').format(date)})
            : DateFormat('d MMMM').format(date),
        excludeSemantics: true,
        child: InkResponse(
          onTap: future ? null : () => setState(() => _day = date),
          child: Container(
            height: 46,
            decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: picked ? look.fill : Colors.transparent),
            child:
                Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              FittedBox(
                child: Text('$number',
                    style: look.bodyText.copyWith(
                        height: 1.1,
                        fontWeight: has ? FontWeight.w800 : FontWeight.w400,
                        color: picked
                            ? Colors.white
                            : future
                                ? look.muted.withValues(alpha: .5)
                                : look.text)),
              ),
              if (has)
                Container(
                  width: 6,
                  height: 6,
                  margin: const EdgeInsets.only(top: 2),
                  decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: picked ? Colors.white : look.bullet),
                ),
            ]),
          ),
        ),
      );
    }

    return Column(children: [
      Row(children: [
        for (final name in ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'])
          Expanded(
              child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(tr(name), style: look.small(13)))),
      ]),
      const SizedBox(height: 6),
      for (var week = 0; week * 7 < blank + days; week++)
        Row(children: [
          for (var i = 0; i < 7; i++)
            Expanded(child: cell(week * 7 + i - blank + 1)),
        ]),
    ]);
  }
}
