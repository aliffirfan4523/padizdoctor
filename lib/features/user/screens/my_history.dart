import '../../../core/l10n/tr.dart';
import 'package:flutter/material.dart';

import '../../../core/theme/look.dart';
import '../../../core/widgets/look_widgets.dart';
import '../../../core/widgets/tab_page.dart';
import '../../camera_gallery/screens/scan_tips.dart';
import '../services/my_history_service.dart';
import '../services/scan_summary.dart';
import '../widgets/scan_tile.dart';
import '../../../core/widgets/status_bar_cover.dart';

class MyHistory extends StatefulWidget {
  const MyHistory({super.key, required this.currentUserId});
  final String currentUserId;
  @override
  State<MyHistory> createState() => _MyHistoryState();
}

class _MyHistoryState extends State<MyHistory> {
  late final _scans = ScanService.getDetailedScans(widget.currentUserId);

  @override
  Widget build(BuildContext context) => HistoryView(
        scans: _scans,
        onOpen: (scan) => openScan(context, widget.currentUserId, scan),
        onDelete: (scan) =>
            deleteDiagnosisRecord(scan.id, widget.currentUserId, scan.imageId),
      );
}

/// The heading a scan made at [time] is listed under.
String historyGroup(DateTime? time, {DateTime? now}) {
  if (time == null) return tr('Older');
  now ??= DateTime.now();
  final days = DateTime.utc(now.year, now.month, now.day)
      .difference(DateTime.utc(time.year, time.month, time.day))
      .inDays;
  return days <= 0
      ? tr('Today')
      : days < 7
          ? tr('Last 7 days')
          : days < 30
              ? tr('Last 30 days')
              : tr('Older');
}

enum _Filter { all, diseased, clear }

class HistoryView extends StatefulWidget {
  final Stream<List<Map<String, dynamic>>> scans;
  final void Function(Map<String, dynamic> scan) onOpen;
  final Future<void> Function(ScanSummary scan) onDelete;
  const HistoryView(
      {super.key,
      required this.scans,
      required this.onOpen,
      required this.onDelete});

  @override
  State<HistoryView> createState() => _HistoryViewState();
}

class _HistoryViewState extends State<HistoryView> {
  var _filter = _Filter.all;
  var _search = '';
  Set<String>? _selected; // Null unless selecting.
  bool _deleting = false;

  void _toggle(String id) => setState(() {
        final selected = _selected ??= {};
        if (!selected.remove(id)) selected.add(id);
      });

  Future<void> _delete(List<ScanSummary> scans) async {
    if (!await confirmDelete(context, scans.length)) return;
    if (!mounted) return;
    setState(() => _deleting = true);
    try {
      for (final scan in scans) {
        await widget.onDelete(scan);
      }
    } catch (e) {
      debugPrint('Deleting failed: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(tr('Not all scans could be deleted.'))));
      }
    }
    if (mounted) {
      setState(() {
        _deleting = false;
        _selected = null;
      });
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
        canPop: _selected == null,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) setState(() => _selected = null);
        },
        child: StreamBuilder<List<Map<String, dynamic>>>(
          stream: widget.scans,
          builder: (context, snapshot) => _page(context,
              snapshot.data?.map(ScanSummary.new).toList(), snapshot.hasError),
        ),
      );

  Widget _page(BuildContext context, List<ScanSummary>? all, bool failed) {
    final look = Look.of(context);
    final shown = [
      for (final s in all ?? const <ScanSummary>[])
        if ((_filter == _Filter.all || s.clear == (_filter == _Filter.clear)) &&
            s.name.toLowerCase().contains(_search.trim().toLowerCase()))
          s
    ];
    final selected = _selected;
    // Only scans that can be seen are deleted.
    final picked = [
      for (final s in shown)
        if (selected?.contains(s.id) ?? false) s
    ];
    final empty = all != null && all.isEmpty;

    return Column(children: [
      if (selected != null) _selectionBar(context, picked.length, shown),
      Expanded(
        child: StatusBarCover(enabled: selected == null, child: ListView(
          padding: const EdgeInsets.only(bottom: 44),
          children: [
            if (selected == null)
              TabHeader(tr('History'),
                  action: shown.isEmpty
                      ? null
                      : FilledButton(
                          onPressed: () => setState(() => _selected = {}),
                          style: FilledButton.styleFrom(
                              backgroundColor: Colors.black45,
                              foregroundColor: Colors.white,
                              minimumSize: const Size(44, 44),
                              textStyle: const TextStyle(
                                  fontFamily: Look.font,
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700)),
                          child: Text(tr('Select')),
                        )),
            if (failed)
              _message(context, tr('Could not load your scans.'))
            else if (empty)
              EmptyState(
                icon: Icons.history_rounded,
                title: tr('No scans yet'),
                text:
                    tr('Every leaf you scan is saved here, with its photo and result.'),
                button: tr('Scan your first leaf'),
                buttonIcon: Icons.center_focus_strong_rounded,
                onTap: () => startScan(context),
              )
            else if (all != null) ...[
              if (selected == null) ...[
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 22),
                  child: TextField(
                    onChanged: (v) => setState(() => _search = v),
                    textInputAction: TextInputAction.search,
                    style: look.bodyText.copyWith(color: look.text),
                    decoration: InputDecoration(
                      hintText: tr('Search a disease'),
                      hintStyle: look.bodyText.copyWith(color: look.muted),
                      prefixIcon: Icon(Icons.search_rounded, color: look.muted),
                      filled: true,
                      fillColor: look.chip,
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(26),
                          borderSide: BorderSide.none),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 22),
                  child: Wrap(spacing: 8, runSpacing: 8, children: [
                    for (final (filter, label) in [
                      (_Filter.all, tr('All')),
                      (_Filter.diseased, tr('Diseased')),
                      (_Filter.clear, tr('Clear')),
                    ])
                      PillTab(label,
                          selected: _filter == filter,
                          onTap: () => setState(() => _filter = filter)),
                  ]),
                ),
              ],
              if (shown.isEmpty)
                _message(context, tr('No scans match.'))
              else
                ..._groups(context, shown),
            ],
          ],
        )),
      ),
      if (selected != null)
        Container(
          decoration:
              BoxDecoration(border: Border(top: BorderSide(color: look.line))),
          padding: const EdgeInsets.fromLTRB(22, 12, 22, 34),
          child: BigButton(_deleting
                  ? tr('Deleting…')
                  : tr('Delete {n}', {'n': picked.length}),
              icon: Icons.delete_outline_rounded,
              kind: ButtonKind.danger,
              onTap:
                  picked.isEmpty || _deleting ? null : () => _delete(picked)),
        ),
    ]);
  }

  Widget _selectionBar(
          BuildContext context, int count, List<ScanSummary> shown) =>
      SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: Row(children: [
            IconButton(
              tooltip: tr('Stop selecting'),
              icon: const Icon(Icons.close_rounded),
              onPressed: () => setState(() => _selected = null),
            ),
            const SizedBox(width: 6),
            Expanded(
                child:
                    Text(tr('{n} selected', {'n': count}),
                    style: Look.of(context).title(22))),
            PillTab(tr('Select all'),
                onTap: () =>
                    setState(() => _selected = {for (final s in shown) s.id})),
          ]),
        ),
      );

  Widget _message(BuildContext context, String text) => Padding(
        padding: const EdgeInsets.all(22),
        child: Text(text,
            style: Look.of(context)
                .bodyText
                .copyWith(color: Look.of(context).muted)),
      );

  List<Widget> _groups(BuildContext context, List<ScanSummary> scans) {
    final groups = <String, List<ScanSummary>>{};
    for (final s in scans) {
      groups.putIfAbsent(historyGroup(s.time), () => []).add(s);
    }
    Widget tile(ScanSummary s) => ScanTile(
          s,
          selected: _selected?.contains(s.id),
          onTap: () =>
              _selected == null ? widget.onOpen(s.scan) : _toggle(s.id),
          onLongPress: () => _toggle(s.id),
        );
    return [
      for (final group in groups.entries) ...[
        Padding(
          padding: const EdgeInsets.fromLTRB(22, 18, 22, 12),
          child: Text(group.key, style: Look.of(context).section),
        ),
        for (var i = 0; i < group.value.length; i += 2)
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 0, 22, 14),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(child: tile(group.value[i])),
              const SizedBox(width: 14),
              Expanded(
                  child: i + 1 < group.value.length
                      ? tile(group.value[i + 1])
                      : const SizedBox()),
            ]),
          ),
      ],
    ];
  }
}
