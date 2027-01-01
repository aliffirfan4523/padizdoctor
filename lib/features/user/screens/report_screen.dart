import '../../../core/l10n/tr.dart';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:printing/printing.dart';

import '../../../core/theme/look.dart';
import '../../../core/widgets/form_page.dart';
import '../../../core/widgets/look_widgets.dart';
import '../../../model/MyActivityData.dart';
import '../services/report_service.dart';
import '../services/scan_summary.dart';

/// Makes a PDF of one month's scans.
class ReportScreen extends StatefulWidget {
  final List<ScanSummary> scans;
  final String? name;
  const ReportScreen({super.key, required this.scans, this.name});

  @override
  State<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends State<ReportScreen> {
  final _now = DateTime.now();
  late DateTime _month = DateTime(_now.year, _now.month);
  String? _progress; // Set while making the report.
  Uint8List? _pdf;
  int _run = 0; // Cancelling moves on to the next number.

  String get _file => 'PadizDoctor_${DateFormat('yyyy-MM').format(_month)}.pdf';

  Future<void> _make(ActivityData data) async {
    final run = ++_run;
    setState(() => _progress = tr('Starting…'));
    try {
      final pdf = await ReportService.buildReport(
        data,
        name: widget.name,
        month: _month,
        onProgress: (message) {
          if (mounted && run == _run) setState(() => _progress = message);
        },
        isCancelled: () => !mounted || run != _run,
      );
      if (mounted && run == _run) {
        setState(() {
          _progress = null;
          _pdf = pdf;
        });
      }
    } catch (e) {
      debugPrint('Report failed: $e');
      if (mounted && run == _run) {
        setState(() => _progress = null);
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(tr('Could not make the report.'))));
      }
    }
  }

  void _turn(int months) => setState(() {
        _month = DateTime(_month.year, _month.month + months);
        _pdf = null;
      });

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    final data = ActivityData([
      for (final s in widget.scans)
        if (s.time?.year == _month.year && s.time?.month == _month.month) s
    ]);
    final monthName = DateFormat.yMMMM().format(_month);
    final count = data.total;
    final what = count > ReportService.limit
        ? tr('your latest {limit} of {n} scans',
            {'limit': ReportService.limit, 'n': count})
        : count == 1
            ? tr('your 1 scan')
            : tr('your {n} scans', {'n': count});
    final current = _month.year == _now.year && _month.month == _now.month;

    Widget row(String label, Widget value) => Container(
          decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: look.line))),
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(children: [
            Text(label, style: look.bodyText.copyWith(color: look.muted)),
            const SizedBox(width: 12),
            Expanded(
                child: Align(alignment: Alignment.centerRight, child: value)),
          ]),
        );
    Widget text(String value) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Text(value,
              textAlign: TextAlign.right,
              style: look.rowTitle.copyWith(fontSize: 16)),
        );

    return FormPage(
      title: _pdf != null
          ? tr('Your report is ready')
          : _progress != null
              ? tr('Making your report')
              : tr('Save a report'),
      headerHeight: 265,
      children: [
        if (_progress != null) ...[
          const SizedBox(height: 12),
          const Center(child: CircularProgressIndicator()),
          const SizedBox(height: 16),
          Text(_progress!, textAlign: TextAlign.center, style: look.bodyText),
        ] else if (_pdf != null)
          Text(
              tr('{file} has {what} from {month}.',
                  {'file': _file, 'what': what, 'month': monthName}),
              style: look.bodyText)
        else ...[
          Text(
              count == 0
                  ? tr('No scans in {month}. Pick another month.',
                      {'month': monthName})
                  : tr(
                      'The PDF has {what} from {month}, with photos, results and what to do.',
                      {'what': what, 'month': monthName}),
              style: look.bodyText),
          const SizedBox(height: 12),
          row(
              tr('Month'),
              Row(mainAxisSize: MainAxisSize.min, children: [
                IconButton(
                    tooltip: tr('Previous month'),
                    icon: const Icon(Icons.chevron_left_rounded),
                    onPressed: () => _turn(-1)),
                Flexible(
                    child: FittedBox(
                        fit: BoxFit.scaleDown, child: text(monthName))),
                IconButton(
                    tooltip: tr('Next month'),
                    icon: const Icon(Icons.chevron_right_rounded),
                    onPressed: current ? null : () => _turn(1)),
              ])),
          row(tr('Scans'), text('$count')),
          if (widget.name?.trim().isNotEmpty ?? false)
            row(tr('Name on report'), text(widget.name!.trim())),
        ],
      ],
      footer: [
        const SizedBox(height: 16),
        if (_progress != null)
          BigButton(tr('Cancel'),
              kind: ButtonKind.soft,
              onTap: () => setState(() {
                    _run++;
                    _progress = null;
                  }))
        else if (_pdf != null) ...[
          BigButton(tr('Open or print'),
              icon: Icons.picture_as_pdf_rounded,
              onTap: () =>
                  Printing.layoutPdf(onLayout: (_) => _pdf!, name: _file)),
          const SizedBox(height: 10),
          BigButton(tr('Share or save'),
              kind: ButtonKind.soft,
              onTap: () => Printing.sharePdf(bytes: _pdf!, filename: _file)),
        ] else
          BigButton(tr('Make PDF'),
              icon: Icons.picture_as_pdf_rounded,
              onTap: count == 0 ? null : () => _make(data)),
      ],
    );
  }
}
