import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:padizdoctor/core/services/disease_detector.dart';
import 'package:padizdoctor/core/utils/disease_info.dart';
import 'package:padizdoctor/features/camera_gallery/services/gallery_service.dart';
import 'package:padizdoctor/model/model.dart';

/// Model output for a few anchors, as [cx, cy, w, h, ...class scores].
List<double> _output(List<List<double>> anchors) =>
    [for (var f = 0; f < 8; f++) ...anchors.map((a) => a[f])];

PreparedPhoto _photo({int width = 768, int height = 768}) => preparePhoto(
    img.encodePng(img.Image(width: width, height: height)));

BoundingBoxes _box(String label) => BoundingBoxes(
    label: label, x1: 0, y1: 0, x2: 1, y2: 1, width: 1, height: 1,
    confidence: .9);

void main() {
  test('letterboxes with grey bars and keeps RGB order', () {
    final red = img.Image(width: 100, height: 50)
      ..clear(img.ColorRgb8(255, 0, 0));
    final p = preparePhoto(img.encodePng(red));
    const n = 768 * 768;
    const middle = 384 * 768 + 384;
    expect((p.width, p.height, p.padX, p.padY), (100, 50, 0, 192));
    expect(p.pixels[0], closeTo(114 / 255, 1e-6));
    expect(p.pixels[middle], closeTo(1, 1e-6));
    expect(p.pixels[n + middle], closeTo(0, 1e-6));
  });

  test('turns a photo upright using its camera rotation tag', () {
    final photo = img.Image(width: 60, height: 40)
      ..exif.imageIfd.orientation = 6;
    final p = preparePhoto(img.encodeJpg(photo));
    expect((p.width, p.height), (40, 60));
  });

  test('maps boxes back to photo pixels', () {
    final photo = _photo(width: 1536, height: 768); // scale 0.5, bars of 192
    final box = decodeBoxes(
        _output([[100, 292, 50, 100, 0, .8, 0, 0]]), photo).single;
    expect(box.label, 'rice_blast');
    expect([box.x1, box.y1, box.x2, box.y2], [150, 100, 250, 300]);
  });

  test('drops weak boxes and repeats, but not a different disease', () {
    final boxes = decodeBoxes(
        _output([
          [100, 100, 50, 50, .9, 0, 0, 0],
          [101, 100, 50, 50, .8, 0, 0, 0],
          [100, 100, 50, 50, 0, 0, .7, 0],
          [400, 400, 50, 50, 0, 0, 0, .49],
        ]),
        _photo());
    expect(boxes.map((b) => b.label), ['bacterial_leaf_blight', 'brown_spot']);
  });

  test('a flat photo is far less sharp than a detailed one', () {
    final random = Random(1);
    final noise = img.Image(width: 200, height: 200);
    for (final p in noise) {
      p.r = p.g = p.b = random.nextInt(256);
    }
    expect(_photo().sharpness, 0);
    expect(preparePhoto(img.encodePng(noise)).sharpness,
        greaterThan(blurThreshold));
  });

  test('a black photo is too dark, a lit one is not', () {
    double brightness(int level) => preparePhoto(img.encodePng(
            img.fill(img.Image(width: 20, height: 20),
                color: img.ColorRgb8(level, level, level))))
        .brightness;
    expect(brightness(5), lessThan(darkThreshold));
    expect(brightness(120), greaterThan(darkThreshold));
  });

  test('blur stops a scan only when nothing was found', () {
    DetectionOutcome outcome(List<BoundingBoxes> found) =>
        DetectionOutcome(found, 10, 10, 20, 5);
    expect(outcome([]).isTooBlurry, isTrue);
    expect(outcome([_box('rice_blast')]).isTooBlurry, isFalse);
  });

  test('every disease the model knows has a full guide', () {
    for (final id in [
      'bacterial_leaf_blight', 'rice_blast', 'brown_spot', 'leaf_scald'
    ]) {
      final guide = diseaseGuide(id)!;
      expect(guide.symptoms, isNotEmpty);
      expect(guide.care, isNotEmpty);
      expect(guide.chemical, isNotEmpty);
      final advice = resultFromDetection(
              DetectionOutcome([_box(id)], 10, 10, 500, 5))
          .expert_advice
          .single;
      expect(advice.severity, 'Detected');
      expect(advice.treatment, contains(guide.care.first));
    }
  });

  // Needs the model, sample photos and Python with onnxruntime. Python only
  // executes the model: preparing photos and reading boxes is the app's code.
  final python = Platform.environment['ORT_PYTHON'];
  final photos = Platform.environment['PADDY_PHOTOS'];
  test('sample photos give the same diseases as the server model', () {
    const expected = {
      'IMG_0574.jpg': {'rice_blast': 5},
      'RRDI_LeafScald1.jpg': {'leaf_scald': 3},
      'blight_1.png': {'bacterial_leaf_blight': 2},
      'cochliobolus.jpg': {'brown_spot': 5, 'rice_blast': 1},
      '5439530-SMPT.jpg': {'rice_blast': 3}, // The server called this blurry.
      'healthy.jpg': <String, int>{},
      '200612_blur.jpg': null, // Blurry
    };
    final dir = Directory.systemTemp.createTempSync();
    addTearDown(() => dir.deleteSync(recursive: true));
    for (final e in expected.entries) {
      final p = preparePhoto(File('$photos/${e.key}').readAsBytesSync());
      File('${dir.path}/in').writeAsBytesSync(p.pixels.buffer.asUint8List());
      final run = Process.runSync(python!, ['-I', '-c', '''
import sys,numpy as np,onnxruntime as o
x=np.fromfile(sys.argv[1]+'/in',np.float32).reshape(1,3,768,768)
o.InferenceSession('assets/models/paddy_disease.onnx').run(None,{'images':x})[0].astype(np.float32).tofile(sys.argv[1]+'/out')
''', dir.path]);
      expect(run.exitCode, 0, reason: '${run.stderr}');
      final out = File('${dir.path}/out').readAsBytesSync();
      final outcome = DetectionOutcome(
          decodeBoxes(Float32List.view(out.buffer), p),
          p.width, p.height, p.sharpness, 1);
      final counts = <String, int>{};
      for (final d in outcome.detections) {
        counts[d.label] = (counts[d.label] ?? 0) + 1;
      }
      printOnFailure('${e.key} sharpness ${p.sharpness}');
      expect(outcome.isTooBlurry, e.value == null, reason: e.key);
      expect(counts, e.value ?? <String, int>{}, reason: e.key);
    }
  }, skip: python == null || photos == null
      ? 'needs ORT_PYTHON and PADDY_PHOTOS' : false);
}
