import '../l10n/tr.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/look.dart';
import 'form_page.dart';
import 'look_widgets.dart';

/// The field photo with a round picture sitting on the edge of the panel.
class AvatarHeader extends StatelessWidget {
  final Widget avatar;
  const AvatarHeader(this.avatar, {super.key});

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    final top = MediaQuery.paddingOf(context).top;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Stack(children: [
        Column(children: [
          PhotoHeader(minHeight: 180 + top),
          const SizedBox(height: 26),
        ]),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: Center(
            child: Container(
              width: 108,
              height: 108,
              padding: const EdgeInsets.all(6),
              decoration:
                  BoxDecoration(shape: BoxShape.circle, color: look.panel),
              child: avatar,
            ),
          ),
        ),
        if (Navigator.of(context).canPop())
          Positioned(
            left: 16,
            top: top + 12,
            child: PhotoButton(Icons.arrow_back_rounded, tr('Back'),
                () => Navigator.maybePop(context)),
          ),
      ]),
    );
  }
}

/// A row in Settings: an icon, what it is, and what it says now.
class SettingRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback? onTap;
  final Widget? trailing;
  final bool danger;
  const SettingRow(
      {super.key,
      required this.icon,
      required this.title,
      this.subtitle,
      this.onTap,
      this.trailing,
      this.danger = false});

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 9),
        child: Row(children: [
          IconDisc(icon,
              size: 40,
              color: danger ? look.red : null,
              background: danger ? look.red.withValues(alpha: .1) : null),
          const SizedBox(width: 14),
          Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title,
                  style: look.rowTitle.copyWith(
                      fontSize: 16, color: danger ? look.red : look.text)),
              if (subtitle != null) Text(subtitle!, style: look.small(13)),
            ]),
          ),
          trailing ??
              (danger || onTap == null
                  ? const SizedBox()
                  : Icon(Icons.chevron_right_rounded, color: look.muted)),
        ]),
      ),
    );
  }
}
