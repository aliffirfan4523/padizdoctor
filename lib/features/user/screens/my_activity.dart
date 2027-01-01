import '../../../core/l10n/tr.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/look.dart';
import '../../../core/widgets/look_widgets.dart';
import '../../../core/widgets/tab_page.dart';
import '../../../model/MyActivityData.dart';
import '../../camera_gallery/screens/scan_tips.dart';
import '../services/my_history_service.dart';
import '../services/scan_summary.dart';
import '../widgets/activity_charts.dart';
import '../widgets/scan_map.dart';
import 'full_map_screen.dart';
import 'report_screen.dart';
import 'scan_calendar.dart';
import '../../../core/widgets/status_bar_cover.dart';

class MyActivity extends StatefulWidget {
  final String userId;
  final String? name; // Null for a guest.
  const MyActivity({super.key, required this.userId, this.name});

  @override
  State<MyActivity> createState() => _MyActivityState();
}

class _MyActivityState extends State<MyActivity> {
  late final _scans = ScanService.getDetailedScans(widget.userId);

  @override
  Widget build(BuildContext context) => ActivityView(
        scans: _scans,
        name: widget.name,
        onOpen: (scan) => openScan(context, widget.userId, scan),
      );
}

class ActivityView extends StatefulWidget {
  final Stream<List<Map<String, dynamic>>> scans;
  final String? name;
  final void Function(Map<String, dynamic> scan) onOpen;
  const ActivityView(
      {super.key, required this.scans, this.name, required this.onOpen});

  @override
  State<ActivityView> createState() => _ActivityViewState();
}

class _ActivityViewState extends State<ActivityView> {
  bool _month = false;

  void _push(Widget screen) =>
      Navigator.push(context, MaterialPageRoute<void>(builder: (_) => screen));

  @override
  Widget build(BuildContext context) =>
      StreamBuilder<List<Map<String, dynamic>>>(
        stream: widget.scans,
        builder: (context, snapshot) {
          final scans = snapshot.data?.map(ScanSummary.new).toList();
          return StatusBarCover(child: ListView(
            padding: const EdgeInsets.only(bottom: 44),
            children: [
              TabHeader(tr('My Activity'),
                  action: scans == null || scans.isEmpty
                      ? null
                      : FilledButton.icon(
                          onPressed: () => _push(ScanCalendarScreen(
                              scans: scans, onOpen: widget.onOpen)),
                          icon: const Icon(Icons.calendar_today_rounded,
                              size: 18),
                          label:
                              Text(DateFormat.yMMMM().format(DateTime.now())),
                          style: FilledButton.styleFrom(
                              backgroundColor: Colors.black45,
                              foregroundColor: Colors.white,
                              minimumSize: const Size(44, 44),
                              textStyle: const TextStyle(
                                  fontFamily: Look.font,
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700)),
                        )),
              if (snapshot.hasError)
                Padding(
                  padding: const EdgeInsets.all(22),
                  child: Text(tr('Could not load your scans.'),
                      style: Look.of(context).bodyText),
                )
              else if (scans != null && scans.isEmpty)
                EmptyState(
                  icon: Icons.bar_chart_rounded,
                  title: tr('Nothing to show yet'),
                  text:
                      tr('Scan a leaf to see your results by day, the diseases found and where you scanned.'),
                  button: tr('Scan your first leaf'),
                  buttonIcon: Icons.center_focus_strong_rounded,
                  onTap: () => startScan(context),
                )
              else if (scans != null)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 22),
                  child: _figures(context, ActivityData(scans)),
                ),
            ],
          ));
        },
      );

  Widget _figures(BuildContext context, ActivityData data) {
    final look = Look.of(context);
    final brightness = Theme.of(context).brightness;
    final bars = chartBars(data.scans, month: _month);
    final inChart = {for (final b in bars) ...b.counts.keys};
    final places = data.places;
    final line = Divider(color: look.line, height: 36);

    Widget figure(int number, String label, Color color) => Expanded(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('$number', style: look.title(31).copyWith(color: color)),
            Text(label, style: look.small(14)),
          ]),
        );

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        figure(data.total, data.total == 1 ? tr('scan') : tr('scans'), look.text),
        figure(data.diseased, tr('with disease'), look.red),
        figure(data.clear, tr('clear'), look.green),
      ]),
      line,
      Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        runSpacing: 8,
        children: [
          Text(tr('Results by day'), style: look.section),
          Row(mainAxisSize: MainAxisSize.min, children: [
            PillTab(tr('Week'),
                selected: !_month, onTap: () => setState(() => _month = false)),
            const SizedBox(width: 6),
            PillTab(tr('Month'),
                selected: _month, onTap: () => setState(() => _month = true)),
          ]),
        ],
      ),
      const SizedBox(height: 14),
      ResultBars(bars),
      const SizedBox(height: 12),
      Wrap(spacing: 12, runSpacing: 6, children: [
        for (final id in inChart)
          Row(mainAxisSize: MainAxisSize.min, children: [
            Dot(chartColor(id, brightness)),
            const SizedBox(width: 6),
            Text(chartName(id), style: look.small(13)),
          ]),
      ]),
      line,
      Text(tr('Diseases found'), style: look.section),
      const SizedBox(height: 14),
      FoundRing(data.found),
      const SizedBox(height: 12),
      Text(tr('One scan can show more than one disease.'), style: look.small(14)),
      line,
      if (places.isNotEmpty) ...[
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(tr('Where you scanned'), style: look.section),
            TextButton(
              onPressed: () => _push(FullMapScreen(scans: data.scans)),
              child: Text(tr('Open map'),
                  style:
                      look.rowTitle.copyWith(fontSize: 15, color: look.green)),
            ),
          ],
        ),
        const SizedBox(height: 10),
        ClipRRect(
          borderRadius: BorderRadius.circular(22),
          child: SizedBox(height: 190, child: ScanMap(places, still: true)),
        ),
        const SizedBox(height: 8),
        for (final p in places.take(3))
          PlaceRow(p,
              detail:
                  p.scans.length == 1
                  ? tr('1 scan')
                  : tr('{n} scans', {'n': p.scans.length}),
              onTap: () => _push(FullMapScreen(scans: data.scans))),
        const SizedBox(height: 10),
      ],
      BigButton(tr('Save report as PDF'),
          icon: Icons.download_rounded,
          kind: ButtonKind.soft,
          onTap: () =>
              _push(ReportScreen(scans: data.scans, name: widget.name))),
    ]);
  }
}
