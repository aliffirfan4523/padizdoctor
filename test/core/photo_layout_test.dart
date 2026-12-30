import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:padizdoctor/core/utils/photo_layout.dart';
import 'package:padizdoctor/core/utils/scan_time.dart';
import 'package:padizdoctor/features/camera_gallery/screens/edit_photo.dart';

void main() {
  PhotoLayout place(Size image, [List<Rect> marks = const []]) => layOutPhoto(
      width: 390,
      minHeight: 344,
      maxHeight: 440,
      image: image,
      topBar: 64,
      marks: marks);

  group('photo layout keeps every mark above the panel', () {
    const tall = Size(780, 1500);
    test('a tall photo fills the width', () {
      final l = place(tall);
      expect(l.hasGaps, isFalse);
      expect(l.photo, const Rect.fromLTWH(0, 0, 390, 750));
    });
    test('it moves up for a low mark, but no more than needed', () {
      final l = place(tall, [const Rect.fromLTRB(100, 1300, 300, 1400)]);
      expect(l.hasGaps, isFalse);
      expect(l.photo.top + 700, closeTo(440 - 32 - 4, .01));
    });
    test('it shows the whole photo when marks are far apart', () {
      final l = place(tall, [
        const Rect.fromLTRB(0, 10, 100, 100),
        const Rect.fromLTRB(0, 1380, 100, 1490),
      ]);
      expect(l.hasGaps, isTrue);
      expect(l.photo.top, greaterThanOrEqualTo(64));
      expect(l.photo.bottom, lessThanOrEqualTo(440 - 32 + .01));
    });
    test('a wide photo is shown whole', () {
      final l = place(const Size(1100, 573));
      expect(l.hasGaps, isTrue);
      expect(l.photo.width, 390);
      expect(l.photo.bottom, lessThanOrEqualTo(l.height - 32));
    });
    test('any photo and mark', () {
      for (var w = 100.0; w < 2000; w += 170) {
        for (var h = 100.0; h < 2000; h += 170) {
          final mark = Rect.fromLTRB(w * .1, h * .9, w * .3, h * .99);
          final l = place(Size(w, h), [mark]);
          final k = l.photo.width / w;
          expect(l.photo.width / l.photo.height, closeTo(w / h, .001));
          expect(l.photo.top + mark.bottom * k,
              lessThanOrEqualTo(l.height - 32 + .01),
              reason: '$w x $h');
        }
      }
    });
  });

  group('camera frame', () {
    test('same shape: the frame keeps its place and size', () {
      final r = frameInPhoto(
        photo: const Size(1080, 1920),
        preview: const Size(1080, 1920),
        view: const Size(540, 960),
        frame: const Rect.fromLTWH(100, 200, 300, 300),
      );
      expect(r, const Rect.fromLTWH(200, 400, 600, 600));
    });
    test('a taller screen cuts the sides of the preview', () {
      final r = frameInPhoto(
        photo: const Size(1080, 1920),
        preview: const Size(1080, 1920),
        view: const Size(400, 960),
        frame: const Rect.fromLTWH(0, 0, 400, 960),
      );
      expect(r.width, 800);
      expect(r.height, 1920);
      expect(r.left, 140);
    });
    test('a 4:3 photo behind a 16:9 preview', () {
      final r = frameInPhoto(
        photo: const Size(3000, 4000),
        preview: const Size(1080, 1920),
        view: const Size(540, 960),
        frame: const Rect.fromLTWH(0, 0, 540, 960),
      );
      expect(r.height, closeTo(4000, .01));
      expect(r.width, closeTo(2250, .01));
      expect(r.center.dx, closeTo(1500, .01));
    });
  });

  group('photo edit', () {
    // 2 wide, 3 high; each pixel has its own red value.
    img.Image source() {
      final i = img.Image(width: 2, height: 3);
      for (final p in i) {
        p.r = 10 * (p.y * 2 + p.x);
      }
      return i;
    }

    List<int> reds(PhotoEdit e) =>
        applyEdit(source(), e).map((p) => p.r.toInt()).toList();

    test('turning right moves the left column to the top', () {
      expect(reds(const PhotoEdit().turnRight()), [40, 20, 0, 50, 30, 10]);
    });
    test('left undoes right, also when mirrored', () {
      for (final start in [
        const PhotoEdit(),
        const PhotoEdit().mirror(),
        const PhotoEdit().turnRight().mirror()
      ]) {
        expect(reds(start.turnRight().turnLeft()), reds(start));
      }
    });
    test('turning a mirrored photo right turns what is on the screen', () {
      final shown = applyEdit(source(), const PhotoEdit().mirror());
      expect(reds(const PhotoEdit().mirror().turnRight()),
          img.copyRotate(shown, angle: 90).map((p) => p.r.toInt()).toList());
    });
    test('the crop follows turns and mirroring', () {
      // Keeps the bottom row, 40 and 50.
      final e = const PhotoEdit()
          .withCrop(const Rect.fromLTRB(0, 2 / 3, 1, 1));
      expect(reds(e), [40, 50]);
      expect(reds(e.mirror()), [50, 40]);
      expect(reds(e.turnRight()), [40, 50]);
      expect(reds(e.turnLeft()), [50, 40]);
    });
  });

  test('scan times', () {
    final now = DateTime(2026, 12, 30, 9);
    expect(shortScanTime(DateTime(2026, 12, 30, 8, 5), now: now),
        'Today, 08:05');
    expect(shortScanTime(DateTime(2026, 12, 29, 23), now: now), '29 Dec');
    expect(shortScanTime(DateTime(2025, 12, 30, 8), now: now), '30 Dec 2025');
    expect(scanTimeInText(DateTime(2026, 12, 29, 7, 5), now: now),
        '29 Dec at 07:05');
  });
}
