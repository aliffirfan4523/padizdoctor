import '../l10n/tr.dart';
import 'package:flutter/material.dart';

import '../theme/look.dart';

/// Rounded top of the white panel. Put it at the bottom of the photo, right
/// above the panel.
class PanelTop extends StatelessWidget {
  const PanelTop({super.key});
  static const height = 32.0;

  @override
  Widget build(BuildContext context) => Positioned(
        left: 0,
        right: 0,
        bottom: -1, // Hides the hairline between the photo and the panel.
        height: height + 1,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: Look.of(context).panel,
            borderRadius:
                const BorderRadius.vertical(top: Radius.circular(height)),
          ),
        ),
      );
}

/// Round see-through button on top of a photo.
class PhotoButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  const PhotoButton(this.icon, this.label, this.onTap, {super.key});

  @override
  Widget build(BuildContext context) => IconButton(
        icon: Icon(icon, size: 24),
        tooltip: label,
        onPressed: onTap,
        style: IconButton.styleFrom(
          fixedSize: const Size.square(44),
          minimumSize: const Size.square(44),
          padding: EdgeInsets.zero,
          backgroundColor: Colors.black45,
          foregroundColor: Colors.white,
          disabledForegroundColor: Colors.white60,
          disabledBackgroundColor: Colors.black45,
        ),
      );
}

/// Buttons over the top of a photo, below the status bar.
class PhotoTopBar extends StatelessWidget {
  final Widget leading;
  final List<Widget> actions;
  const PhotoTopBar(
      {super.key, required this.leading, this.actions = const []});

  static double bottomOf(BuildContext context) =>
      MediaQuery.paddingOf(context).top + 64;

  @override
  Widget build(BuildContext context) => Positioned(
        left: 16,
        right: 16,
        top: MediaQuery.paddingOf(context).top + 12,
        child: Row(children: [
          leading,
          const Spacer(),
          for (final a in actions) ...[const SizedBox(width: 10), a],
        ]),
      );
}

enum ButtonKind { main, soft, danger }

class BigButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final VoidCallback? onTap;
  final ButtonKind kind;
  const BigButton(this.label,
      {super.key, this.icon, required this.onTap, this.kind = ButtonKind.main});

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    final (background, ink) = switch (kind) {
      ButtonKind.main => (look.fill, Colors.white),
      ButtonKind.soft => (look.paleGreen, look.green),
      ButtonKind.danger => (Look.deleteFill, Colors.white),
    };
    return FilledButton(
      onPressed: onTap,
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(54),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
        backgroundColor: background,
        foregroundColor: ink,
        shape: const StadiumBorder(),
        textStyle: const TextStyle(
            fontFamily: Look.font, fontSize: 17, fontWeight: FontWeight.w700),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 23),
            const SizedBox(width: 10)
          ],
          Flexible(child: Text(label, textAlign: TextAlign.center)),
        ],
      ),
    );
  }
}

class IconDisc extends StatelessWidget {
  final IconData icon;
  final double size;
  final Color? color, background;
  const IconDisc(this.icon,
      {super.key, this.size = 44, this.color, this.background});

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
          shape: BoxShape.circle, color: background ?? look.paleGreen),
      child: Icon(icon, size: size * .52, color: color ?? look.green),
    );
  }
}

/// Pale green row that opens another page.
class LinkRow extends StatelessWidget {
  final IconData icon;
  final String title, subtitle;
  final VoidCallback onTap;
  const LinkRow(
      {super.key,
      required this.icon,
      required this.title,
      required this.subtitle,
      required this.onTap});

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    return Material(
      color: look.paleGreen,
      borderRadius: BorderRadius.circular(22),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          child: Row(children: [
            IconDisc(icon, background: look.panel),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: look.rowTitle),
                  const SizedBox(height: 2),
                  Text(subtitle, style: look.small(14)),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: look.green),
          ]),
        ),
      ),
    );
  }
}

class PillTab extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const PillTab(this.label,
      {super.key, this.selected = false, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    return Semantics(
      selected: selected,
      child: FilledButton(
        onPressed: onTap,
        style: FilledButton.styleFrom(
          minimumSize: const Size(44, 44),
          padding: const EdgeInsets.symmetric(horizontal: 18),
          backgroundColor: selected ? look.fill : look.chip,
          foregroundColor: selected ? Colors.white : look.muted,
          shape: const StadiumBorder(),
          textStyle: const TextStyle(
              fontFamily: Look.font, fontSize: 15, fontWeight: FontWeight.w700),
        ),
        child: Text(label),
      ),
    );
  }
}

class BulletList extends StatelessWidget {
  final List<String> lines;
  final Color? color;
  const BulletList(this.lines, {super.key, this.color});

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    return Column(children: [
      for (final (i, line) in lines.indexed)
        Padding(
          padding: EdgeInsets.only(top: i == 0 ? 0 : 10),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(
              width: 7,
              height: 7,
              margin: const EdgeInsets.only(top: 8, right: 12),
              decoration: BoxDecoration(
                  shape: BoxShape.circle, color: color ?? look.bullet),
            ),
            Expanded(child: Text(line, style: look.bodyText)),
          ]),
        ),
    ]);
  }
}

Future<bool> confirmDelete(BuildContext context, [int count = 1]) async {
  final look = Look.of(context);
  final answer = await showDialog<bool>(
    context: context,
    barrierColor: Colors.black54,
    builder: (context) => Dialog(
      backgroundColor: look.panel,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 26, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(count == 1
                ? tr('Delete this scan?')
                : tr('Delete {n} scans?', {'n': count}),
                style: look.section.copyWith(fontSize: 22)),
            const SizedBox(height: 12),
            Text(
                count == 1
                    ? tr('The scan and its photo will be removed. You cannot undo this.')
                    : tr('The scans and their photos will be removed. You cannot undo this.'),
                style: look.bodyText.copyWith(color: look.muted)),
            const SizedBox(height: 18),
            Row(children: [
              Expanded(
                  child: BigButton(tr('Cancel'),
                      kind: ButtonKind.soft,
                      onTap: () => Navigator.pop(context, false))),
              const SizedBox(width: 10),
              Expanded(
                  child: BigButton(tr('Delete'),
                      kind: ButtonKind.danger,
                      onTap: () => Navigator.pop(context, true))),
            ]),
          ],
        ),
      ),
    ),
  );
  return answer ?? false;
}
