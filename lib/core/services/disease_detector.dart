import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter_onnxruntime/flutter_onnxruntime.dart';
import 'package:image/image.dart' as img;

import '../../model/diagnosis_result.dart';

const _size = 768;
const _labels = [
  'bacterial_leaf_blight',
  'rice_blast',
  'brown_spot',
  'leaf_scald',
];

/// A photo below this sharpness is reported as blurry if nothing is found.
const blurThreshold = 100.0;

/// A photo darker than this on average (0 to 255) is too dark to judge.
const darkThreshold = 30.0;

class DetectionOutcome {
  final List<BoundingBoxes> detections;
  final int width, height;
  final double sharpness, processingTimeMs;

  /// Average brightness of the photo, 0 to 255.
  final double brightness;

  DetectionOutcome(this.detections, this.width, this.height, this.sharpness,
      this.processingTimeMs,
      {this.brightness = 255});

  /// A very dark photo with nothing found says nothing about the leaf.
  bool get isTooDark => detections.isEmpty && brightness < darkThreshold;

  /// Blur only matters when nothing was found: the model reads some soft
  /// photos correctly, and those shouldn't be turned away.
  bool get isTooBlurry => detections.isEmpty && sharpness < blurThreshold;
}

/// Finds paddy leaf diseases on the phone, without internet.
class DiseaseDetector {
  DiseaseDetector._();
  static final DiseaseDetector instance = DiseaseDetector._();

  Future<OrtSession>? _session;

  Future<OrtSession> _load() => _session ??= OnnxRuntime()
          .createSessionFromAsset('assets/models/paddy_disease.onnx',
              options: OrtSessionOptions(intraOpNumThreads: 4))
          .catchError((Object e) {
        _session = null; // Allow another try.
        throw Exception('Could not load the detection model: $e');
      });

  Future<DetectionOutcome> detect(Uint8List photo) async {
    final prepared = await compute(preparePhoto, photo);
    final session = await _load();
    final input =
        await OrtValue.fromList(prepared.pixels, [1, 3, _size, _size]);
    try {
      final timer = Stopwatch()..start();
      final outputs = await session.run({session.inputNames.first: input});
      final elapsed = timer.elapsedMicroseconds / 1000;
      final output = outputs[session.outputNames.first]!;
      try {
        final values = (await output.asFlattenedList()).cast<num>();
        return DetectionOutcome(decodeBoxes(values, prepared), prepared.width,
            prepared.height, prepared.sharpness, elapsed,
            brightness: prepared.brightness);
      } finally {
        await output.dispose();
      }
    } finally {
      await input.dispose();
    }
  }
}

class PreparedPhoto {
  final Float32List pixels;
  final int width, height, padX, padY;
  final double scale, sharpness, brightness;
  PreparedPhoto(this.pixels, this.width, this.height, this.padX, this.padY,
      this.scale, this.sharpness,
      {this.brightness = 255});
}

/// Turns the photo upright, measures sharpness, and fits it in a square with
/// grey bars, the same way the model was used on the server.
PreparedPhoto preparePhoto(Uint8List bytes) {
  final decoded = img.decodeImage(bytes);
  if (decoded == null) throw Exception('This photo format is not supported.');
  final photo = img.bakeOrientation(decoded);

  final scale = min(_size / photo.width, _size / photo.height);
  final w = max(1, (photo.width * scale).round());
  final h = max(1, (photo.height * scale).round());
  final resized = img.copyResize(photo,
      width: w, height: h, interpolation: img.Interpolation.linear);

  final padX = (_size - w) ~/ 2, padY = (_size - h) ~/ 2;
  const n = _size * _size;
  final pixels = Float32List(3 * n)..fillRange(0, 3 * n, 114 / 255);
  for (final p in resized) {
    final i = (p.y + padY) * _size + p.x + padX;
    pixels[i] = p.r / p.maxChannelValue;
    pixels[n + i] = p.g / p.maxChannelValue;
    pixels[2 * n + i] = p.b / p.maxChannelValue;
  }

  // The server measured sharpness on the photo itself, shrunk but not enlarged.
  final forSharpness = scale < 1
      ? img.copyResize(photo,
          width: w, height: h, interpolation: img.Interpolation.average)
      : photo;
  return PreparedPhoto(pixels, photo.width, photo.height, padX, padY, scale,
      _sharpness(forSharpness),
      brightness: _brightness(forSharpness));
}

double _brightness(img.Image photo) {
  var sum = 0.0;
  for (final p in photo) {
    sum +=
        (0.299 * p.r + 0.587 * p.g + 0.114 * p.b) * 255 / p.maxChannelValue;
  }
  return sum / (photo.width * photo.height);
}

/// Variance of the Laplacian: low when a photo has few sharp edges.
double _sharpness(img.Image photo) {
  final w = photo.width, h = photo.height;
  final grey = Float64List(w * h);
  for (final p in photo) {
    grey[p.y * w + p.x] =
        (0.299 * p.r + 0.587 * p.g + 0.114 * p.b) * 255 / p.maxChannelValue;
  }
  if (w < 3 || h < 3) return 0;
  double sum = 0, squares = 0;
  for (var y = 1; y < h - 1; y++) {
    for (var x = 1; x < w - 1; x++) {
      final i = y * w + x;
      final v = grey[i - 1] +
          grey[i + 1] +
          grey[i - w] +
          grey[i + w] -
          4 * grey[i];
      sum += v;
      squares += v * v;
    }
  }
  final count = (w - 2) * (h - 2);
  final mean = sum / count;
  return squares / count - mean * mean;
}

/// Turns the model's flattened [1, 8, anchors] output into boxes in photo
/// pixels, keeping the best of any that overlap for the same disease.
List<BoundingBoxes> decodeBoxes(
  List<num> output,
  PreparedPhoto photo, {
  double minConfidence = 0.5,
  double maxOverlap = 0.7,
}) {
  final n = output.length ~/ (4 + _labels.length);
  final found = <BoundingBoxes>[];
  for (var i = 0; i < n; i++) {
    var best = 0;
    var confidence = 0.0;
    for (var c = 0; c < _labels.length; c++) {
      final v = output[(4 + c) * n + i].toDouble();
      if (v > confidence) {
        confidence = v;
        best = c;
      }
    }
    if (confidence < minConfidence) continue;
    double toX(num v) =>
        ((v - photo.padX) / photo.scale).clamp(0, photo.width).toDouble();
    double toY(num v) =>
        ((v - photo.padY) / photo.scale).clamp(0, photo.height).toDouble();
    final cx = output[i], cy = output[n + i];
    final halfW = output[2 * n + i] / 2, halfH = output[3 * n + i] / 2;
    final x1 = toX(cx - halfW), x2 = toX(cx + halfW);
    final y1 = toY(cy - halfH), y2 = toY(cy + halfH);
    found.add(BoundingBoxes(
      label: _labels[best],
      confidence: confidence,
      x1: x1,
      y1: y1,
      x2: x2,
      y2: y2,
      width: x2 - x1,
      height: y2 - y1,
    ));
  }
  found.sort((a, b) => b.confidence.compareTo(a.confidence));
  final kept = <BoundingBoxes>[];
  for (final box in found) {
    if (kept.every(
        (k) => k.label != box.label || _overlap(k, box) <= maxOverlap)) {
      kept.add(box);
    }
  }
  return kept;
}

double _overlap(BoundingBoxes a, BoundingBoxes b) {
  final w = max(0.0, min(a.x2, b.x2) - max(a.x1, b.x1));
  final h = max(0.0, min(a.y2, b.y2) - max(a.y1, b.y1));
  final union = a.width * a.height + b.width * b.height - w * h;
  return union <= 0 ? 0 : w * h / union;
}
