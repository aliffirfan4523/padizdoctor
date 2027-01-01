import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/l10n/tr.dart';
import '../../core/theme/look.dart';
import '../../core/widgets/form_page.dart';
import '../../core/widgets/look_widgets.dart';
import '../../core/widgets/status_bar_cover.dart';
import '../user/screens/detection_analysis_result.dart';
import 'marked_photo.dart';
import 'report_pdf.dart';
import 'report_picture.dart';
import 'scan_report.dart';

const _nameKey = 'report_sender';

Future<void> _shareFile(Uint8List bytes, String name, String message) async {
  final file = File('${(await getTemporaryDirectory()).path}/$name');
  await file.writeAsBytes(bytes);
  await Share.shareXFiles([XFile(file.path)], text: message);
}

/// Shows the report of one scan and sends it as a picture or a PDF.
class SendScanScreen extends StatefulWidget {
  final ScanResult scan;

  /// Replaced in tests.
  final Future<Uint8List?> Function() loadPhoto;
  final Future<void> Function(Uint8List bytes, String name, String message)
      send;

  SendScanScreen({
    super.key,
    required this.scan,
    Future<Uint8List?> Function()? loadPhoto,
    this.send = _shareFile,
  }) : loadPhoto = loadPhoto ?? (() => markedPhoto(scan.photo, scan.marks));

  @override
  State<SendScanScreen> createState() => _SendScanScreenState();
}

class _SendScanScreenState extends State<SendScanScreen> {
  final _picture = GlobalKey();
  final _name = TextEditingController();
  final _note = TextEditingController();
  Uint8List? _photo;
  var _loading = true;
  var _busy = false;
  var _withPlace = true;

  ScanReport get _report => ScanReport.of(widget.scan,
      sender: _name.text, note: _note.text, withPlace: _withPlace);

  bool get _hasPlace {
    final report = ScanReport.of(widget.scan);
    return report.place != null || report.coordinates != null;
  }

  @override
  void initState() {
    super.initState();
    _name.addListener(_redraw);
    _note.addListener(_redraw);
    _load();
  }

  void _redraw() => setState(() {});

  Future<void> _load() async {
    String? name;
    try {
      name = (await SharedPreferences.getInstance()).getString(_nameKey);
      name ??= FirebaseAuth.instance.currentUser?.displayName;
    } catch (_) {
      // The name can be typed instead.
    }
    if (mounted && _name.text.isEmpty) _name.text = name ?? '';
    final photo = await widget.loadPhoto();
    // Decoded first, so that it is in the picture when it is sent.
    if (photo != null && mounted) {
      await precacheImage(MemoryImage(photo), context, onError: (_, __) {});
    }
    if (mounted) {
      setState(() {
        _photo = photo;
        _loading = false;
      });
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<Uint8List> _takePicture() async {
    await WidgetsBinding.instance.endOfFrame;
    final boundary =
        _picture.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final picture = await boundary.toImage(pixelRatio: 2);
    final bytes = await picture.toByteData(format: ui.ImageByteFormat.png);
    picture.dispose();
    return bytes!.buffer.asUint8List();
  }

  Future<void> _send(String type, Future<Uint8List> Function() make) async {
    final report = _report;
    setState(() => _busy = true);
    try {
      await (await SharedPreferences.getInstance())
          .setString(_nameKey, report.sender);
      final stamp = report.time == null
          ? 'scan'
          : DateFormat('yyyyMMdd_HHmm', 'en_US').format(report.time!);
      await widget.send(
          await make(), 'PadizDoctor_$stamp.$type', report.message);
    } catch (e) {
      debugPrint('Sending failed: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(tr('Could not make the report.'))));
      }
    }
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    final padding = MediaQuery.paddingOf(context);
    final ready = !_loading && !_busy;
    return Scaffold(
      body: StatusBarCover(
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              PhotoHeader(
                minHeight: 180 + padding.top,
                children: [
                  Padding(
                    padding: EdgeInsets.fromLTRB(20, padding.top + 68, 20, 48),
                    child: Text(tr('Send to an officer'),
                        style: look.title(27).copyWith(color: Colors.white)),
                  ),
                ],
                overlays: [
                  Positioned(
                    left: 16,
                    top: padding.top + 12,
                    child: PhotoButton(Icons.arrow_back_rounded, tr('Back'),
                        () => Navigator.maybePop(context)),
                  ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    LookField(
                        label: tr('Your name'),
                        hint: tr('So the officer knows who sent it'),
                        controller: _name),
                    LookField(
                        label: tr('Note'),
                        hint: tr('Such as when you first saw it'),
                        controller: _note),
                    if (_hasPlace)
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title:
                            Text(tr('Include the place'), style: look.rowTitle),
                        value: _withPlace,
                        onChanged: (v) => setState(() => _withPlace = v),
                      ),
                    const SizedBox(height: 6),
                    Text(tr('This is what will be sent'),
                        style: look.small(14)),
                    const SizedBox(height: 8),
                    if (_loading)
                      const Padding(
                        padding: EdgeInsets.all(40),
                        child: Center(child: CircularProgressIndicator()),
                      )
                    else
                      DecoratedBox(
                        position: DecorationPosition.foreground,
                        decoration:
                            BoxDecoration(border: Border.all(color: look.line)),
                        child: FittedBox(
                          fit: BoxFit.fitWidth,
                          child: RepaintBoundary(
                            key: _picture,
                            child: ReportPicture(_report, photo: _photo),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: Padding(
        padding: EdgeInsets.fromLTRB(20, 10, 20, 12 + padding.bottom),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          BigButton(tr('Send picture (WhatsApp)'),
              icon: Icons.image_rounded,
              onTap: ready ? () => _send('png', _takePicture) : null),
          const SizedBox(height: 10),
          BigButton(tr('Send PDF'),
              icon: Icons.picture_as_pdf_rounded,
              kind: ButtonKind.soft,
              onTap: ready
                  ? () => _send('pdf', () => buildScanPdf(_report, _photo))
                  : null),
        ]),
      ),
    );
  }
}
