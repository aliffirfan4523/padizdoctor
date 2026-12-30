import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:file_picker/file_picker.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;

import '../../../core/services/local_scan_store.dart';
import '../../../model/model.dart';

Future<Map<String, dynamic>> checkImageBlur(PlatformFile imageFile) async {
  final uri = Uri.parse(
    'https://api.padizdoctor.me/check-blur/',
  );

  final request = http.MultipartRequest('POST', uri);

  if (imageFile.path != null) {
    request.files.add(
      await http.MultipartFile.fromPath(
        'file',
        imageFile.path!,
      ),
    );
  } else if (imageFile.bytes != null) {
    request.files.add(
      http.MultipartFile.fromBytes(
        'file',
        imageFile.bytes!,
        filename: imageFile.name,
      ),
    );
  } else {
    throw Exception("Invalid image file");
  }

  final response = await request.send();
  final body = await response.stream.bytesToString();

  if (response.statusCode == 200) {
    return json.decode(body);
  } else {
    throw Exception("Blur check failed: $body");
  }
}

Future<Map<String, dynamic>> inferenceImage(PlatformFile imageFile) async {
  final uri = Uri.parse(
    'https://api.padizdoctor.me/detect',
  );
  final String extension = imageFile.extension ?? 'jpg';
  final request = http.MultipartRequest('POST', uri);

  // Add user_id for backend LLM logging (TC-TPS-006)
  final user = FirebaseAuth.instance.currentUser;
  if (user != null) {
    request.fields['user_id'] = user.uid;
  }

  // Eagerly read bytes before building the request.
  // MultipartFile.fromPath() opens the file lazily when the request is sent,
  // which can fail if the file_picker cache file was evicted by Android.
  final Uint8List imageBytes;
  if (imageFile.bytes != null) {
    imageBytes = imageFile.bytes!;
  } else if (imageFile.path != null) {
    final file = File(imageFile.path!);
    if (!await file.exists()) {
      throw Exception(
          'Image file no longer exists at path: ${imageFile.path}. Try picking the image again.');
    }
    imageBytes = await file.readAsBytes();
  } else {
    throw Exception('Invalid image file: no path or bytes available.');
  }

  request.files.add(
    http.MultipartFile.fromBytes(
      'file',
      imageBytes,
      filename: imageFile.name,
      contentType: http.MediaType('image', extension),
    ),
  );

  try {
    final streamedResponse = await request.send();
    final response = await http.Response.fromStream(streamedResponse);

    // Cloudflare returns 5xx for tunnel offline
    if (response.statusCode >= 500) {
      throw Exception('NETWORK_ERROR: Server returned ${response.statusCode}');
    }

    final decodedData = json.decode(response.body);

    if (response.statusCode == 200) {
      return decodedData;
    }
    if (response.statusCode == 422) {
      String errorMessage = decodedData['detail'] ?? "Validation error";

      if (errorMessage == "BLURRY_IMAGE") {
        throw Exception(
            "The image is too blurry. Please try again with better lighting.");
      }
      throw Exception(errorMessage);
    }

    // Generic failure (404, etc.)
    throw Exception("Inference failed with status: ${response.statusCode}");
  } catch (e) {
    if (e is FormatException || e.toString().contains('NETWORK_ERROR')) {
      throw Exception('NETWORK_ERROR: $e');
    }
    rethrow;
  }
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
  final user = FirebaseAuth.instance.currentUser;
  if (user == null) return "";
  try {
    final Uint8List photo =
        imageFile.bytes ?? await File(imageFile.path!).readAsBytes();
    final String nowId = DateTime.now().millisecondsSinceEpoch.toString();
    await LocalScanStore.instance.save(
      userId: user.uid,
      id: nowId,
      photo: photo,
      photoExtension: imageFile.extension ?? 'jpg',
      scan: buildLocalScan(
        llmResult,
        id: nowId,
        userId: user.uid,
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
      confidence_score: advice.diseaseName == 'Healthy'
          ? 1.0
          : (bestDet?.confidence ?? 0.0),
      severity: advice.severity,
      symptoms: advice.symptoms,
      bounding_boxes: specificBoxes,
    ).toJson());
    suggestions.add(TreatmentSuggestion(
      id: subId,
      record_id: id,
      source: advice.source,
      text: advice.treatment,
      type: 'LLM_ANALYSIS',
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
