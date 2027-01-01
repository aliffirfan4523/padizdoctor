import 'package:padizdoctor/core/services/session.dart';
import 'dart:io';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart' show debugPrint;
import 'package:geolocator/geolocator.dart';

import '../../../core/services/disease_detector.dart';
import '../../../core/services/local_scan_store.dart';
import '../../../core/services/location_service.dart';
import '../../../core/services/reminders.dart';
import '../../../core/utils/disease_info.dart';
import '../../../model/model.dart';

/// Finds diseases in the photo on this phone.
Future<DetectionOutcome> detectDisease(PlatformFile photo) async {
  // Read the bytes now: Android can clear file_picker's cached copy.
  final bytes = photo.bytes ?? await File(photo.path!).readAsBytes();
  return DiseaseDetector.instance.detect(bytes);
}

/// Saves the scan on this phone and returns its id.
Future<String> saveScan(PlatformFile photo, DetectionOutcome outcome,
    Future<Position?> position) async {
  final place = await position;
  return addInferenceResultToHistory(
    resultFromDetection(outcome),
    photo,
    position: place,
    locationName: place == null
        ? null
        : await LocationService.reverseGeocode(place.latitude, place.longitude),
  );
}

/// Marks scan [id] as a new look at scan [earlierId], in the same field.
Future<void> linkFollowUp(
    LocalScanStore store, String userId, String id, String earlierId) async {
  try {
    final earlier = await store.load(userId, earlierId);
    if (earlier == null) return;
    await store.updateRecord(userId, id, {
      'follow_up_of': earlierId,
      'field_id': earlier['record']['field_id'],
    });
    // The spot has been checked, so its reminder is no longer needed.
    await Reminders.instance.cancel(earlierId);
  } catch (e) {
    // The scan itself is saved, so its result still opens.
    debugPrint('Could not link the follow-up scan: $e');
  }
}

/// Adds the built-in guide for each disease that was found.
LlmResult resultFromDetection(DetectionOutcome outcome) {
  final diseases = outcome.detections.map((d) => d.label).toSet();
  return LlmResult(
    detections: outcome.detections,
    count: outcome.detections.length,
    processing_time_ms: outcome.processingTimeMs,
    original_width: outcome.width,
    original_height: outcome.height,
    expert_advice: diseases.isEmpty
        ? [
            ExpertAdvice(
              // The rest of the app uses this id for "nothing found".
              diseaseName: 'Healthy',
              status: 'Healthy',
              severity: 'None',
              treatment: 'The scan found none of the four diseases it knows. '
                  'If the leaf looks damaged, take a closer photo or ask an '
                  'agricultural specialist.',
              symptoms: 'None',
              source: 'PadizDoctor',
            )
          ]
        : [
            for (final disease in diseases)
              ExpertAdvice(
                diseaseName: disease,
                status: disease,
                // Detection doesn't measure how severe the disease is.
                severity: 'Detected',
                treatment: diseaseGuide(disease)!.treatmentText,
                symptoms: diseaseGuide(disease)!.symptoms.join(' '),
                source: diseaseGuide(disease)!.source,
              )
          ],
  );
}

Future<PlatformFile?> pickPaddyImage() async {
  FilePickerResult? result = await FilePicker.platform.pickFiles(
    type: FileType.image,
    allowMultiple: false,
  );

  if (result != null && result.files.isNotEmpty) {
    return result.files.single;
  }
  return null;
}

/// Saves inference results and the photo on this phone and returns the
/// [recordId] (nowId) so callers can navigate directly to the results screen.
///
/// When [position] is provided, the scan's GPS coordinates and optional
/// [locationName] are saved alongside the DiagnosisRecord.
Future<String> addInferenceResultToHistory(
    LlmResult llmResult, PlatformFile imageFile,
    {Position? position, String? locationName}) async {
  final userId = currentUserId;
  try {
    final Uint8List photo =
        imageFile.bytes ?? await File(imageFile.path!).readAsBytes();
    final String nowId = DateTime.now().millisecondsSinceEpoch.toString();
    await LocalScanStore.instance.save(
      userId: userId,
      id: nowId,
      photo: photo,
      photoExtension: imageFile.extension ?? 'jpg',
      scan: buildLocalScan(
        llmResult,
        id: nowId,
        userId: userId,
        format: imageFile.extension ?? 'jpg',
        sizeBytes: photo.length,
        position: position,
        locationName: locationName,
      ),
    );
    return nowId;
  } catch (e) {
    throw Exception("Could not save the scan on this phone: $e");
  }
}

/// Turns a detection result into the form [LocalScanStore] saves.
Map<String, dynamic> buildLocalScan(
  LlmResult llmResult, {
  required String id,
  required String userId,
  required String format,
  required int sizeBytes,
  Position? position,
  String? locationName,
}) {
  llmResult.detections.sort((a, b) => b.confidence.compareTo(a.confidence));
  final now = Timestamp.now();

  final image = ImageFile(
    id: id,
    file_name: '', // LocalScanStore fills in where the photo is.
    format: format,
    size_mb: sizeBytes / (1024 * 1024),
    uploaded_at: now,
    width: llmResult.original_width,
    height: llmResult.original_height,
  );
  final record = DiagnosisRecord(
    id: id,
    image_id: id,
    timestamp: now,
    user_id: userId,
    latitude: position?.latitude,
    longitude: position?.longitude,
    locationName: locationName,
  );

  final results = <Map<String, dynamic>>[];
  final suggestions = <Map<String, dynamic>>[];
  for (final (index, advice) in llmResult.expert_advice.indexed) {
    final subId = "${id}_$index";

    // For Healthy results, detections is empty so specificBoxes will be [].
    final specificBoxes = llmResult.detections.where((box) {
      return box.label.toLowerCase().replaceAll('_', '') ==
          advice.diseaseName.toLowerCase().replaceAll('_', '');
    }).toList();

    final bestDet = llmResult.detections.isEmpty
        ? null
        : llmResult.detections.firstWhere(
            (d) => d.label == advice.diseaseName,
            orElse: () => llmResult.detections.first,
          );

    results.add(DiagnosisResult(
      id: subId,
      record_id: id,
      disease_id: advice.diseaseName, // 'Healthy' for Healthy scans
      confidence_score:
          advice.diseaseName == 'Healthy' ? 1.0 : (bestDet?.confidence ?? 0.0),
      severity: advice.severity,
      symptoms: advice.symptoms,
      bounding_boxes: specificBoxes,
    ).toJson());
    suggestions.add(TreatmentSuggestion(
      id: subId,
      record_id: id,
      source: advice.source,
      text: advice.treatment,
      type: 'Built-in guide',
    ).toJson());
  }

  return {
    'record': {
      ...record.toJson(),
      'processing_time_ms': llmResult.processing_time_ms,
    },
    'image': image.toJson(),
    'results': results,
    'suggestions': suggestions,
  };
}
