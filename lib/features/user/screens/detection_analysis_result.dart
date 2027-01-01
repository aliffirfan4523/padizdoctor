import '../../../core/l10n/tr.dart';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/theme/look.dart';
import '../../../core/utils/disease_info.dart';
import '../../../core/utils/format_Name.dart';
import '../../../core/utils/scan_image.dart';
import '../../../core/utils/scan_time.dart';
import '../../../core/widgets/look_widgets.dart';
import '../../../core/widgets/photo_area.dart';
import '../../../model/model.dart';
import '../../camera_gallery/screens/scan_tips.dart';
import '../../guide/screens/disease_guide.dart';
import '../services/my_history_service.dart';
import '../widgets/DiagnosticReportCard.dart';
import '../widgets/ai_description.dart';
import '../../../core/widgets/status_bar_cover.dart';

class AnalysisResultsScreen extends StatefulWidget {
  final String recordId;
  final String imageId;
  final String userId;
  final Map<String, dynamic>? cachedImageData;
  final Map<String, dynamic>? cachedRecordData;

  const AnalysisResultsScreen({
    super.key,
    required this.recordId,
    required this.imageId,
    required this.userId,
    this.cachedImageData,
    this.cachedRecordData,
  });

  @override
  State<AnalysisResultsScreen> createState() => _AnalysisResultsScreenState();
}

class _AnalysisResultsScreenState extends State<AnalysisResultsScreen> {
  late final _scan = fetchFullAnalysisData(
    widget.recordId,
    widget.imageId,
    cachedImageData: widget.cachedImageData,
    cachedRecordData: widget.cachedRecordData,
  ).then(ScanResult.fromData);
  final _shareKey = GlobalKey();
  String? _sharing; // The disease shown on the picture being shared.

  Future<void> _share(ScanResult scan, String diseaseId) async {
    setState(() => _sharing = diseaseId);
    try {
      await precacheImage(scanImageProvider(scan.photo), context,
          onError: (_, __) {});
      // The report loads its own copy of the photo after its first frame.
      await Future.delayed(const Duration(milliseconds: 600));
      await WidgetsBinding.instance.endOfFrame;
      final report = _shareKey.currentContext!.findRenderObject()!
          as RenderRepaintBoundary;
      final picture = await report.toImage(
          pixelRatio: (3200 / report.size.width).clamp(3.0, 6.0));
      final bytes = await picture.toByteData(format: ui.ImageByteFormat.png);
      picture.dispose();
      final folder = await getTemporaryDirectory();
      final file = File('${folder.path}/diagnosis_report.png');
      await file.writeAsBytes(bytes!.buffer.asUint8List());
      await Share.shareXFiles([XFile(file.path)],
          text: tr('My padi leaf scan from PadizDoctor'));
    } catch (e) {
      debugPrint('Sharing failed: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(tr('Could not make the picture to share.'))));
      }
    } finally {
      if (mounted) setState(() => _sharing = null);
    }
  }

  Future<void> _delete() async {
    if (!await confirmDelete(context) || !mounted) return;
    try {
      // Older scans in the cloud can wait forever without internet.
      await deleteDiagnosisRecord(
              widget.recordId, widget.userId, widget.imageId)
          .timeout(const Duration(seconds: 10));
      if (mounted) Navigator.pop(context);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(tr('Could not delete this scan.'))));
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<ScanResult>(
        future: _scan,
        builder: (context, snapshot) {
          final scan = snapshot.data;
          if (scan == null) {
            return Scaffold(
              appBar: AppBar(),
              body: Center(
                child: snapshot.hasError
                    ? Text(tr('Could not open this scan.'),
                        style: Look.of(context).bodyText)
                    : const CircularProgressIndicator(),
              ),
            );
          }
          return Stack(children: [
            if (_sharing != null)
              // Off the screen: only drawn to make a picture of it.
              Positioned(
                left: -2000,
                top: -2000,
                child: RepaintBoundary(
                  key: _shareKey,
                  child: Theme(
                    data: Look.theme(Brightness.light),
                    child: Material(
                      child: DiagnosticReportCard(
                        image: scan.data['image'],
                        record: scan.data['record'],
                        results: scan.data['results'],
                        diseases: scan.data['diseases'],
                        allSuggestions: scan.data['suggestions'],
                        detections: scan.marks,
                        activeLabel: _sharing,
                      ),
                    ),
                  ),
                ),
              ),
            Positioned.fill(
              child: ResultView(
                scan: scan,
                sharing: _sharing != null,
                onShare: (id) => _share(scan, id),
                onDelete: _delete,
              ),
            ),
          ]);
        },
      );
}

/// One disease found in a scan, with what the result screen says about it.
class FoundDisease {
  final String id, name, organic, chemical, symptoms, source;

  /// 0 to 100.
  final int match;
  final int marks;
  const FoundDisease(
      {required this.id,
      required this.name,
      required this.match,
      required this.marks,
      required this.organic,
      required this.chemical,
      required this.symptoms,
      required this.source});
}

/// A saved scan, ready to show.
class ScanResult {
  /// As returned by [fetchFullAnalysisData].
  final Map<String, dynamic> data;
  final List<FoundDisease> diseases;
  final List<BoundingBoxes> marks;
  final DateTime? time;
  final String? place;
  final String photo;
  ScanResult._(
      this.data, this.diseases, this.marks, this.time, this.place, this.photo);

  factory ScanResult.fromData(Map<String, dynamic> data) {
    final diseases = <FoundDisease>[];
    final marks = <BoundingBoxes>[];
    for (final result in data['results'] as List) {
      final id = result['disease_id'] as String? ?? 'Healthy';
      if (id == 'Healthy') continue;
      final own = [
        for (final b in result['bounding_boxes'] as List? ?? const [])
          _mark(b as Map, id)
      ];
      marks.addAll(own);
      final guide = diseaseGuide(id);
      final info = data['diseases'][id] as Map?;
      final advice = (data['suggestions'] as List)
          .cast<Map>()
          .where((s) => s['id'] == result['id'])
          .firstOrNull;
      // Scans made before V2 keep the advice that was written for them.
      final written = advice != null && advice['type'] != 'Built-in guide'
          ? _methods(advice['text'] as String? ?? '')
          : null;
      diseases.add(FoundDisease(
        id: id,
        name: guide?.name ?? formatName(info?['disease_name'] ?? id),
        match: ((result['confidence_score'] as num? ?? 0) * 100).round(),
        marks: own.length,
        organic: written?.$1 ?? guide?.care.join(' ') ?? '',
        chemical: written?.$2 ?? guide?.chemical ?? '',
        symptoms: guide?.symptoms.join(' ') ??
            (result['symptoms'] as String? ?? '').trim(),
        source: written == null
            ? tr('From the built-in guide.')
            : tr('Written by AI when this scan was made.'),
      ));
    }
    diseases.sort((a, b) => b.match.compareTo(a.match));
    final record = data['record'] as Map? ?? const {};
    final time = record['timestamp'];
    final lat = record['latitude'] as num?, lng = record['longitude'] as num?;
    return ScanResult._(
      data,
      diseases,
      marks,
      time is Timestamp
          ? time.toDate()
          : time is String
              ? DateTime.tryParse(time)
              : null,
      record['location_name'] as String? ??
          (lat == null || lng == null
              ? null
              : '${lat.toStringAsFixed(4)}, ${lng.toStringAsFixed(4)}'),
      (data['image'] as Map)['file_name'] as String? ?? '',
    );
  }

  static BoundingBoxes _mark(Map b, String diseaseId) {
    double n(String key) => (b[key] as num? ?? 0).toDouble();
    return BoundingBoxes(
        label: b['label'] as String? ?? diseaseId,
        x1: n('x1'),
        y1: n('y1'),
        x2: n('x2'),
        y2: n('y2'),
        width: n('x2') - n('x1'),
        height: n('y2') - n('y1'),
        confidence: n('confidence'));
  }

  static (String, String) _methods(String text) {
    final chemicalAt =
        text.toLowerCase().indexOf(RegExp(r'chemical:', caseSensitive: false));
    String clean(String part) => part
        .replaceFirst(
            RegExp(r'^\s*(organic|chemical):\s*', caseSensitive: false), '')
        .trim();
    return chemicalAt < 0
        ? (clean(text), '')
        : (
            clean(text.substring(0, chemicalAt)),
            clean(text.substring(chemicalAt))
          );
  }
}

class ResultView extends StatefulWidget {
  final ScanResult scan;
  final bool sharing;
  final void Function(String diseaseId) onShare;
  final VoidCallback onDelete;
  const ResultView(
      {super.key,
      required this.scan,
      this.sharing = false,
      required this.onShare,
      required this.onDelete});

  @override
  State<ResultView> createState() => _ResultViewState();
}

class _ResultViewState extends State<ResultView> {
  var _disease = 0;
  var _symptoms = false;

  ScanResult get scan => widget.scan;

  /// One label for each disease, on its clearest mark.
  String? _label(BoundingBoxes mark) {
    final own = scan.marks.where((m) => m.label == mark.label);
    if (own.any((m) => m.confidence > mark.confidence)) return null;
    if (own.firstWhere((m) => m.confidence == mark.confidence) != mark) {
      return null;
    }
    final percent = '${(mark.confidence * 100).round()}%';
    return scan.diseases.length == 1
        ? '${scan.diseases.single.name} $percent'
        : percent;
  }

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    final found = scan.diseases;
    final image = scanImageProvider(scan.photo);
    final marks =
        scan.marks.length == 1
            ? tr('1 mark')
            : tr('{n} marks', {'n': scan.marks.length});
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: look.panel,
        body: StatusBarCover(child: LayoutBuilder(
          builder: (context, screen) => SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: screen.maxHeight),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  PhotoArea(
                    image: image,
                    marks: scan.marks,
                    labelOf: _label,
                    semanticLabel: found.isEmpty
                        ? tr('Scanned photo')
                        : tr('Scanned photo with {marks} boxed', {'marks': marks}),
                    onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => FullPhotoScreen(
                                image: image,
                                marks: scan.marks,
                                labelOf: _label))),
                    children: [
                      PhotoTopBar(
                        leading: PhotoButton(Icons.arrow_back_rounded, tr('Back'),
                            () => Navigator.pop(context)),
                        actions: [
                          PhotoButton(
                              widget.sharing
                                  ? Icons.hourglass_top_rounded
                                  : Icons.share_rounded,
                              tr('Share'),
                              widget.sharing
                                  ? null
                                  : () => widget.onShare(found.isEmpty
                                      ? 'Healthy'
                                      : found[_disease].id)),
                          PhotoButton(Icons.delete_outline_rounded, tr('Delete'),
                              widget.onDelete),
                        ],
                      ),
                    ],
                  ),
                  Padding(
                    padding: EdgeInsets.fromLTRB(
                        22, 0, 22, 28 + MediaQuery.paddingOf(context).bottom),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: found.isEmpty
                          ? _nothingFound(look)
                          : _diseases(look, found),
                    ),
                  ),
                ],
              ),
            ),
          ),
        )),
      ),
    );
  }

  Widget _note(Look look, IconData icon, String text) => Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: look.green),
          const SizedBox(width: 10),
          Expanded(child: Text(text, style: look.small(14))),
        ],
      );

  List<Widget> _nothingFound(Look look) => [
        Row(children: [
          Expanded(child: Text(tr('No disease detected'), style: look.title(28))),
          const SizedBox(width: 12),
          const IconDisc(Icons.check_circle_rounded, size: 56),
        ]),
        const SizedBox(height: 16),
        Text(
            tr('None of the 4 diseases this app knows were found. The leaf may '
            'still have another problem, such as pests or lack of nutrients.'),
            style: look.bodyText),
        const SizedBox(height: 16),
        if (scan.time case final time?)
          _note(
              look,
              isCloudImage(scan.photo)
                  ? Icons.cloud_outlined
                  : Icons.smartphone_rounded,
              tr(
                  isCloudImage(scan.photo)
                      ? 'Scanned, {time}.'
                      : 'Saved on this phone, {time}.',
                  {'time': scanTimeInText(time)})),
        ..._place(look),
        const SizedBox(height: 24),
        BigButton(tr('Scan closer to the marks'),
            icon: Icons.center_focus_strong_rounded,
            onTap: () => startScan(context)),
        const SizedBox(height: 10),
        BigButton(tr('Open disease guide'),
            kind: ButtonKind.soft, onTap: () => openGuide(context)),
      ];

  List<Widget> _place(Look look) => [
        if (scan.place case final place?) ...[
          const SizedBox(height: 8),
          _note(look, Icons.place_rounded, place),
        ],
      ];

  List<Widget> _diseases(Look look, List<FoundDisease> found) {
    final disease = found[_disease];
    final guide = diseaseGuide(disease.id);
    String count(int n) => n == 1 ? tr('1 mark') : tr('{n} marks', {'n': n});
    final time = scan.time == null ? '' : ', ${scanTimeInText(scan.time!)}';

    return [
      if (found.length == 1)
        Row(children: [
          Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(disease.name, style: look.title(32)),
              const SizedBox(height: 3),
              Text(
                  tr('{marks} found{time}',
                      {'marks': count(disease.marks), 'time': time}),
                  style: look.small()),
            ]),
          ),
          const SizedBox(width: 12),
          _MatchRing(disease.match),
        ])
      else ...[
        Text(tr('{n} diseases found', {'n': found.length}), style: look.title(30)),
        const SizedBox(height: 4),
        Text(tr('Their marks can look alike, so check each one.'),
            style: look.bodyText.copyWith(color: look.muted)),
        const SizedBox(height: 20),
        for (var i = 0; i < found.length; i += 2)
          Padding(
            padding: EdgeInsets.only(top: i == 0 ? 0 : 10),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: _choice(look, i, count)),
                  const SizedBox(width: 10),
                  Expanded(
                      child: i + 1 < found.length
                          ? _choice(look, i + 1, count)
                          : const SizedBox()),
                ],
              ),
            ),
          ),
      ],
      ..._place(look),
      const SizedBox(height: 20),
      Wrap(spacing: 8, runSpacing: 8, children: [
        PillTab(tr('What to do'),
            selected: !_symptoms,
            onTap: () => setState(() => _symptoms = false)),
        PillTab(tr('Symptoms'),
            selected: _symptoms, onTap: () => setState(() => _symptoms = true)),
        if (guide != null)
          PillTab(tr('Guide'), onTap: () => openGuide(context, guide)),
      ]),
      const SizedBox(height: 20),
      if (guide != null) AiDescription(guide),
      if (_symptoms)
        Text(disease.symptoms.isEmpty ? tr('No symptoms saved.') : disease.symptoms,
            style: look.bodyText)
      else ...[
        if (disease.organic.isNotEmpty)
          _method(look, Icons.spa_rounded, look.green, look.paleGreen,
              tr('Organic method'), disease.organic),
        if (disease.chemical.isNotEmpty)
          _method(look, Icons.science_rounded, look.blue, look.paleBlue,
              tr('Chemical method'), disease.chemical),
        _note(look, Icons.menu_book_rounded, disease.source),
      ],
      const SizedBox(height: 20),
      Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
            color: look.warnBackground,
            borderRadius: BorderRadius.circular(22)),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(Icons.warning_rounded, size: 24, color: look.warnIcon),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
                tr('This result can be wrong. Ask an agriculture officer before '
                'you use any chemical.'),
                style: look.small().copyWith(
                    color: look.warnText,
                    fontWeight: FontWeight.w500,
                    height: 1.45)),
          ),
        ]),
      ),
    ];
  }

  Widget _choice(Look look, int index, String Function(int) count) {
    final disease = scan.diseases[index];
    final selected = index == _disease;
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? look.paleGreen : look.panel,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: BorderSide(color: selected ? look.green : look.line, width: 2),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => setState(() => _disease = index),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  Container(
                    width: 15,
                    height: 15,
                    margin: const EdgeInsets.only(right: 8),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(5),
                      border:
                          Border.all(color: markColor(disease.id), width: 3),
                    ),
                  ),
                  Expanded(child: Text(disease.name, style: look.rowTitle)),
                ]),
                const SizedBox(height: 4),
                Text(
                    tr('{n}% match, {marks}',
                        {'n': disease.match, 'marks': count(disease.marks)}),
                    style: look.small(14)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _method(Look look, IconData icon, Color ink, Color back, String title,
          String text) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 20),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          IconDisc(icon, color: ink, background: back),
          const SizedBox(width: 14),
          Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: look.rowTitle),
              const SizedBox(height: 3),
              Text(text, style: look.bodyText),
            ]),
          ),
        ]),
      );
}

class _MatchRing extends StatelessWidget {
  final int percent;
  const _MatchRing(this.percent);

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    return Semantics(
      label: tr('{n}% match', {'n': percent}),
      excludeSemantics: true,
      child: SizedBox.square(
        dimension: 70,
        child: Stack(alignment: Alignment.center, children: [
          Positioned.fill(
            child: Padding(
              padding: const EdgeInsets.all(3.75),
              child: CircularProgressIndicator(
                  value: percent / 100,
                  strokeWidth: 7.5,
                  color: look.green,
                  backgroundColor: look.ringTrack),
            ),
          ),
          Text('$percent%',
              textScaler: TextScaler.noScaling,
              style: look.title(17).copyWith(letterSpacing: 0)),
        ]),
      ),
    );
  }
}
