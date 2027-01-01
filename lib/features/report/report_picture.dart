import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../core/l10n/tr.dart';
import '../../core/theme/look.dart';
import 'scan_report.dart';

/// A scan as one tall picture, made to be read in a chat such as WhatsApp.
/// Always in the light theme and the same size on every phone.
class ReportPicture extends StatelessWidget {
  static const width = 720.0;

  final ScanReport report;

  /// From `markedPhoto`, or null when the photo cannot be read.
  final Uint8List? photo;
  const ReportPicture(this.report, {super.key, this.photo});

  @override
  Widget build(BuildContext context) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: TextScaler.noScaling),
        child: Theme(
          data: Look.theme(Brightness.light),
          child: Builder(builder: (context) => _sheet(Look.of(context))),
        ),
      );

  Widget _sheet(Look look) {
    final body = look.bodyText.copyWith(fontSize: 22);
    return Container(
      width: width,
      color: look.panel,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            color: look.fill,
            padding: const EdgeInsets.fromLTRB(32, 24, 32, 24),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('PadizDoctor',
                  style: look.title(22).copyWith(color: Colors.white70)),
              const SizedBox(height: 4),
              Text(tr('Padi leaf report'),
                  style: look.title(36).copyWith(color: Colors.white)),
            ]),
          ),
          if (photo case final photo?)
            ColoredBox(
              color: Look.photoBackground,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 620),
                child: Image.memory(photo,
                    width: width, fit: BoxFit.contain, gaplessPlayback: true),
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(32, 28, 32, 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (report.diseases.isEmpty) ...[
                  Text(report.result, style: look.title(38)),
                  const SizedBox(height: 10),
                  Text(ScanReport.noneFound, style: body),
                ],
                for (final disease in report.diseases) ...[
                  Row(children: [
                    Container(
                      width: 24,
                      height: 24,
                      margin: const EdgeInsets.only(right: 12),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(7),
                        border:
                            Border.all(color: markColor(disease.id), width: 5),
                      ),
                    ),
                    Expanded(child: Text(disease.name, style: look.title(36))),
                  ]),
                  const SizedBox(height: 4),
                  Text(ScanReport.matchLine(disease), style: look.small(20)),
                  const SizedBox(height: 14),
                  if (disease.organic.isNotEmpty)
                    _advice(look, tr('Organic method'), disease.organic),
                  if (disease.chemical.isNotEmpty)
                    _advice(look, tr('Chemical method'), disease.chemical),
                  const SizedBox(height: 12),
                ],
                const SizedBox(height: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
                  decoration: BoxDecoration(
                      color: look.paleGreen,
                      borderRadius: BorderRadius.circular(24)),
                  child: Column(children: [
                    for (final (label, value) in report.facts)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            SizedBox(
                                width: 170,
                                child: Text(label,
                                    style: body.copyWith(color: look.muted))),
                            Expanded(
                                child: Text(value,
                                    style: body.copyWith(
                                        color: look.text,
                                        fontWeight: FontWeight.w700))),
                          ],
                        ),
                      ),
                  ]),
                ),
                const SizedBox(height: 16),
                Text(ScanReport.warning,
                    style: body.copyWith(fontSize: 19, color: look.warnText)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _advice(Look look, String title, String text) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: look.rowTitle.copyWith(fontSize: 22)),
          Text(text, style: look.bodyText.copyWith(fontSize: 21)),
        ]),
      );
}
