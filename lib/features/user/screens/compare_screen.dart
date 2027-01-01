import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/l10n/tr.dart';
import '../../../core/theme/look.dart';
import '../../../core/utils/disease_info.dart';
import '../../../core/utils/follow_up.dart';
import '../../../core/utils/format_Name.dart';
import '../../../core/utils/scan_image.dart';
import '../../../core/widgets/photo_area.dart';
import '../../../model/model.dart';

/// Two scans of the same spot, side by side.
class CompareScreen extends StatelessWidget {
  final Map<String, dynamic> earlier, later;
  const CompareScreen({super.key, required this.earlier, required this.later});

  static String _name(String id) => diseaseGuide(id)?.name ?? formatName(id);

  static List<BoundingBoxes> _marks(Map<String, dynamic> scan) {
    final marks = <BoundingBoxes>[];
    for (final result in scan['results'] as List) {
      for (final b in result['bounding_boxes'] as List? ?? const []) {
        double n(String key) => (b[key] as num? ?? 0).toDouble();
        marks.add(BoundingBoxes(
            label: b['label'] as String? ?? result['disease_id'] as String,
            x1: n('x1'),
            y1: n('y1'),
            x2: n('x2'),
            y2: n('y2'),
            width: n('x2') - n('x1'),
            height: n('y2') - n('y1'),
            confidence: n('confidence')));
      }
    }
    return marks;
  }

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(tr('Compare'))),
      body: ListView(
        padding: EdgeInsets.fromLTRB(
            16, 8, 16, 34 + MediaQuery.paddingOf(context).bottom),
        children: [
          Text(compareScans(earlier, later, _name), style: look.title(23)),
          const SizedBox(height: 16),
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(child: _side(context, tr('Before'), earlier)),
            const SizedBox(width: 12),
            Expanded(child: _side(context, tr('After'), later)),
          ]),
          const SizedBox(height: 18),
          Text(
              tr('Tap a photo to zoom in. The number of marks also depends on '
                  'how close the photo was taken, so compare the photos too.'),
              style: look.small()),
        ],
      ),
    );
  }

  Widget _side(BuildContext context, String title, Map<String, dynamic> scan) {
    final look = Look.of(context);
    final image = scanImageProvider(scan['image']['file_name'] as String);
    final marks = _marks(scan);
    final found = marksByDisease(scan);
    final time = scanTime(scan);
    void zoom() => Navigator.push(
        context,
        MaterialPageRoute(
            builder: (_) => FullPhotoScreen(image: image, marks: marks)));

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(title, style: look.rowTitle),
      if (time != null)
        Text(DateFormat('d MMM yyyy').format(time), style: look.small(14)),
      const SizedBox(height: 8),
      Semantics(
        button: true,
        label: '$title: ${tr('photo')}',
        child: GestureDetector(
          onTap: zoom,
          child: AspectRatio(
            aspectRatio: 3 / 4,
            child: ColoredBox(
              color: Look.photoBackground,
              child: ImageSizeBuilder(
                image: image,
                builder: (_, size, failed) => size == null
                    ? Icon(
                        failed
                            ? Icons.broken_image_rounded
                            : Icons.image_rounded,
                        color: Colors.white54)
                    : Center(
                        child: AspectRatio(
                          aspectRatio: size.aspectRatio,
                          child: MarkedPhoto(
                              image: image, size: size, marks: marks),
                        ),
                      ),
              ),
            ),
          ),
        ),
      ),
      const SizedBox(height: 8),
      if (found.isEmpty)
        Text(tr('No disease'), style: look.small())
      else
        for (final MapEntry(:key, :value) in found.entries)
          Text(
              '${_name(key)}: '
              '${value == 1 ? tr('1 mark') : tr('{n} marks', {'n': value})}',
              style: look.small()),
    ]);
  }
}
