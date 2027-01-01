import 'package:cloud_firestore/cloud_firestore.dart' show Timestamp;
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/l10n/tr.dart';
import '../../../core/services/local_scan_store.dart';
import '../../../core/services/reminders.dart';
import '../../../core/theme/look.dart';
import '../../../core/utils/crop_stage.dart';
import '../../../core/utils/follow_up.dart';
import '../../../core/widgets/look_widgets.dart';
import '../../../model/field.dart';
import '../../camera_gallery/screens/scan_tips.dart';
import '../../fields/screens/field_sheets.dart';
import '../screens/compare_screen.dart';

/// On a result: the field the scan was made in, and checking the spot again.
class ScanRecordSection extends StatefulWidget {
  final String userId, scanId;
  final LocalScanStore? store;
  const ScanRecordSection(
      {super.key, required this.userId, required this.scanId, this.store});

  @override
  State<ScanRecordSection> createState() => _ScanRecordSectionState();
}

class _ScanRecordSectionState extends State<ScanRecordSection> {
  LocalScanStore get _store => widget.store ?? LocalScanStore.instance;
  late final _records = _store.watchRecords(widget.userId);

  Future<void> _chooseField(List<Field> fields, String? current) async {
    final choice =
        await pickField(context, widget.userId, fields, current, store: _store);
    if (choice == null) return;
    await _store
        .updateRecord(widget.userId, widget.scanId, {'field_id': choice.id});
  }

  Future<void> _remind(int days, Field? field) async {
    final due = DateTime.now().add(Duration(days: days));
    await _store.updateRecord(
        widget.userId, widget.scanId, {'remind_at': Timestamp.fromDate(due)});
    final shown = await Reminders.instance.schedule(
        widget.scanId,
        due,
        field == null
            ? tr('Scan the same spot to see if it is spreading.')
            : tr('Scan the same spot in {field} to see if it is spreading.',
                {'field': field.name}));
    if (!shown && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(tr('Notifications are off. The home screen will '
              'still show when to check.'))));
    }
  }

  Future<void> _stopReminder() async {
    await _store
        .updateRecord(widget.userId, widget.scanId, {'remind_at': null});
    await Reminders.instance.cancel(widget.scanId);
  }

  @override
  Widget build(BuildContext context) => StreamBuilder<FarmRecords>(
        stream: _records,
        builder: (context, snapshot) {
          final records = snapshot.data;
          final scan = records?.scans
              .where((s) => scanId(s) == widget.scanId)
              .firstOrNull;
          if (records == null || scan == null) return const SizedBox();
          return _section(context, records, scan);
        },
      );

  Widget _section(
      BuildContext context, FarmRecords records, Map<String, dynamic> scan) {
    final look = Look.of(context);
    final field = records.fields
        .where((f) => f.id == scan['record']['field_id'])
        .firstOrNull;
    final time = scanTime(scan);
    final day = time == null ? null : cropDay(field?.sown, time);
    final earlier = records.scans
        .where((s) => scanId(s) == scan['record']['follow_up_of'])
        .firstOrNull;
    // Newest first, so this is the latest look at the spot.
    final later = records.scans
        .where((s) => s['record']['follow_up_of'] == widget.scanId)
        .firstOrNull;
    final due = remindAt(scan);

    Widget compare(Map<String, dynamic> a, Map<String, dynamic> b) => LinkRow(
          icon: Icons.compare_rounded,
          title: tr('Compare the two scans'),
          subtitle: tr('{first} and {second}', {
            'first': DateFormat('d MMM').format(scanTime(a)!),
            'second': DateFormat('d MMM').format(scanTime(b)!),
          }),
          onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                  builder: (_) => CompareScreen(earlier: a, later: b))),
        );

    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LinkRow(
            icon: Icons.grass_rounded,
            title: field?.name ?? tr('Add to a field'),
            subtitle: field == null
                ? tr('Keep a record for each plot')
                : day == null
                    ? tr('Field')
                    : '${tr('Day {n}', {'n': day})}, '
                        '${CropStage.of(day).title}',
            onTap: () => _chooseField(records.fields, field?.id),
          ),
          if (day != null) ...[
            const SizedBox(height: 10),
            Text(CropStage.of(day).advice, style: look.small()),
          ],
          if (earlier != null) ...[
            const SizedBox(height: 10),
            compare(earlier, scan),
          ],
          const SizedBox(height: 18),
          Text(tr('Check this spot again'), style: look.rowTitle),
          const SizedBox(height: 8),
          if (later != null)
            compare(scan, later)
          else ...[
            if (due == null) ...[
              Text(tr('Remind me in'), style: look.small()),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  for (final days in const [3, 5, 7])
                    PillTab(tr('{n} days', {'n': days}),
                        onTap: () => _remind(days, field)),
                ],
              ),
            ] else
              Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                      '${checkWhen(due)}, '
                      '${DateFormat('d MMM').format(due)}',
                      style: look.small()),
                  PillTab(tr('Remove reminder'), onTap: _stopReminder),
                ],
              ),
            const SizedBox(height: 10),
            BigButton(tr('Scan this spot again'),
                icon: Icons.center_focus_strong_rounded,
                kind: ButtonKind.soft,
                onTap: () => startScan(context, followUpOf: widget.scanId)),
          ],
        ],
      ),
    );
  }
}
