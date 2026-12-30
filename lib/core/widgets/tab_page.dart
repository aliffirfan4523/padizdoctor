import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/look.dart';
import 'form_page.dart';
import 'look_widgets.dart';

/// The photo and title at the top of a menu page.
class TabHeader extends StatelessWidget {
  final String title;
  final Widget? action;
  const TabHeader(this.title, {super.key, this.action});

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: PhotoHeader(
        minHeight: 190 + top,
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(22, top + 68, 22, 46),
            child: Text(title,
                style:
                    Look.of(context).title(31).copyWith(color: Colors.white)),
          ),
        ],
        overlays: [
          if (action != null)
            Positioned(right: 16, top: top + 12, child: action!),
        ],
      ),
    );
  }
}

/// Shown where a list would be when there is nothing to list yet.
class EmptyState extends StatelessWidget {
  final IconData icon;
  final String title, text, button;
  final IconData? buttonIcon;
  final VoidCallback onTap;
  const EmptyState(
      {super.key,
      required this.icon,
      required this.title,
      required this.text,
      required this.button,
      this.buttonIcon,
      required this.onTap});

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(22, 40, 22, 40),
      child: Column(children: [
        IconDisc(icon, size: 76),
        const SizedBox(height: 14),
        Text(title, style: look.section, textAlign: TextAlign.center),
        const SizedBox(height: 10),
        Text(text,
            textAlign: TextAlign.center,
            style: look.bodyText.copyWith(color: look.muted)),
        const SizedBox(height: 30),
        BigButton(button, icon: buttonIcon, onTap: onTap),
      ]),
    );
  }
}
