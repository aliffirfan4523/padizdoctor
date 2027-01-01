import '../../../core/l10n/tr.dart';
import 'package:flutter/material.dart';

import '../../../core/theme/look.dart';
import '../../../core/utils/scan_image.dart';
import '../../../core/utils/scan_time.dart';
import '../services/scan_summary.dart';

/// A scan's photo, cut to fill the space it is given.
class ScanPhoto extends StatelessWidget {
  final String photo;
  final double radius;
  const ScanPhoto(this.photo, {super.key, this.radius = 22});

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    final empty = ColoredBox(
        color: look.chip, child: Icon(Icons.image_rounded, color: look.muted));
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: photo.isEmpty
          ? empty
          : Image(
              image: ResizeImage(scanImageProvider(photo),
                  width: 480, height: 480, policy: ResizeImagePolicy.fit),
              fit: BoxFit.cover,
              excludeFromSemantics: true,
              errorBuilder: (_, __, ___) => empty),
    );
  }
}

/// Square photo with the match on it, and the name and time below.
/// [selected] is null outside selection.
class ScanTile extends StatelessWidget {
  final ScanSummary scan;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;
  final bool? selected;
  const ScanTile(this.scan,
      {super.key, required this.onTap, this.onLongPress, this.selected});

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    return Semantics(
      button: true,
      selected: selected,
      child: InkWell(
        onTap: onTap,
        onLongPress: onLongPress,
        borderRadius: BorderRadius.circular(22),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          AspectRatio(
            aspectRatio: 1,
            child: Stack(fit: StackFit.expand, children: [
              ScanPhoto(scan.photo),
              if (selected == true)
                DecoratedBox(
                    decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(color: look.green, width: 4))),
              if (selected == null)
                Positioned(
                  left: 10,
                  top: 10,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                        color: look.panel,
                        borderRadius: BorderRadius.circular(13)),
                    child: Text(scan.badge,
                        style: TextStyle(
                            fontFamily: Look.font,
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: scan.clear ? look.green : look.red)),
                  ),
                )
              else
                Positioned(
                  right: 10,
                  top: 10,
                  child: Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: selected! ? look.fill : Colors.black38,
                      border: Border.all(color: Colors.white, width: 2),
                    ),
                    child: selected!
                        ? const Icon(Icons.check_rounded,
                            size: 19, color: Colors.white)
                        : null,
                  ),
                ),
            ]),
          ),
          const SizedBox(height: 9),
          Text(scan.name,
              style: look.rowTitle.copyWith(fontSize: 16, height: 1.25)),
          const SizedBox(height: 2),
          if (scan.time != null)
            Text(shortScanTime(scan.time!), style: look.small(14)),
        ]),
      ),
    );
  }
}

/// Photo, name and time on one line.
class ScanRow extends StatelessWidget {
  final ScanSummary scan;
  final VoidCallback onTap;
  const ScanRow(this.scan, {super.key, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    final time = scan.time == null ? '' : shortScanTime(scan.time!);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 7),
        child: Row(children: [
          SizedBox.square(
              dimension: 68, child: ScanPhoto(scan.photo, radius: 18)),
          const SizedBox(width: 14),
          Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(scan.clear ? tr('No disease detected') : scan.name,
                  style: look.rowTitle),
              const SizedBox(height: 2),
              Text(
                  scan.clear
                      ? time
                      : tr('{n}% match, {time}',
                          {'n': scan.findings.first.percent, 'time': time}),
                  style: look.small(14)),
            ]),
          ),
          Icon(Icons.chevron_right_rounded, color: look.muted),
        ]),
      ),
    );
  }
}
