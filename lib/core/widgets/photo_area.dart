import '../l10n/tr.dart';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../model/diagnosis_result.dart';
import '../theme/look.dart';
import '../utils/photo_layout.dart';
import 'look_widgets.dart';

/// A scan photo behind the top of a screen, with a box around each mark.
///
/// With [height] the area has that height; without it, the photo decides.
class PhotoArea extends StatefulWidget {
  final ImageProvider image;
  final double? height;
  final List<BoundingBoxes> marks;

  /// Text for the label on a box, or null for no label.
  final String? Function(BoundingBoxes mark)? labelOf;
  final String semanticLabel;
  final List<Widget> children;
  final VoidCallback? onTap;

  const PhotoArea({
    super.key,
    required this.image,
    this.height,
    this.marks = const [],
    this.labelOf,
    required this.semanticLabel,
    this.children = const [],
    this.onTap,
  });

  @override
  State<PhotoArea> createState() => _PhotoAreaState();
}

class _PhotoAreaState extends State<PhotoArea> {
  @override
  Widget build(BuildContext context) => ImageSizeBuilder(
        image: widget.image,
        builder: (context, size, failed) => LayoutBuilder(
          builder: (context, box) {
            final tall = widget.height ??
                (MediaQuery.sizeOf(context).height * .52).clamp(344.0, 560.0);
            final layout = size == null
                ? PhotoLayout(tall, Rect.zero, false)
                : layOutPhoto(
                    width: box.maxWidth,
                    minHeight: widget.height ?? 344,
                    maxHeight: tall,
                    image: size,
                    topBar: PhotoTopBar.bottomOf(context),
                    marks: widget.marks
                        .map((m) => Rect.fromLTRB(m.x1, m.y1, m.x2, m.y2)),
                  );
            return SizedBox(
              height: layout.height,
              width: box.maxWidth,
              child: ClipRect(
                child: Stack(children: [
                  const Positioned.fill(
                      child: ColoredBox(color: Look.photoBackground)),
                  if (failed)
                    const Center(
                        child: Icon(Icons.broken_image_rounded,
                            size: 56, color: Colors.white54)),
                  if (size != null) ...[
                    if (layout.hasGaps)
                      Positioned.fill(
                        child: ImageFiltered(
                          imageFilter: ui.ImageFilter.blur(
                              sigmaX: 22, sigmaY: 22, tileMode: TileMode.clamp),
                          child: Image(
                              image: widget.image,
                              fit: BoxFit.cover,
                              color: Colors.black.withValues(alpha: .4),
                              colorBlendMode: BlendMode.darken,
                              excludeFromSemantics: true),
                        ),
                      ),
                    Positioned.fromRect(
                      rect: layout.photo,
                      child: Semantics(
                        image: true,
                        label: widget.semanticLabel,
                        child: GestureDetector(
                          onTap: widget.onTap,
                          child: MarkedPhoto(
                            image: widget.image,
                            size: size,
                            marks: widget.marks,
                            labelOf: widget.labelOf,
                          ),
                        ),
                      ),
                    ),
                  ],
                  // Keeps the buttons readable on a bright photo.
                  const Positioned(
                    left: 0,
                    right: 0,
                    top: 0,
                    height: 110,
                    child: IgnorePointer(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [Colors.black38, Colors.transparent],
                          ),
                        ),
                      ),
                    ),
                  ),
                  ...widget.children,
                  const PanelTop(),
                ]),
              ),
            );
          },
        ),
      );
}

/// The photo with a box around each mark. Fills its parent, which must have
/// the photo's shape.
class MarkedPhoto extends StatelessWidget {
  final ImageProvider image;
  final Size size;
  final List<BoundingBoxes> marks;
  final String? Function(BoundingBoxes mark)? labelOf;
  const MarkedPhoto(
      {super.key,
      required this.image,
      required this.size,
      this.marks = const [],
      this.labelOf});

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    return CustomPaint(
      foregroundPainter: _MarkPainter(
        marks,
        size,
        [for (final m in marks) labelOf?.call(m)],
        look.panel,
        look.text,
      ),
      child: Image(
          image: image,
          fit: BoxFit.fill,
          width: double.infinity,
          height: double.infinity,
          excludeFromSemantics: true),
    );
  }
}

class _MarkPainter extends CustomPainter {
  final List<BoundingBoxes> marks;
  final Size image;
  final List<String?> labels;
  final Color labelBackground, labelInk;
  _MarkPainter(
      this.marks, this.image, this.labels, this.labelBackground, this.labelInk);

  @override
  void paint(Canvas canvas, Size size) {
    final sx = size.width / image.width, sy = size.height / image.height;
    final white = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..color = Colors.white.withValues(alpha: .85);
    Rect boxOf(BoundingBoxes m) =>
        Rect.fromLTRB(m.x1 * sx, m.y1 * sy, m.x2 * sx, m.y2 * sy);

    for (final m in marks) {
      final box = RRect.fromRectAndRadius(
          boxOf(m).deflate(1.5), const Radius.circular(8));
      canvas.drawRRect(box.inflate(2.25), white);
      canvas.drawRRect(
          box,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3
            ..color = markColor(m.label));
    }
    // Labels go last so that no box is drawn over them.
    for (final (i, m) in marks.indexed) {
      final label = labels[i];
      if (label == null) continue;
      final text = TextPainter(
        text: TextSpan(
            text: label,
            style: TextStyle(
                fontFamily: Look.font,
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: labelInk)),
        textDirection: TextDirection.ltr,
      )..layout();
      final box = boxOf(m);
      final w = text.width + 16, h = text.height + 6;
      final left = box.left.clamp(0.0, (size.width - w).clamp(0.0, size.width));
      final above = box.top - h - 6;
      final top = above >= 0
          ? above
          : box.bottom + h + 6 <= size.height
              ? box.bottom + 6
              : box.top + 6;
      canvas.drawRRect(
          RRect.fromRectAndRadius(
              Rect.fromLTWH(left, top, w, h), const Radius.circular(9)),
          Paint()..color = labelBackground);
      text.paint(canvas, Offset(left + 8, top + 3));
      text.dispose();
    }
  }

  @override
  bool shouldRepaint(_MarkPainter old) =>
      old.marks != marks ||
      old.image != image ||
      old.labelInk != labelInk ||
      old.labels.join() != labels.join();
}

/// Gives the size of an image once it is loaded.
class ImageSizeBuilder extends StatefulWidget {
  final ImageProvider image;
  final Widget Function(BuildContext context, Size? size, bool failed) builder;
  const ImageSizeBuilder(
      {super.key, required this.image, required this.builder});

  @override
  State<ImageSizeBuilder> createState() => _ImageSizeBuilderState();
}

class _ImageSizeBuilderState extends State<ImageSizeBuilder> {
  ImageStream? _stream;
  late final _listener = ImageStreamListener((info, _) {
    final size =
        Size(info.image.width.toDouble(), info.image.height.toDouble());
    info.dispose();
    if (mounted) setState(() => _size = size);
  }, onError: (_, __) {
    if (mounted) setState(() => _failed = true);
  });
  Size? _size;
  bool _failed = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _resolve();
  }

  @override
  void didUpdateWidget(ImageSizeBuilder old) {
    super.didUpdateWidget(old);
    if (old.image != widget.image) {
      _size = null;
      _failed = false;
      _resolve();
    }
  }

  void _resolve() {
    final stream = widget.image.resolve(createLocalImageConfiguration(context));
    if (stream.key == _stream?.key) return;
    _stream?.removeListener(_listener);
    _stream = stream..addListener(_listener);
  }

  @override
  void dispose() {
    _stream?.removeListener(_listener);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _size, _failed);
}

/// The whole photo, to zoom in on.
class FullPhotoScreen extends StatelessWidget {
  final ImageProvider image;
  final List<BoundingBoxes> marks;
  final String? Function(BoundingBoxes mark)? labelOf;
  const FullPhotoScreen(
      {super.key, required this.image, this.marks = const [], this.labelOf});

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: Colors.black,
        body: Stack(children: [
          Positioned.fill(
            child: ImageSizeBuilder(
              image: image,
              builder: (_, size, __) => size == null
                  ? const SizedBox()
                  : InteractiveViewer(
                      maxScale: 6,
                      child: Center(
                        child: AspectRatio(
                          aspectRatio: size.aspectRatio,
                          child: MarkedPhoto(
                              image: image,
                              size: size,
                              marks: marks,
                              labelOf: labelOf),
                        ),
                      ),
                    ),
            ),
          ),
          PhotoTopBar(
              leading: PhotoButton(
                  Icons.close_rounded, tr('Close'), () => Navigator.pop(context))),
        ]),
      );
}
