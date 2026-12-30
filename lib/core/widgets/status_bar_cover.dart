import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/look.dart';

/// Puts a plain strip behind the clock once [child] has scrolled, so that the
/// page's text doesn't run into it. At the top the photo still fills that space.
class StatusBarCover extends StatefulWidget {
  final Widget child;
  final bool enabled;
  const StatusBarCover({super.key, required this.child, this.enabled = true});

  @override
  State<StatusBarCover> createState() => _StatusBarCoverState();
}

class _StatusBarCoverState extends State<StatusBarCover> {
  bool _scrolled = false;

  bool _follow(ScrollMetrics metrics, int depth) {
    if (depth == 0 && metrics.axis == Axis.vertical) {
      final scrolled = metrics.pixels > 8;
      if (scrolled != _scrolled) setState(() => _scrolled = scrolled);
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Stack(children: [
      NotificationListener<ScrollNotification>(
        onNotification: (n) => _follow(n.metrics, n.depth),
        child: widget.child,
      ),
      if (_scrolled && widget.enabled)
        Positioned(
          left: 0,
          right: 0,
          top: 0,
          height: MediaQuery.paddingOf(context).top,
          child: AnnotatedRegion<SystemUiOverlayStyle>(
            value:
                dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
            child: ColoredBox(color: look.panel),
          ),
        ),
    ]);
  }
}
