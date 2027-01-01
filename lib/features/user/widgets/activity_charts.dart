import '../../../core/l10n/tr.dart';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/look.dart';
import '../../../core/utils/disease_info.dart';
import '../../../core/utils/format_Name.dart';
import '../services/scan_summary.dart';

/// The fixed colour of a disease (or `clear`) in the charts.
Color chartColor(String id, Brightness brightness) {
  final dark = brightness == Brightness.dark;
  return switch (id) {
    'rice_blast' => Color(dark ? 0xFFC93A32 : 0xFFE0483E),
    'brown_spot' => Color(dark ? 0xFFC58B12 : 0xFFE8920C),
    'bacterial_leaf_blight' => Color(dark ? 0xFF4A8AE6 : 0xFF3B7DDD),
    'leaf_scald' => Color(dark ? 0xFFC2409A : 0xFF9B4FC4),
    'clear' => Color(dark ? 0xFF45B07A : 0xFF2E9E4F),
    _ => const Color(0xFF7C8B7D),
  };
}

String chartName(String id) =>
    id == 'clear' ? tr('No disease') : diseaseGuide(id)?.name ?? formatName(id);

typedef ChartBar = ({String label, Map<String, int> counts});

/// The last seven days, oldest first; or the last four weeks.
List<ChartBar> chartBars(List<ScanSummary> scans,
    {required bool month, DateTime? now}) {
  now ??= DateTime.now();
  final today = DateTime.utc(now.year, now.month, now.day);
  final bars = month ? 4 : 7;
  final size = month ? 7 : 1; // Days in one bar.
  final counts = List.generate(bars, (_) => <String, int>{});
  for (final s in scans) {
    final time = s.time;
    if (time == null) continue;
    final ago =
        today.difference(DateTime.utc(time.year, time.month, time.day)).inDays;
    if (ago < 0 || ago >= bars * size) continue;
    final bar = counts[bars - 1 - ago ~/ size];
    for (final id in s.clear ? ['clear'] : s.findings.map((f) => f.id)) {
      bar[id] = (bar[id] ?? 0) + 1;
    }
  }
  return [
    for (var i = 0; i < bars; i++)
      (
        label: month
            // The first day of each week.
            ? DateFormat('d MMM')
                .format(today.subtract(Duration(days: (bars - i) * 7 - 1)))
            : DateFormat.E()
                .format(today.subtract(Duration(days: bars - 1 - i))),
        counts: counts[i],
      ),
  ];
}

class ResultBars extends StatelessWidget {
  final List<ChartBar> bars;
  const ResultBars(this.bars, {super.key});

  static const _height = 150.0;

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    final brightness = Theme.of(context).brightness;
    final totals = [
      for (final b in bars) b.counts.values.fold(0, (a, c) => a + c)
    ];
    final highest = max(3, totals.fold(0, max));

    return Column(children: [
      SizedBox(
        height: _height,
        child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          for (final (i, bar) in bars.indexed)
            Expanded(
              child: Semantics(
                label: tr('{label}: {n} results',
                    {'label': bar.label, 'n': totals[i]}),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    if (totals[i] > 0)
                      Text('${totals[i]}',
                          textScaler: TextScaler.noScaling,
                          style: look.small(12)),
                    const SizedBox(height: 3),
                    ClipRRect(
                      borderRadius:
                          const BorderRadius.vertical(top: Radius.circular(6)),
                      child: Column(children: [
                        for (final (n, entry) in bar.counts.entries.indexed)
                          Container(
                            width: 22,
                            height: entry.value / highest * (_height - 24),
                            margin: EdgeInsets.only(top: n == 0 ? 0 : 2),
                            color: chartColor(entry.key, brightness),
                          ),
                      ]),
                    ),
                  ],
                ),
              ),
            ),
        ]),
      ),
      Divider(height: 1, color: look.line),
      const SizedBox(height: 6),
      Row(children: [
        for (final bar in bars)
          Expanded(
              child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(bar.label, style: look.small(13)))),
      ]),
    ]);
  }
}

class Dot extends StatelessWidget {
  final Color color;
  const Dot(this.color, {super.key});

  @override
  Widget build(BuildContext context) => Container(
        width: 11,
        height: 11,
        decoration: BoxDecoration(shape: BoxShape.circle, color: color),
      );
}

/// Ring showing each disease's share, with the legend beside it.
class FoundRing extends StatelessWidget {
  final Map<String, int> found;
  const FoundRing(this.found, {super.key});

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    final brightness = Theme.of(context).brightness;
    final total = found.values.fold(0, (a, c) => a + c);
    String share(int count) {
      final percent = count * 100 / max(total, 1);
      return '${percent.toStringAsFixed(percent == percent.round() ? 0 : 1)}%';
    }

    final ring = SizedBox.square(
      dimension: 126,
      child: CustomPaint(
        painter: _Ring([
          for (final e in found.entries)
            (e.value / max(total, 1), chartColor(e.key, brightness))
        ]),
        child: Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text('$total',
                textScaler: TextScaler.noScaling, style: look.title(24)),
            Text(total == 1 ? tr('result') : tr('results'),
                textScaler: TextScaler.noScaling, style: look.small(13)),
          ]),
        ),
      ),
    );
    final legend = Column(children: [
      for (final e in found.entries)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 3),
          child: Row(children: [
            Dot(chartColor(e.key, brightness)),
            const SizedBox(width: 8),
            Expanded(
                child: Text(chartName(e.key),
                    style: look.small(14).copyWith(color: look.text))),
            const SizedBox(width: 6),
            Text(share(e.value), style: look.rowTitle.copyWith(fontSize: 14)),
          ]),
        ),
    ]);
    // Large text needs the whole width for the legend.
    if (MediaQuery.textScalerOf(context).scale(10) > 12.5) {
      return Column(children: [ring, const SizedBox(height: 14), legend]);
    }
    return Row(children: [
      ring,
      const SizedBox(width: 18),
      Expanded(child: legend),
    ]);
  }
}

class _Ring extends CustomPainter {
  final List<(double, Color)> parts;
  _Ring(this.parts);

  @override
  void paint(Canvas canvas, Size size) {
    const width = 28.0;
    final box = (Offset.zero & size).deflate(width / 2);
    final gap = parts.length > 1 ? .03 : 0.0;
    var start = -pi / 2;
    for (final (share, color) in parts) {
      final sweep = share * 2 * pi;
      canvas.drawArc(
          box,
          start + gap / 2,
          max(sweep - gap, .01),
          false,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = width
            ..color = color);
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(_Ring old) => true;
}
