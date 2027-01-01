import '../../../core/l10n/tr.dart';
import 'dart:io';

import 'package:flutter/material.dart';

import '../../../core/services/local_scan_store.dart';
import '../../../core/services/session.dart';
import '../../../core/theme/look.dart';
import '../../../core/widgets/form_page.dart';
import '../../../core/widgets/look_widgets.dart';
import '../../../model/model.dart';

/// Where to go after signing in: home, or first the question about scans made
/// as a guest.
Future<void> finishSignIn(BuildContext context, {LocalScanStore? store}) async {
  final scans = store ?? LocalScanStore.instance;
  await setGuest(false);
  var guestScans = const <Map<String, dynamic>>[];
  try {
    guestScans = await scans.loadAll(guestUserId);
  } catch (_) {}
  if (!context.mounted) return;
  if (guestScans.isEmpty) {
    Navigator.pushNamedAndRemoveUntil(context, AppRoutes.home, (_) => false);
  } else {
    Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute<void>(
            builder: (_) => KeepScansScreen(photos: [
                  for (final s in guestScans) s['image']['file_name'] as String
                ], onAdd: () => scans.moveAll(guestUserId, currentUserId))),
        (_) => false);
  }
}

class KeepScansScreen extends StatefulWidget {
  final List<String> photos;
  final Future<void> Function() onAdd;
  const KeepScansScreen({super.key, required this.photos, required this.onAdd});

  @override
  State<KeepScansScreen> createState() => _KeepScansScreenState();
}

class _KeepScansScreenState extends State<KeepScansScreen> {
  bool _busy = false;

  void _home() =>
      Navigator.pushNamedAndRemoveUntil(context, AppRoutes.home, (_) => false);

  Future<void> _add() async {
    setState(() => _busy = true);
    try {
      await widget.onAdd();
      if (mounted) _home();
    } catch (_) {
      if (!mounted) return;
      setState(() => _busy = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(tr('Not all scans could be added. Try again.'))));
    }
  }

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    final count = widget.photos.length;
    return FormPage(
      title: count == 1
          ? tr('Add your 1 scan\nto your account?')
          : tr('Add your {n} scans\nto your account?', {'n': count}),
      headerHeight: 298,
      children: [
        Text(
            count == 1
                ? tr(
                    'You made this as a guest. In your account you see it only when signed in.')
                : tr(
                    'You made these as a guest. In your account you see them only when signed in.'),
            style: look.bodyText),
        const SizedBox(height: 18),
        Row(children: [
          for (var i = 0; i < 4; i++) ...[
            if (i > 0) const SizedBox(width: 10),
            Expanded(
              child: AspectRatio(
                aspectRatio: 1,
                child: i < count
                    ? ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: Image.file(File(widget.photos[i]),
                            fit: BoxFit.cover,
                            cacheWidth: 240,
                            errorBuilder: (_, __, ___) =>
                                const ColoredBox(color: Look.photoBackground)),
                      )
                    : const SizedBox(),
              ),
            ),
          ],
        ]),
        const SizedBox(height: 14),
        Text(tr('The photos and results stay on this phone.'),
            style: look.small(14)),
      ],
      footer: [
        const SizedBox(height: 16),
        BigButton(
            _busy
                ? tr('Adding…')
                : count == 1
                    ? tr('Add 1 scan')
                    : tr('Add {n} scans', {'n': count}),
            onTap: _busy ? null : _add),
        const SizedBox(height: 10),
        BigButton(tr('Keep for guest use'),
            kind: ButtonKind.soft, onTap: _busy ? null : _home),
      ],
    );
  }
}
