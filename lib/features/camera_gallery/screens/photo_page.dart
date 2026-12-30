import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/look.dart';

/// A photo that fills the space above a white panel.
class PhotoPage extends StatelessWidget {
  final Widget Function(double height) photo;
  final List<Widget> panel;
  const PhotoPage({super.key, required this.photo, required this.panel});

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light,
        child: Scaffold(
          backgroundColor: Look.of(context).panel,
          body: LayoutBuilder(
            builder: (context, screen) => Column(children: [
              Expanded(
                child: LayoutBuilder(
                    builder: (context, box) => photo(box.maxHeight)),
              ),
              ConstrainedBox(
                // Leaves part of the photo visible with large text.
                constraints: BoxConstraints(maxHeight: screen.maxHeight * .65),
                child: SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(
                      22, 0, 22, 24 + MediaQuery.paddingOf(context).bottom),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: panel),
                ),
              ),
            ]),
          ),
        ),
      );
}

/// Round icon with a word below it.
class ToolButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final double size;
  final VoidCallback? onTap;
  const ToolButton(this.icon, this.label, this.onTap,
      {super.key, this.size = 48});

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    return Semantics(
      button: true,
      enabled: onTap != null,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Opacity(
          opacity: onTap == null ? .45 : 1,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(
              width: size,
              height: size,
              decoration:
                  BoxDecoration(shape: BoxShape.circle, color: look.paleGreen),
              child: Icon(icon, size: size * .52, color: look.green),
            ),
            const SizedBox(height: 6),
            Text(label,
                textAlign: TextAlign.center,
                style: look.small(14).copyWith(
                    color: look.text,
                    fontWeight: FontWeight.w600,
                    height: 1.2)),
          ]),
        ),
      ),
    );
  }
}
