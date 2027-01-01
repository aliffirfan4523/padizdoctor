import 'package:intl/intl.dart';

import '../../core/l10n/tr.dart';
import '../../core/utils/crop_stage.dart';
import '../../model/field.dart';
import '../../model/model.dart';
import '../user/screens/detection_analysis_result.dart';

/// One scan as sent to an agriculture officer. The picture and the PDF are
/// both made from this.
class ScanReport {
  final DateTime? time;
  final String? place;
  final double? latitude, longitude;
  final String sender, note;

  /// The field the scan was filed under, if any.
  final Field? field;
  final List<FoundDisease> diseases;
  final List<BoundingBoxes> marks;

  const ScanReport({
    this.time,
    this.place,
    this.latitude,
    this.longitude,
    this.sender = '',
    this.note = '',
    this.field,
    this.diseases = const [],
    this.marks = const [],
  });

  factory ScanReport.of(ScanResult scan,
      {String sender = '', String note = '', bool withPlace = true}) {
    final record = scan.data['record'] as Map? ?? const {};
    return ScanReport(
      time: scan.time,
      place: withPlace ? record['location_name'] as String? : null,
      latitude: withPlace ? (record['latitude'] as num?)?.toDouble() : null,
      longitude: withPlace ? (record['longitude'] as num?)?.toDouble() : null,
      sender: sender.trim(),
      note: note.trim(),
      field: scan.data['field'] == null
          ? null
          : Field.fromJson(scan.data['field'] as Map<String, dynamic>),
      diseases: scan.diseases,
      marks: scan.marks,
    );
  }

  String? get coordinates => latitude == null || longitude == null
      ? null
      : '${latitude!.toStringAsFixed(5)}, ${longitude!.toStringAsFixed(5)}';

  String? get mapLink => coordinates == null
      ? null
      : 'https://maps.google.com/?q=${latitude!.toStringAsFixed(5)},'
          '${longitude!.toStringAsFixed(5)}';

  String get date => time == null
      ? tr('Not known')
      : DateFormat('d MMM yyyy, HH:mm').format(time!);

  /// The details above the photo, as label and value.
  List<(String, String)> get facts => [
        (tr('Scanned on'), date),
        if (sender.isNotEmpty) (tr('Sent by'), sender),
        if (field case final field?) ...[
          (tr('Field'), field.name),
          if (field.sown case final sown?)
            (tr('Sowing date'), DateFormat('d MMM yyyy').format(sown)),
          if (time case final time?)
            if (cropDay(field.sown, time) case final day?)
              (tr('Crop age'), tr('Day {n}', {'n': day})),
        ],
        if (place case final place?) (tr('Place'), place),
        if (coordinates case final at?) (tr('GPS'), at),
        if (note.isNotEmpty) (tr('Note'), note),
      ];

  String get result => diseases.isEmpty
      ? tr('No disease detected')
      : diseases.map((d) => d.name).join(', ');

  static String matchLine(FoundDisease d) => d.marks == 1
      ? tr('{match}% match, 1 mark', {'match': d.match})
      : tr('{match}% match, {marks} marks',
          {'match': d.match, 'marks': d.marks});

  /// The message sent along with the picture or the PDF.
  String get message => [
        tr('Padi leaf scan from PadizDoctor'),
        '${tr('Result')}: ${diseases.isEmpty ? result : diseases.map((d) => '${d.name} (${d.match}%)').join(', ')}',
        '${tr('Scanned on')}: $date',
        if (field case final field?) '${tr('Field')}: ${field.name}',
        if (sender.isNotEmpty) '${tr('Sent by')}: $sender',
        if (place case final place?) '${tr('Place')}: $place',
        if (mapLink case final link?) '${tr('Map')}: $link',
        if (note.isNotEmpty) '${tr('Note')}: $note',
      ].join('\n');

  static String get warning => tr('This result comes from an app and can be '
      'wrong. Please check it before any chemical is used.');

  static String get noneFound => tr('None of the 4 diseases this app knows '
      'were found. The leaf may still have another problem.');
}
