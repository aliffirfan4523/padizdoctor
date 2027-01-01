import '../../../core/l10n/tr.dart';
import 'dart:io';
import 'dart:math' as math;

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image/image.dart' as img;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../../core/theme/look.dart';
import '../../../core/widgets/look_widgets.dart';
import '../../../core/widgets/photo_area.dart';
import 'gallery.dart' show FrameCorners;
import 'photo_page.dart';

/// Turns, mirrors and crops of a photo. The photo is turned first, then
/// mirrored. [crop] is in parts of the result, from 0 to 1.
@immutable
class PhotoEdit {
  final int turns; // Quarter turns to the right.
  final bool mirrored;
  final Rect crop;
  const PhotoEdit(
      {this.turns = 0,
      this.mirrored = false,
      this.crop = const Rect.fromLTRB(0, 0, 1, 1)});

  bool get isNone =>
      turns == 0 && !mirrored && crop == const Rect.fromLTRB(0, 0, 1, 1);
  bool get isSideways => turns.isOdd;

  // Mirroring reverses the direction of a turn made before it.
  PhotoEdit turnRight() => PhotoEdit(
      turns: (turns + (mirrored ? 3 : 1)) % 4,
      mirrored: mirrored,
      crop:
          Rect.fromLTRB(1 - crop.bottom, crop.left, 1 - crop.top, crop.right));

  PhotoEdit turnLeft() => PhotoEdit(
      turns: (turns + (mirrored ? 1 : 3)) % 4,
      mirrored: mirrored,
      crop:
          Rect.fromLTRB(crop.top, 1 - crop.right, crop.bottom, 1 - crop.left));

  PhotoEdit mirror() => PhotoEdit(
      turns: turns,
      mirrored: !mirrored,
      crop:
          Rect.fromLTRB(1 - crop.right, crop.top, 1 - crop.left, crop.bottom));

  PhotoEdit withCrop(Rect crop) =>
      PhotoEdit(turns: turns, mirrored: mirrored, crop: crop);
}

img.Image applyEdit(img.Image source, PhotoEdit edit) {
  var photo = img.bakeOrientation(source);
  if (edit.turns != 0) photo = img.copyRotate(photo, angle: 90 * edit.turns);
  if (edit.mirrored) photo = img.flipHorizontal(photo);
  final x = (edit.crop.left * photo.width).round();
  final y = (edit.crop.top * photo.height).round();
  return img.copyCrop(photo,
      x: x,
      y: y,
      width: math.max(1, (edit.crop.right * photo.width).round() - x),
      height: math.max(1, (edit.crop.bottom * photo.height).round() - y));
}

void _saveEdit((String source, String target, PhotoEdit edit) job) {
  final photo = img.decodeImage(File(job.$1).readAsBytesSync());
  if (photo == null) throw Exception('Could not read the photo.');
  File(job.$2)
      .writeAsBytesSync(img.encodeJpg(applyEdit(photo, job.$3), quality: 95));
}

/// Pops with the edited photo, or with nothing when it is closed.
class EditPhotoScreen extends StatefulWidget {
  final PlatformFile photo;
  const EditPhotoScreen({super.key, required this.photo});

  @override
  State<EditPhotoScreen> createState() => _EditPhotoScreenState();
}

class _EditPhotoScreenState extends State<EditPhotoScreen> {
  static const _reach = 36.0; // How close to a corner a finger must be.
  static const _smallest = 72.0;

  var _edit = const PhotoEdit();
  var _saving = false;

  /// Which corner is dragged: -1 or 1 for each direction, 0 moves the frame.
  (int, int)? _drag;

  Future<void> _use() async {
    if (_edit.isNone) return Navigator.pop(context);
    setState(() => _saving = true);
    try {
      final folder = await getTemporaryDirectory();
      final path = p.join(folder.path,
          'padiz_edit_${DateTime.now().millisecondsSinceEpoch}.jpg');
      await compute(_saveEdit, (widget.photo.path!, path, _edit));
      if (!mounted) return;
      Navigator.pop(
          context,
          PlatformFile(
              name: p.basename(path),
              path: path,
              size: await File(path).length()));
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(tr('Could not change this photo.'))));
    }
  }

  void _startDrag(Offset at, Rect frame) {
    (int, int)? hit;
    var nearest = _reach;
    for (final (x, y, point) in [
      (-1, -1, frame.topLeft),
      (1, -1, frame.topRight),
      (-1, 1, frame.bottomLeft),
      (1, 1, frame.bottomRight),
    ]) {
      final distance = (point - at).distance;
      if (distance < nearest) {
        nearest = distance;
        hit = (x, y);
      }
    }
    _drag = hit ?? (frame.contains(at) ? (0, 0) : null);
  }

  void _dragBy(Offset by, Size stage) {
    final drag = _drag;
    if (drag == null) return;
    final c = _edit.crop;
    final dx = by.dx / stage.width, dy = by.dy / stage.height;
    final minW = math.min(1.0, _smallest / stage.width);
    final minH = math.min(1.0, _smallest / stage.height);
    final (x, y) = drag;
    Rect next;
    if (x == 0) {
      next = c.translate(
          dx.clamp(-c.left, 1 - c.right), dy.clamp(-c.top, 1 - c.bottom));
    } else {
      next = Rect.fromLTRB(
        x < 0 ? (c.left + dx).clamp(0.0, c.right - minW) : c.left,
        y < 0 ? (c.top + dy).clamp(0.0, c.bottom - minH) : c.top,
        x > 0 ? (c.right + dx).clamp(c.left + minW, 1.0) : c.right,
        y > 0 ? (c.bottom + dy).clamp(c.top + minH, 1.0) : c.bottom,
      );
    }
    setState(() => _edit = _edit.withCrop(next));
  }

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    void change(PhotoEdit edit) => setState(() => _edit = edit);
    return PhotoPage(
      photo: (_) => Stack(children: [
        const Positioned.fill(child: ColoredBox(color: Color(0xFF0B140F))),
        Positioned.fill(
          child: Padding(
            padding: EdgeInsets.fromLTRB(
                24, PhotoTopBar.bottomOf(context) + 12, 24, 32 + 24),
            child: _stage(),
          ),
        ),
        PhotoTopBar(
          leading: PhotoButton(
              Icons.close_rounded, tr('Cancel'), () => Navigator.pop(context)),
          actions: [
            TextButton(
              onPressed: _edit.isNone || _saving
                  ? null
                  : () => change(const PhotoEdit()),
              style: TextButton.styleFrom(
                minimumSize: const Size(44, 44),
                padding: const EdgeInsets.symmetric(horizontal: 18),
                backgroundColor: Colors.black45,
                foregroundColor: Colors.white,
                disabledForegroundColor: Colors.white54,
                shape: const StadiumBorder(),
                textStyle: const TextStyle(
                    fontFamily: Look.font,
                    fontSize: 15,
                    fontWeight: FontWeight.w700),
              ),
              child: Text(tr('Reset')),
            ),
          ],
        ),
        const PanelTop(),
      ]),
      panel: [
        Text(tr('Edit photo'), style: look.title(27)),
        const SizedBox(height: 4),
        Text(tr('Drag the corners to keep only the sick part.'),
            style: look.bodyText.copyWith(color: look.muted)),
        const SizedBox(height: 18),
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(
              child: ToolButton(Icons.rotate_left_rounded, tr('Rotate left'),
                  () => change(_edit.turnLeft()))),
          Expanded(
              child: ToolButton(Icons.rotate_right_rounded, tr('Rotate right'),
                  () => change(_edit.turnRight()))),
          Expanded(
              child: ToolButton(
                  Icons.flip_rounded, tr('Flip'), () => change(_edit.mirror()))),
        ]),
        const SizedBox(height: 18),
        BigButton(_saving ? tr('Saving the photo') : tr('Use this photo'),
            onTap: _saving ? null : _use),
      ],
    );
  }

  Widget _stage() {
    final image = FileImage(File(widget.photo.path!));
    return ImageSizeBuilder(
      image: image,
      builder: (context, size, failed) {
        if (size == null) return const SizedBox();
        final shape = _edit.isSideways ? size.flipped : size;
        return Center(
          child: AspectRatio(
            aspectRatio: shape.aspectRatio,
            child: LayoutBuilder(builder: (context, box) {
              final stage = box.biggest;
              final c = _edit.crop;
              final frame = Rect.fromLTRB(
                  c.left * stage.width,
                  c.top * stage.height,
                  c.right * stage.width,
                  c.bottom * stage.height);
              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onPanDown: (d) => _startDrag(d.localPosition, frame),
                onPanUpdate: (d) => _dragBy(d.delta, stage),
                child: Stack(clipBehavior: Clip.none, children: [
                  Positioned.fill(
                    child: Transform.flip(
                      flipX: _edit.mirrored,
                      child: RotatedBox(
                        quarterTurns: _edit.turns,
                        child: Image(
                            image: image,
                            fit: BoxFit.fill,
                            semanticLabel: tr('Your photo')),
                      ),
                    ),
                  ),
                  Positioned.fill(
                      child: CustomPaint(painter: _CropPainter(frame))),
                  Positioned.fromRect(
                    rect: frame,
                    child: const IgnorePointer(
                      child: CustomPaint(
                          painter: FrameCorners(Colors.white,
                              length: 28, radius: 9)),
                    ),
                  ),
                ]),
              );
            }),
          ),
        );
      },
    );
  }
}

/// Darkens what is cut off and draws a grid over what stays.
class _CropPainter extends CustomPainter {
  final Rect frame;
  const _CropPainter(this.frame);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawPath(
        Path()
          ..fillType = PathFillType.evenOdd
          ..addRect(Offset.zero & size)
          ..addRect(frame),
        Paint()..color = Colors.black.withValues(alpha: .6));
    final line = Paint()..color = Colors.white.withValues(alpha: .6);
    for (final part in const [1 / 3, 2 / 3]) {
      final x = frame.left + frame.width * part;
      final y = frame.top + frame.height * part;
      canvas.drawLine(Offset(x, frame.top), Offset(x, frame.bottom), line);
      canvas.drawLine(Offset(frame.left, y), Offset(frame.right, y), line);
    }
  }

  @override
  bool shouldRepaint(_CropPainter old) => old.frame != frame;
}
