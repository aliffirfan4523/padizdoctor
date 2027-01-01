import 'package:flutter/material.dart';

import '../../../core/l10n/tr.dart';
import '../../../core/services/local_scan_store.dart';
import '../../../core/theme/look.dart';
import '../../../core/utils/crop_stage.dart';
import '../../../core/widgets/look_widgets.dart';
import '../../../core/widgets/status_bar_cover.dart';
import '../../../core/widgets/tab_page.dart';
import '../../../model/field.dart';
import '../../user/services/scan_summary.dart';
import '../../user/widgets/scan_tile.dart';
import 'field_sheets.dart';

void openFields(BuildContext context, String userId) => Navigator.push(
    context, MaterialPageRoute(builder: (_) => FieldsScreen(userId: userId)));

/// A scan on this phone in the shape the scan lists use.
Map<String, dynamic> _listItem(Map<String, dynamic> scan) =>
    {...scan, 'record_id': scan['record']['image_id']};

int _scanCount(FarmRecords records, Field field) =>
    records.scans.where((s) => s['record']['field_id'] == field.id).length;

String _scansText(int n) => n == 1 ? tr('1 scan') : tr('{n} scans', {'n': n});

/// All of a user's fields.
class FieldsScreen extends StatefulWidget {
  final String userId;
  final LocalScanStore? store;
  const FieldsScreen({super.key, required this.userId, this.store});

  @override
  State<FieldsScreen> createState() => _FieldsScreenState();
}

class _FieldsScreenState extends State<FieldsScreen> {
  LocalScanStore get _store => widget.store ?? LocalScanStore.instance;
  late final _records = _store.watchRecords(widget.userId);

  @override
  Widget build(BuildContext context) => Scaffold(
        body: StatusBarCover(
          child: StreamBuilder<FarmRecords>(
            stream: _records,
            builder: (context, snapshot) {
              final records = snapshot.data;
              final look = Look.of(context);
              return ListView(
                padding: EdgeInsets.only(
                    bottom: 34 + MediaQuery.paddingOf(context).bottom),
                children: [
                  TabHeader(tr('My fields'),
                      action: PhotoButton(Icons.close_rounded, tr('Close'),
                          () => Navigator.pop(context))),
                  if (records != null) ...[
                    if (records.fields.isEmpty)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(22, 8, 22, 18),
                        child: Text(
                            tr('Add your plots here. Then put each scan under '
                                'its plot, to see what was found there and '
                                'how old the crop was.'),
                            style: look.bodyText),
                      ),
                    for (final field in records.fields)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(22, 0, 22, 10),
                        child: LinkRow(
                          icon: Icons.grass_rounded,
                          title: field.name,
                          subtitle: '${fieldStage(field)}\n'
                              '${_scansText(_scanCount(records, field))}',
                          onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                  builder: (_) => FieldScreen(
                                      userId: widget.userId,
                                      fieldId: field.id,
                                      store: widget.store))),
                        ),
                      ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(22, 8, 22, 0),
                      child: BigButton(tr('Add a field'),
                          icon: Icons.add_rounded,
                          onTap: () =>
                              editField(context, widget.userId, store: _store)),
                    ),
                  ],
                ],
              );
            },
          ),
        ),
      );
}

/// One field: its crop's age and every scan made there.
class FieldScreen extends StatefulWidget {
  final String userId, fieldId;
  final LocalScanStore? store;
  const FieldScreen(
      {super.key, required this.userId, required this.fieldId, this.store});

  @override
  State<FieldScreen> createState() => _FieldScreenState();
}

class _FieldScreenState extends State<FieldScreen> {
  LocalScanStore get _store => widget.store ?? LocalScanStore.instance;
  late final _records = _store.watchRecords(widget.userId);

  Future<void> _delete(Field field) async {
    final sure = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(tr('Delete this field?')),
        content: Text(tr('Its scans are kept.')),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(tr('Cancel'))),
          TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(tr('Delete'))),
        ],
      ),
    );
    if (sure != true || !mounted) return;
    Navigator.pop(context);
    await _store.deleteField(widget.userId, field.id);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(),
        body: StreamBuilder<FarmRecords>(
          stream: _records,
          builder: (context, snapshot) {
            final records = snapshot.data;
            final field = records?.fields
                .where((f) => f.id == widget.fieldId)
                .firstOrNull;
            if (records == null || field == null) return const SizedBox();
            final look = Look.of(context);
            final day = cropDay(field.sown, DateTime.now());
            final scans = [
              for (final s in records.scans)
                if (s['record']['field_id'] == field.id) s
            ];
            return ListView(
              padding: EdgeInsets.fromLTRB(
                  22, 0, 22, 34 + MediaQuery.paddingOf(context).bottom),
              children: [
                Text(field.name, style: look.title(30)),
                const SizedBox(height: 6),
                Text(fieldStage(field), style: look.bodyText),
                if (day != null) ...[
                  const SizedBox(height: 10),
                  Text(CropStage.of(day).advice,
                      style: look.bodyText.copyWith(color: look.muted)),
                ],
                const SizedBox(height: 18),
                BigButton(tr('Change name or sowing date'),
                    icon: Icons.edit_rounded,
                    kind: ButtonKind.soft,
                    onTap: () => editField(context, widget.userId,
                        field: field, store: _store)),
                const SizedBox(height: 22),
                Text(tr('Scans here'), style: look.section),
                const SizedBox(height: 6),
                if (scans.isEmpty)
                  Text(
                      tr('None yet. Open a scan and choose this field for it.'),
                      style: look.bodyText.copyWith(color: look.muted)),
                for (final scan in scans)
                  ScanRow(ScanSummary(_listItem(scan)),
                      onTap: () =>
                          openScan(context, widget.userId, _listItem(scan))),
                const SizedBox(height: 22),
                TextButton(
                  onPressed: () => _delete(field),
                  style: TextButton.styleFrom(foregroundColor: look.red),
                  child: Text(tr('Delete field')),
                ),
              ],
            );
          },
        ),
      );
}
