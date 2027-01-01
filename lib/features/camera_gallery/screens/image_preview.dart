import '../../../core/l10n/tr.dart';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';

import '../../../core/services/disease_detector.dart';
import '../../../core/services/local_scan_store.dart';
import '../../../core/services/location_service.dart';
import '../../../core/services/session.dart';
import '../../../core/theme/look.dart';
import '../../../core/widgets/look_widgets.dart';
import '../../../core/widgets/photo_area.dart';
import '../../../model/model.dart';
import '../services/gallery_service.dart';
import 'edit_photo.dart';
import 'photo_page.dart';

enum _Step { ready, checking, dark, blurry, failed }

/// Shows the photo, checks it on this phone, and opens the result.
class ReviewCapturePage extends StatefulWidget {
  final PlatformFile photo;

  // Replaced in tests.
  final Future<DetectionOutcome> Function(PlatformFile photo) detect;
  final Future<String> Function(PlatformFile photo, DetectionOutcome outcome,
      Future<Position?> position) save;
  final Future<Position?> Function() locate;
  final String? followUpOf;

  const ReviewCapturePage({
    super.key,
    required this.photo,
    this.detect = detectDisease,
    this.save = saveScan,
    this.locate = LocationService.getCurrentPosition,
    this.followUpOf,
  });

  @override
  State<ReviewCapturePage> createState() => _ReviewCapturePageState();
}

class _ReviewCapturePageState extends State<ReviewCapturePage> {
  late PlatformFile _photo = widget.photo;
  var _step = _Step.ready;
  var _run = 0; // Changes on cancel, so a late answer is ignored.
  DetectionOutcome? _outcome;
  Future<Position?> _position = Future.value();

  Future<void> _check() async {
    final run = ++_run;
    setState(() => _step = _Step.checking);
    try {
      _position = widget.locate();
      final outcome = await widget.detect(_photo);
      if (!mounted || run != _run) return;
      _outcome = outcome;
      if (outcome.isTooDark) {
        setState(() => _step = _Step.dark);
      } else if (outcome.isTooBlurry) {
        setState(() => _step = _Step.blurry);
      } else {
        await _save(run);
      }
    } catch (e) {
      _fail(run, e);
    }
  }

  Future<void> _keepBlurry() async {
    final run = ++_run;
    setState(() => _step = _Step.checking);
    try {
      await _save(run);
    } catch (e) {
      _fail(run, e);
    }
  }

  Future<void> _save(int run) async {
    // Wait here and not inside save, so that Cancel still works.
    final position = await _position;
    if (!mounted || run != _run) return;
    final id = await widget.save(_photo, _outcome!, Future.value(position));
    if (widget.followUpOf case final earlier?) {
      await linkFollowUp(LocalScanStore.instance, _userId, id, earlier);
    }
    if (!mounted) return;
    Navigator.of(context).pushNamedAndRemoveUntil(
      AppRoutes.analysisResult,
      (route) => route.isFirst,
      arguments:
          AnalysisResultsArgs(recordId: id, imageId: id, userId: _userId),
    );
  }

  String get _userId => widget.save == saveScan ? currentUserId : guestUserId;

  void _fail(int run, Object error) {
    debugPrint('Scan failed: $error');
    if (!mounted || run != _run) return;
    setState(() {
      _step = _Step.failed;
    });
  }

  void _cancel() => setState(() {
        _run++;
        _step = _Step.ready;
      });

  Future<void> _edit() async {
    final edited = await Navigator.push<PlatformFile>(context,
        MaterialPageRoute(builder: (_) => EditPhotoScreen(photo: _photo)));
    if (edited != null && mounted) setState(() => _photo = edited);
  }

  void _back() => Navigator.pop(context);

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    final checking = _step == _Step.checking;
    return PopScope(
      canPop: !checking,
      onPopInvokedWithResult: (popped, _) {
        if (!popped) _cancel();
      },
      child: PhotoPage(
        photo: (height) => PhotoArea(
          image: FileImage(File(_photo.path!)),
          height: height,
          semanticLabel: tr('Your photo'),
          children: [
            if (checking) const Positioned.fill(child: _Sweep()),
            PhotoTopBar(
                leading: PhotoButton(Icons.arrow_back_rounded, tr('Back'),
                    checking ? _cancel : _back)),
          ],
        ),
        panel: switch (_step) {
          _Step.ready => [
              _heading(look, tr('Photo ready'),
                  tr('Check that the marks are clear, then find the disease.')),
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Expanded(child: ToolButton(Icons.edit_rounded, tr('Edit'), _edit)),
                Expanded(
                    child: ToolButton(
                        Icons.refresh_rounded,
                        tr('Reset'),
                        _photo.path == widget.photo.path
                            ? null
                            : () => setState(() => _photo = widget.photo))),
                Expanded(
                    child: ToolButton(Icons.image_rounded, tr('Change'), _back)),
              ]),
              const SizedBox(height: 18),
              BigButton(tr('Find disease'),
                  icon: Icons.biotech_rounded, onTap: _check),
            ],
          _Step.checking => [
              Semantics(
                liveRegion: true,
                child: _heading(look, tr('Looking for disease'),
                    tr('This happens on your phone, without internet.')),
              ),
              BigButton(tr('Cancel'), kind: ButtonKind.soft, onTap: _cancel),
            ],
          // No "Scan anyway": it could only report no disease.
          _Step.dark => [
              _warning(look, Icons.dark_mode_rounded, tr('This photo is too dark'),
                  tr('The leaf cannot be seen well enough to check it.')),
              Text(tr('Take it in daylight or turn on the flash.'),
                  style: look.bodyText),
              const SizedBox(height: 22),
              BigButton(tr('Take another photo'),
                  icon: Icons.refresh_rounded, onTap: _back),
            ],
          _Step.blurry => [
              _warning(look, Icons.blur_on_rounded, tr('This photo is blurry'),
                  tr('The app may miss disease marks.')),
              Text(tr('Hold the phone steady and move closer to the leaf.'),
                  style: look.bodyText),
              const SizedBox(height: 22),
              BigButton(tr('Take another photo'),
                  icon: Icons.refresh_rounded, onTap: _back),
              const SizedBox(height: 10),
              BigButton(tr('Scan anyway'),
                  kind: ButtonKind.soft, onTap: _keepBlurry),
            ],
          _Step.failed => [
              _warning(
                  look,
                  Icons.warning_rounded,
                  tr('The scan did not finish'),
                  tr('Your photo is still here. Try again, or restart the app if '
                      'it keeps happening.')),
              BigButton(tr('Try again'),
                  icon: Icons.refresh_rounded, onTap: _check),
              const SizedBox(height: 10),
              BigButton(tr('Use another photo'),
                  kind: ButtonKind.soft, onTap: _back),
            ],
        },
      ),
    );
  }

  Widget _heading(Look look, String title, String text) => Padding(
        padding: const EdgeInsets.only(bottom: 18),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: look.title(27)),
          const SizedBox(height: 5),
          Text(text, style: look.bodyText.copyWith(color: look.muted)),
        ]),
      );

  Widget _warning(Look look, IconData icon, String title, String text) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 18),
        child: Row(children: [
          IconDisc(icon,
              size: 52, color: look.warnIcon, background: look.warnBackground),
          const SizedBox(width: 14),
          Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: look.title(25)),
              const SizedBox(height: 3),
              Text(text, style: look.bodyText.copyWith(color: look.muted)),
            ]),
          ),
        ]),
      );
}

/// A band of light moving over the photo while it is checked.
class _Sweep extends StatefulWidget {
  const _Sweep();
  @override
  State<_Sweep> createState() => _SweepState();
}

class _SweepState extends State<_Sweep> with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 2200));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.value = .5;
    } else if (!_controller.isAnimating) {
      _controller.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
        child: AnimatedBuilder(
          animation: _controller,
          builder: (_, band) => Align(
              alignment: Alignment(
                  0, Curves.easeInOut.transform(_controller.value) * 2 - 1),
              child: band),
          child: Container(
            height: 120,
            decoration: BoxDecoration(
              border: const Border(
                  bottom: BorderSide(color: Colors.white, width: 3)),
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.white.withValues(alpha: 0),
                  Colors.white.withValues(alpha: .45)
                ],
              ),
            ),
          ),
        ),
      );
}
