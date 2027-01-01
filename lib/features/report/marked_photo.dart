import 'dart:io';
import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import 'package:http/http.dart' as http;
import 'package:image/image.dart' as img;

import '../../core/theme/look.dart';
import '../../core/utils/scan_image.dart';
import '../../model/model.dart';

/// The longest side of the photo in a report, to keep files easy to send.
const _maxSide = 1600;

/// The scan's photo as a JPEG with a box around each mark, or null when the
/// photo cannot be read.
Future<Uint8List?> markedPhoto(
    String location, List<BoundingBoxes> marks) async {
  try {
    final Uint8List bytes;
    if (isCloudImage(location)) {
      final response = await http
          .get(Uri.parse(location))
          .timeout(const Duration(seconds: 10));
      if (response.statusCode != 200) return null;
      bytes = response.bodyBytes;
    } else {
      bytes = await File(location).readAsBytes();
    }
    return await drawMarks(bytes, marks);
  } catch (e) {
    debugPrint('Report photo error: $e');
    return null;
  }
}

Future<Uint8List> drawMarks(Uint8List bytes, List<BoundingBoxes> marks) async {
  final codec = await ui.instantiateImageCodec(bytes);
  final original = (await codec.getNextFrame()).image;
  final scale = min(1.0, _maxSide / max(original.width, original.height));
  final width = (original.width * scale).round();
  final height = (original.height * scale).round();

  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  canvas.drawImageRect(
      original,
      Rect.fromLTWH(
          0, 0, original.width.toDouble(), original.height.toDouble()),
      Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble()),
      Paint()..filterQuality = FilterQuality.medium);
  final line = max(3.0, max(width, height) * .006);
  for (final mark in marks) {
    final box = RRect.fromRectAndRadius(
        Rect.fromLTRB(
            mark.x1 * scale, mark.y1 * scale, mark.x2 * scale, mark.y2 * scale),
        Radius.circular(line * 2));
    Paint stroke(Color color, double width) => Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..color = color;
    canvas.drawRRect(box, stroke(const Color(0xFFFFFFFF), line * 2));
    canvas.drawRRect(box, stroke(markColor(mark.label), line));
  }
  final picture = recorder.endRecording();
  final drawn = await picture.toImage(width, height);
  final pixels = (await drawn.toByteData(format: ui.ImageByteFormat.rawRgba))!;
  original.dispose();
  drawn.dispose();
  picture.dispose();
  codec.dispose();
  return compute(_toJpeg, (pixels.buffer, width, height));
}

Uint8List _toJpeg((ByteBuffer, int, int) photo) => img.encodeJpg(
    img.Image.fromBytes(
        width: photo.$2,
        height: photo.$3,
        bytes: photo.$1,
        numChannels: 4,
        order: img.ChannelOrder.rgba),
    quality: 85);
