import '../../../core/l10n/tr.dart';
import 'package:flutter/material.dart';

import '../../../core/theme/look.dart';
import '../../../core/utils/disease_info.dart';
import '../../../core/widgets/look_widgets.dart';
import '../../camera_gallery/screens/scan_tips.dart';

void openGuide(BuildContext context, [DiseaseGuide? guide]) => Navigator.push(
    context,
    MaterialPageRoute(
        builder: (_) => guide == null
            ? const GuideListScreen()
            : GuideScreen(guide: guide)));

// The design shows a leaf photo for each disease. Those photos can't be
// shipped until their usage rights are known, so these pages are text only.
class GuidePage extends StatelessWidget {
  final List<Widget> children;
  const GuidePage({super.key, required this.children});

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    return Scaffold(
      backgroundColor: look.panel,
      body: SafeArea(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 4),
            child: IconButton(
              tooltip: tr('Back'),
              icon: const Icon(Icons.arrow_back_rounded),
              onPressed: () => Navigator.pop(context),
              style: IconButton.styleFrom(
                  fixedSize: const Size.square(44),
                  backgroundColor: look.chip,
                  foregroundColor: look.text),
            ),
          ),
          Expanded(
            child: ListView(
                padding: const EdgeInsets.fromLTRB(22, 10, 22, 28),
                children: children),
          ),
        ]),
      ),
    );
  }
}

class GuideListScreen extends StatelessWidget {
  const GuideListScreen({super.key});

  @override
  Widget build(BuildContext context) => GuidePage(children: [
        Text(tr('Which one looks like your leaf?'),
            style: Look.of(context).title(31)),
        const SizedBox(height: 18),
        for (final guide in diseaseGuides)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: LinkRow(
              icon: Icons.grass_rounded,
              title: guide.name,
              subtitle: guide.look,
              onTap: () => openGuide(context, guide),
            ),
          ),
      ]);
}

class GuideScreen extends StatelessWidget {
  final DiseaseGuide guide;
  const GuideScreen({super.key, required this.guide});

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    Widget heading(String text) => Padding(
        padding: const EdgeInsets.only(top: 24, bottom: 10),
        child: Text(text, style: look.section.copyWith(fontSize: 20)));
    Widget method(IconData icon, Color color, String text) => Row(children: [
          IconDisc(icon, size: 40, color: color, background: look.panel),
          const SizedBox(width: 12),
          Text(text, style: look.rowTitle),
        ]);

    return GuidePage(children: [
      Text(guide.name, style: look.title(32)),
      const SizedBox(height: 8),
      Text(guide.description, style: look.bodyText),
      heading(tr('Symptoms')),
      BulletList(guide.symptoms),
      heading(tr('What helps it spread')),
      BulletList(guide.spread, color: look.warnIcon),
      const SizedBox(height: 24),
      Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
            color: look.softBlock, borderRadius: BorderRadius.circular(24)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(tr('What to do'), style: look.section.copyWith(fontSize: 20)),
          const SizedBox(height: 14),
          method(Icons.spa_rounded, look.green, tr('Organic method')),
          const SizedBox(height: 14),
          BulletList(guide.care),
          const SizedBox(height: 14),
          method(Icons.science_rounded, look.blue, tr('Chemical method')),
          const SizedBox(height: 14),
          Text(guide.chemical, style: look.bodyText),
        ]),
      ),
      heading(tr('Easy to confuse with')),
      for (final other in guide.confusedWith.entries)
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: LinkRow(
            icon: Icons.grass_rounded,
            title: diseaseGuide(other.key)!.name,
            subtitle: other.value,
            onTap: () => openGuide(context, diseaseGuide(other.key)),
          ),
        ),
      const SizedBox(height: 12),
      Text(tr('Sources: {s}.', {'s': guide.source}), style: look.small(14)),
      const SizedBox(height: 24),
      BigButton(tr('Scan a leaf'),
          icon: Icons.center_focus_strong_rounded,
          onTap: () => startScan(context)),
    ]);
  }
}
