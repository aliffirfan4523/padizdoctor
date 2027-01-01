import '../../../core/l10n/tr.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/theme/look.dart';
import '../../../core/widgets/look_widgets.dart';
import 'gallery.dart';

const _seenKey = 'hasSeenCameraInstructions';

/// Opens the camera. The first time, it shows how to take a good photo.
/// With [followUpOf], the scan is saved as a new look at that earlier one.
Future<void> startScan(BuildContext context, {String? followUpOf}) async {
  final prefs = await SharedPreferences.getInstance();
  if (!context.mounted) return;
  if (!(prefs.getBool(_seenKey) ?? false)) {
    final go = await showScanTips(context, button: tr('Open camera'));
    if (!go || !context.mounted) return;
    await prefs.setBool(_seenKey, true);
    if (!context.mounted) return;
  }
  await Navigator.push(context,
      MaterialPageRoute(builder: (_) => GalleryPicker(followUpOf: followUpOf)));
}

/// Returns true when the person pressed the button.
Future<bool> showScanTips(BuildContext context,
    {required String button}) async {
  final look = Look.of(context);
  final pressed = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: look.panel,
    barrierColor: Colors.black.withValues(alpha: .6),
    shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(32))),
    builder: (context) =>
        ScanTips(button: button, onPressed: () => Navigator.pop(context, true)),
  );
  return pressed ?? false;
}

class ScanTips extends StatelessWidget {
  final String button;
  final VoidCallback onPressed;
  const ScanTips({super.key, required this.button, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    Widget tip(
            IconData icon, Color ink, Color back, String title, String text) =>
        Padding(
          padding: const EdgeInsets.only(bottom: 22),
          child: Row(children: [
            IconDisc(icon, size: 48, color: ink, background: back),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: look.rowTitle),
                  const SizedBox(height: 2),
                  Text(text, style: look.small()),
                ],
              ),
            ),
          ]),
        );
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(22, 30, 22, 26),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(tr('How to take a good scan'), style: look.title(25)),
            const SizedBox(height: 22),
            tip(
                Icons.wb_sunny_rounded,
                look.warnIcon,
                look.warnBackground,
                tr('Use good light'),
                tr('Take the photo in daylight or a bright place.')),
            tip(
                Icons.center_focus_strong_rounded,
                look.blue,
                look.paleBlue,
                tr('Keep the leaf sharp'),
                tr('Hold still until the marks look clear.')),
            tip(
                Icons.filter_center_focus_rounded,
                look.green,
                look.paleGreen,
                tr('Put the sick part in the middle'),
                tr('Fill the frame with one leaf.')),
            BigButton(button, onTap: onPressed),
          ],
        ),
      ),
    );
  }
}
