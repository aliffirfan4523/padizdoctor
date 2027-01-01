import 'dart:io';

import 'package:flutter/material.dart';
import 'package:shorebird_code_push/shorebird_code_push.dart';

import '../l10n/tr.dart';

/// Tells the user when a Shorebird update is ready to use. Does nothing
/// without internet, or in a build that was not made with Shorebird.
Future<void> offerUpdate(
  BuildContext context, {
  ShorebirdUpdater? updater,
  VoidCallback? close,
}) async {
  try {
    final shorebird = updater ?? ShorebirdUpdater();
    if (!shorebird.isAvailable) return;

    var status = await shorebird.checkForUpdate();
    if (status == UpdateStatus.outdated) {
      try {
        await shorebird.update();
      } on UpdateException {
        // Shorebird also downloads by itself at start, so it may be busy.
        await Future<void>.delayed(const Duration(seconds: 10));
      }
      status = await shorebird.checkForUpdate();
    }
    if (status != UpdateStatus.restartRequired || !context.mounted) return;

    await showDialog<void>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: Text(tr('A new update is ready')),
        content: Text(tr('Close the app, then open it again to use it.')),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialog).pop(),
            child: Text(tr('Later')),
          ),
          FilledButton(
            // Only a fresh start loads the update, so end the whole process.
            onPressed: close ?? () => exit(0),
            child: Text(tr('Close app')),
          ),
        ],
      ),
    );
  } catch (error) {
    debugPrint('Update check failed: $error');
  }
}
