import '../../../core/l10n/tr.dart';
import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:camera/camera.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart' show Geolocator;
import 'package:get_it/get_it.dart';
import 'package:image/image.dart' as img;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:photo_manager/photo_manager.dart';

import '../../../core/theme/look.dart';
import '../../../core/utils/photo_layout.dart';
import '../../../core/widgets/look_widgets.dart';
import '../services/gallery_service.dart';
import 'image_preview.dart';
import 'photo_page.dart';
import 'scan_tips.dart';

/// What the live camera picture tells about the leaf in the frame.
enum CameraHint { none, steady, ready }

class GalleryPicker extends StatefulWidget {
  const GalleryPicker({super.key, this.followUpOf});

  /// The id of the scan this one checks again.
  final String? followUpOf;

  @override
  State<GalleryPicker> createState() => _GalleryPickerState();
}

class _GalleryPickerState extends State<GalleryPicker>
    with WidgetsBindingObserver {
  CameraController? _controller;
  bool _cameraOff = false;
  bool _starting = false;
  bool _taking = false;
  bool _flash = false;
  CameraHint _hint = CameraHint.none;
  DateTime? _greenSince;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _start();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller?.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // The camera may have been allowed in the phone settings just now.
    if (state == AppLifecycleState.resumed && _cameraOff) _start();
  }

  Future<void> _start() async {
    if (_starting) return;
    _starting = true;
    CameraController? controller;
    try {
      final cameras = GetIt.instance<List<CameraDescription>>();
      if (cameras.isEmpty) throw CameraException('none', 'No camera');
      controller = CameraController(
        cameras.first,
        ResolutionPreset.max,
        enableAudio: false,
        imageFormatGroup: Platform.isIOS
            ? ImageFormatGroup.bgra8888
            : ImageFormatGroup.yuv420,
      );
      await controller.initialize();
      // Without this the preview turns when the phone is held sideways.
      await controller.lockCaptureOrientation(DeviceOrientation.portraitUp);
      if (!mounted) return await controller.dispose();
      setState(() {
        _controller = controller;
        _cameraOff = false;
      });
      _watch();
    } catch (_) {
      try {
        await controller?.dispose();
      } catch (_) {}
      if (mounted) setState(() => _cameraOff = true);
    } finally {
      _starting = false;
    }
  }

  void _watch() {
    final controller = _controller;
    if (!mounted ||
        controller == null ||
        controller.value.isStreamingImages ||
        ModalRoute.of(context)?.isCurrent != true) {
      return;
    }
    _greenSince = null;
    controller.startImageStream(_look).catchError((_) {});
  }

  void _look(CameraImage image) {
    if (_taking || !mounted) return;
    final now = DateTime.now();
    if (greenShare(image) > .15) {
      _greenSince ??= now;
    } else {
      _greenSince = null;
    }
    final green =
        _greenSince == null ? 0 : now.difference(_greenSince!).inMilliseconds;
    final hint = green > 2000
        ? CameraHint.ready
        : green > 500
            ? CameraHint.steady
            : CameraHint.none;
    if (hint != _hint) setState(() => _hint = hint);
  }

  Future<void> _toggleFlash() async {
    try {
      await _controller!.setFlashMode(_flash ? FlashMode.off : FlashMode.torch);
      if (mounted) setState(() => _flash = !_flash);
    } catch (_) {
      _say(tr('This camera has no flash.'));
    }
  }

  Future<void> _takePicture(Size view, Rect frame) async {
    final controller = _controller;
    if (_taking || controller == null) return;
    setState(() => _taking = true);
    try {
      if (controller.value.isStreamingImages) {
        await controller.stopImageStream();
      }
      final preview = controller.value.previewSize!;
      final photo = await controller.takePicture();
      final folder = await getTemporaryDirectory();
      final path = await compute(
          cropToFrame,
          CropJob(
            source: photo.path,
            target: p.join(folder.path,
                'padiz_${DateTime.now().millisecondsSinceEpoch}.jpg'),
            // The plugin gives the preview size for a phone on its side.
            preview: Size(preview.shortestSide, preview.longestSide),
            view: view,
            frame: frame,
          ));
      if (mounted) await _review(File(path));
    } catch (_) {
      _say(tr('Could not take the photo. Please try again.'));
    } finally {
      if (mounted) {
        setState(() => _taking = false);
        _watch();
      }
    }
  }

  Future<void> _pick(Future<void> Function() pick) async {
    if (_taking) return;
    setState(() => _taking = true);
    try {
      if (_controller?.value.isStreamingImages ?? false) {
        await _controller!.stopImageStream();
      }
      await pick();
    } catch (_) {
      _say(tr('Could not open that photo.'));
    } finally {
      if (mounted) {
        setState(() => _taking = false);
        _watch();
      }
    }
  }

  Future<void> _review(File photo) => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ReviewCapturePage(
            followUpOf: widget.followUpOf,
            photo: PlatformFile(
                name: p.basename(photo.path),
                path: photo.path,
                size: photo.lengthSync()),
          ),
        ),
      );

  void _say(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _openGallery() async {
    final permission = await PhotoManager.requestPermissionExtend();
    if (!permission.hasAccess) return _openFilePicker();
    final albums = await PhotoManager.getAssetPathList(
      type: RequestType.image,
      onlyAll: true,
      filterOption: FilterOptionGroup(
        imageOption: const FilterOption(
            sizeConstraint: SizeConstraint(ignoreSize: true)),
        orders: [const OrderOption(type: OrderOptionType.createDate)],
      ),
    );
    final assets = albums.isEmpty
        ? const <AssetEntity>[]
        : await albums.first.getAssetListRange(start: 0, end: 100);
    if (assets.isEmpty) return _openFilePicker();
    if (!mounted) return;

    final look = Look.of(context);
    final asset = await showModalBottomSheet<AssetEntity>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: look.panel,
      clipBehavior: Clip.antiAlias,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(32))),
      builder: (context) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: .7,
        maxChildSize: .95,
        builder: (context, scroll) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 26, 22, 16),
              child: Text(tr('Choose a photo'), style: look.title(25)),
            ),
            Expanded(
              child: GridView.builder(
                controller: scroll,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3, crossAxisSpacing: 3, mainAxisSpacing: 3),
                itemCount: assets.length,
                itemBuilder: (context, i) => Semantics(
                  button: true,
                  label: tr('Photo {n}', {'n': i + 1}),
                  child: GestureDetector(
                    onTap: () => Navigator.pop(context, assets[i]),
                    child: AssetThumbnail(asset: assets[i]),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
    final file = await asset?.file;
    if (asset != null && file == null)
      return _say(tr('Could not open that photo.'));
    if (file != null) await _useFile(file.path);
  }

  Future<void> _openFilePicker() async {
    final picked = await pickPaddyImage();
    if (picked?.path != null) await _useFile(picked!.path!);
  }

  /// Copies a chosen photo first: Android can clear the picker's own copy.
  Future<void> _useFile(String path) async {
    final type = p.extension(path).toLowerCase();
    if (!const ['.jpg', '.jpeg', '.png', '.webp'].contains(type)) {
      return _say(tr('Please choose a JPG, PNG or WebP photo.'));
    }
    final file = File(path);
    if (await file.length() > 20 * 1024 * 1024) {
      return _say(tr('This photo is too large. The limit is 20 MB.'));
    }
    final folder = await getTemporaryDirectory();
    final copy = await file.copy(p.join(
        folder.path, 'padiz_${DateTime.now().millisecondsSinceEpoch}$type'));
    if (mounted) await _review(copy);
  }

  @override
  Widget build(BuildContext context) {
    if (_cameraOff) {
      return CameraOffView(
        onSettings: Geolocator.openAppSettings,
        onGallery: () => _pick(_openGallery),
      );
    }
    final controller = _controller;
    final size = controller?.value.previewSize;
    return CameraView(
      preview: controller == null || size == null
          ? const SizedBox()
          : FittedBox(
              fit: BoxFit.cover,
              child: SizedBox(
                width: size.shortestSide,
                height: size.longestSide,
                child: CameraPreview(controller),
              ),
            ),
      hint: _hint,
      busy: _taking || controller == null,
      flash: _flash,
      onFlash: _toggleFlash,
      onTake: _takePicture,
      onGallery: () => _pick(_openGallery),
    );
  }
}

/// The camera screen without the camera itself.
class CameraView extends StatelessWidget {
  final Widget preview;
  final CameraHint hint;
  final bool busy, flash;
  final VoidCallback onFlash, onGallery;
  final void Function(Size view, Rect frame) onTake;
  const CameraView(
      {super.key,
      required this.preview,
      this.hint = CameraHint.none,
      this.busy = false,
      this.flash = false,
      required this.onFlash,
      required this.onTake,
      required this.onGallery});

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    final safe = MediaQuery.paddingOf(context);
    final frameColor =
        hint == CameraHint.ready ? const Color(0xFF7ED3A0) : Colors.white;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: Look.photoBackground,
        body: LayoutBuilder(builder: (context, box) {
          final view = box.biggest;
          final panel = 170 + safe.bottom;
          final top = safe.top + 136;
          final frame = Rect.fromLTRB(26, top, view.width - 26,
              math.max(top + 120, view.height - panel - 44));
          return Stack(children: [
            Positioned.fill(child: ClipRect(child: preview)),
            const Positioned.fill(
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      stops: [0, .3],
                      colors: [Color(0x99000000), Colors.transparent],
                    ),
                  ),
                ),
              ),
            ),
            Positioned.fromRect(
              rect: frame,
              child: IgnorePointer(
                  child: CustomPaint(painter: FrameCorners(frameColor))),
            ),
            PhotoTopBar(
              leading: PhotoButton(
                  Icons.close_rounded, tr('Close'), () => Navigator.pop(context)),
              actions: [
                PhotoButton(
                    flash ? Icons.flash_on_rounded : Icons.flash_off_rounded,
                    flash ? tr('Turn the light off') : tr('Turn the light on'),
                    busy ? null : onFlash),
              ],
            ),
            Positioned(
              left: 26,
              right: 26,
              top: safe.top + 66,
              height: 64,
              child: Center(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Semantics(
                    liveRegion: true,
                    child: Text(
                      switch (hint) {
                        CameraHint.none => tr('Put the sick part in the middle'),
                        CameraHint.steady => tr('Hold still'),
                        CameraHint.ready => tr('Ready, take the photo'),
                      },
                      style: look.section.copyWith(
                          fontSize: 22,
                          color: Colors.white,
                          shadows: const [
                            Shadow(color: Colors.black54, blurRadius: 6)
                          ]),
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              height: panel,
              child: Container(
                padding: EdgeInsets.only(bottom: safe.bottom),
                decoration: BoxDecoration(
                    color: look.panel,
                    borderRadius:
                        const BorderRadius.vertical(top: Radius.circular(32))),
                child: Row(children: [
                  Expanded(
                    child: Center(
                      child: ToolButton(Icons.photo_library_rounded, tr('Gallery'),
                          busy ? null : onGallery,
                          size: 54),
                    ),
                  ),
                  Expanded(
                    child: Center(
                      child: Semantics(
                        button: true,
                        label: tr('Take photo'),
                        child: GestureDetector(
                          onTap: busy ? null : () => onTake(view, frame),
                          child: Container(
                            width: 92,
                            height: 92,
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(color: look.green, width: 5),
                            ),
                            child: busy
                                ? Padding(
                                    padding: const EdgeInsets.all(14),
                                    child: CircularProgressIndicator(
                                        color: look.green))
                                : DecoratedBox(
                                    decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: look.fill)),
                          ),
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: Center(
                      child: ToolButton(Icons.info_rounded, tr('Tips'),
                          () => showScanTips(context, button: tr('Got it')),
                          size: 54),
                    ),
                  ),
                ]),
              ),
            ),
          ]);
        }),
      ),
    );
  }
}

class CameraOffView extends StatelessWidget {
  final VoidCallback onSettings, onGallery;
  const CameraOffView(
      {super.key, required this.onSettings, required this.onGallery});

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    return PhotoPage(
      photo: (_) => Stack(children: [
        const Positioned.fill(child: ColoredBox(color: Look.photoBackground)),
        const Center(
            child: Icon(Icons.no_photography_rounded,
                size: 72, color: Colors.white54)),
        PhotoTopBar(
            leading: PhotoButton(
                Icons.close_rounded, tr('Close'), () => Navigator.pop(context))),
        const PanelTop(),
      ]),
      panel: [
        Text(tr('Allow the camera'), style: look.title(27)),
        const SizedBox(height: 5),
        Text(
            tr('PadizDoctor needs the camera to take a photo of the leaf. Turn it '
            'on in your phone settings.'),
            style: look.bodyText.copyWith(color: look.muted)),
        const SizedBox(height: 20),
        BigButton(tr('Open phone settings'), onTap: onSettings),
        const SizedBox(height: 10),
        BigButton(tr('Choose from gallery'),
            icon: Icons.photo_library_rounded,
            kind: ButtonKind.soft,
            onTap: onGallery),
      ],
    );
  }
}

/// How much of the middle of the picture is green, from 0 to 1.
double greenShare(CameraImage image) {
  try {
    int greenCount = 0;
    int totalCount = 0;

    final int width = image.width;
    final int height = image.height;

    // Sample a central square representing the detection frame
    final int boxSize = (math.min(width, height) * 0.5).toInt();
    final int startX = (width - boxSize) ~/ 2;
    final int startY = (height - boxSize) ~/ 2;

    if (image.format.group == ImageFormatGroup.yuv420) {
      final int uvRowStride = image.planes[1].bytesPerRow;
      final int uvPixelStride = image.planes[1].bytesPerPixel ?? 1;

      for (int y = startY; y < startY + boxSize; y += 10) {
        for (int x = startX; x < startX + boxSize; x += 10) {
          final int uvIndex = uvPixelStride * (x ~/ 2) + uvRowStride * (y ~/ 2);
          if (uvIndex < image.planes[1].bytes.length &&
              uvIndex < image.planes[2].bytes.length) {
            final int u = image.planes[1].bytes[uvIndex];
            final int v = image.planes[2].bytes[uvIndex];
            // YCbCr: green typically has low Cb (U) and low Cr (V)
            if (u < 115 && v < 115) {
              greenCount++;
            }
            totalCount++;
          }
        }
      }
    } else if (image.format.group == ImageFormatGroup.bgra8888) {
      final int rowStride = image.planes[0].bytesPerRow;
      for (int y = startY; y < startY + boxSize; y += 10) {
        for (int x = startX; x < startX + boxSize; x += 10) {
          final int index = y * rowStride + x * 4;
          if (index + 2 < image.planes[0].bytes.length) {
            final int b = image.planes[0].bytes[index];
            final int g = image.planes[0].bytes[index + 1];
            final int r = image.planes[0].bytes[index + 2];
            if (g > r + 10 && g > b + 10 && g > 60) {
              greenCount++;
            }
            totalCount++;
          }
        }
      }
    }
    return totalCount == 0 ? 0 : greenCount / totalCount;
  } catch (_) {
    return 0;
  }
}

class CropJob {
  final String source, target;
  final Size preview, view;
  final Rect frame;
  const CropJob(
      {required this.source,
      required this.target,
      required this.preview,
      required this.view,
      required this.frame});
}

/// Keeps the part of a camera photo that was inside the frame on the screen.
/// Returns the path of the photo to use.
String cropToFrame(CropJob job) {
  final decoded = img.decodeImage(File(job.source).readAsBytesSync());
  if (decoded == null) return job.source;
  final photo = img.bakeOrientation(decoded);
  // Taken with the phone on its side: the frame doesn't match, so keep it all.
  if (photo.width > photo.height) return job.source;
  final crop = frameInPhoto(
    photo: Size(photo.width.toDouble(), photo.height.toDouble()),
    preview: job.preview,
    view: job.view,
    frame: job.frame,
  );
  final result = img.copyCrop(photo,
      x: crop.left.floor(),
      y: crop.top.floor(),
      width: crop.width.floor(),
      height: crop.height.floor());
  File(job.target).writeAsBytesSync(img.encodeJpg(result, quality: 95));
  return job.target;
}

/// White corners of the camera and crop frames.
class FrameCorners extends CustomPainter {
  final Color color;
  final double length, radius;
  const FrameCorners(this.color, {this.length = 40, this.radius = 28});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    for (final (x, y, dx, dy) in [
      (0.0, 0.0, 1.0, 1.0),
      (size.width, 0.0, -1.0, 1.0),
      (0.0, size.height, 1.0, -1.0),
      (size.width, size.height, -1.0, -1.0),
    ]) {
      canvas.drawPath(
          Path()
            ..moveTo(x, y + dy * length)
            ..lineTo(x, y + dy * radius)
            ..quadraticBezierTo(x, y, x + dx * radius, y)
            ..lineTo(x + dx * length, y),
          paint);
    }
  }

  @override
  bool shouldRepaint(FrameCorners old) =>
      old.color != color || old.length != length || old.radius != radius;
}

class AssetThumbnail extends StatelessWidget {
  final AssetEntity asset;

  const AssetThumbnail({super.key, required this.asset});

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Uint8List?>(
      future: asset.thumbnailDataWithSize(const ThumbnailSize(200, 200)),
      builder: (_, snapshot) {
        final bytes = snapshot.data;
        if (bytes == null) return Container(color: Colors.grey.shade200);
        return Image.memory(bytes, fit: BoxFit.cover);
      },
    );
  }
}
