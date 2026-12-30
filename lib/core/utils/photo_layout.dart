import 'dart:math' as math;
import 'dart:ui';

/// Where to draw a photo behind the top of a screen.
class PhotoLayout {
  final double height;
  final Rect photo;

  /// The photo does not cover the whole area, so something goes behind it.
  final bool hasGaps;
  const PhotoLayout(this.height, this.photo, this.hasGaps);
}

/// Fills the width when it can. Every mark stays above the panel, which covers
/// the last [covered] pixels: a tall photo moves up, and if that is not enough
/// the whole photo is shown smaller.
PhotoLayout layOutPhoto({
  required double width,
  required double minHeight,
  required double maxHeight,
  required Size image,
  required double topBar,
  Iterable<Rect> marks = const [],
  double covered = 32,
}) {
  final scale = width / image.width;
  final h = image.height * scale;
  final band = maxHeight - topBar - covered;

  if (h <= band) {
    final height = math.max(minHeight, h + topBar + covered);
    final room = height - topBar - covered - h;
    return PhotoLayout(
        height, Rect.fromLTWH(0, topBar + room / 2, width, h), true);
  }
  final height = math.max(minHeight, math.min(maxHeight, h));
  if (h >= height) {
    final lowest = marks.fold(0.0, (y, m) => math.max(y, m.bottom * scale));
    final highest =
        marks.fold(double.infinity, (y, m) => math.min(y, m.top * scale));
    final up = math.max(0.0, lowest + 4 - (height - covered));
    if (up <= h - height && (up == 0 || up <= highest)) {
      return PhotoLayout(height, Rect.fromLTWH(0, -up, width, h), false);
    }
  }
  final fit = math.min(band / image.height, width / image.width);
  final size = image * fit;
  return PhotoLayout(
      maxHeight,
      Rect.fromLTWH((width - size.width) / 2, topBar + (band - size.height) / 2,
          size.width, size.height),
      true);
}

/// The part of a camera photo that was inside [frame] on the screen, in photo
/// pixels. The preview fills [view] and is cut off at the edges, and it is
/// itself the middle of the photo when their shapes differ.
Rect frameInPhoto({
  required Size photo,
  required Size preview,
  required Size view,
  required Rect frame,
}) {
  final shown =
      math.max(view.width / preview.width, view.height / preview.height);
  final pixels =
      math.min(photo.width / preview.width, photo.height / preview.height);
  final k = pixels / shown;
  final centre = photo.center(Offset.zero);
  final offset = frame.center - view.center(Offset.zero);
  return Rect.fromCenter(
    center: centre + offset * k,
    width: frame.width * k,
    height: frame.height * k,
  ).intersect(Offset.zero & photo);
}
