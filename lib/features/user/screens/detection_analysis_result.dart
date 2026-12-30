import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:intl/intl.dart';
import 'package:padizdoctor/features/user/widgets/DiagnosticReportCard.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/utils/format_Name.dart';
import '../../../model/model.dart';
import '../services/my_history_service.dart';
import '../widgets/widgets.dart';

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
  final GlobalKey _shareKey = GlobalKey();
  static const double _shareTargetWidth = 3200;
  static const double _minSharePixelRatio = 3.0;
  static const double _maxSharePixelRatio = 6.0;
  bool _isSharing = false;
  Map<String, dynamic>? _sharingData;
  late Future<Map<String, dynamic>> _analysisFuture;

  @override
  void initState() {
    super.initState();
    _analysisFuture = fetchFullAnalysisData(
      widget.recordId,
      widget.imageId,
      cachedImageData: widget.cachedImageData,
      cachedRecordData: widget.cachedRecordData,
    );
  }

  Future<void> _shareAsImage(
    BuildContext context,
    List<dynamic> results,
    Map<String, dynamic> diseases,
    Map<String, dynamic> image,
    Map<String, dynamic> record,
    List<dynamic> allSuggestions,
    List<BoundingBoxes> detections,
    String? activeLabel,
  ) async {
    setState(() {
      _isSharing = true;
      _sharingData = {
        'results': results,
        'diseases': diseases,
        'image': image,
        'record': record,
        'allSuggestions': allSuggestions,
        'detections': detections,
        'activeLabel': activeLabel,
      };
    });

    try {
      // Ensure the widget is built and rendered with the new _sharingData
      await WidgetsBinding.instance.endOfFrame;
      // Small extra delay to be safe
      // Increase delay to ensure networked images are fully loaded in the background
      await Future.delayed(const Duration(milliseconds: 1500));

      final RenderRepaintBoundary? boundary = _shareKey.currentContext
          ?.findRenderObject() as RenderRepaintBoundary?;

      if (boundary == null) {
        throw "Capture failed: Render object not found. Please try again.";
      }

      final double boundaryWidth = boundary.size.width;
      final double pixelRatio = boundaryWidth > 0
          ? (_shareTargetWidth / boundaryWidth)
              .clamp(_minSharePixelRatio, _maxSharePixelRatio)
          : _minSharePixelRatio;

      ui.Image capturedImage = await boundary.toImage(pixelRatio: pixelRatio);
      ByteData? byteData =
          await capturedImage.toByteData(format: ui.ImageByteFormat.png);
      Uint8List pngBytes = byteData!.buffer.asUint8List();

      final tempDir = await getTemporaryDirectory();
      final file = await File('${tempDir.path}/diagnosis_report.png').create();
      await file.writeAsBytes(pngBytes);

      await Share.shareXFiles(
        [XFile(file.path)],
        text: 'Check out my paddy diagnosis report from PadizDoctor! 🌱',
      );
    } catch (e) {
      debugPrint("Sharing error: $e");
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Failed to generate shareable image")),
        );
      }
    } finally {
      if (mounted) setState(() => _isSharing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Map<String, dynamic>>(
        future: _analysisFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Scaffold(
                body: Center(child: CircularProgressIndicator()));
          }

          if (snapshot.hasError || !snapshot.hasData) {
            return const Scaffold(
                body: Center(child: Text("Error loading analysis results")));
          }

          final data = snapshot.data!;
          final List<dynamic> resultsList = data['results'];
          final Map<String, dynamic> diseasesMap = data['diseases'];
          final image = data['image'];
          final record = data['record'];
          final List<dynamic> allSuggestions = data['suggestions'];

          // 1. Aggregate ALL bounding boxes from ALL results
          final List<BoundingBoxes> allDetections = [];
          for (var result in resultsList) {
            final boxes = (result['bounding_boxes'] as List).map((box) {
              double x1 = box['x1']?.toDouble() ?? 0.0;
              double y1 = box['y1']?.toDouble() ?? 0.0;
              double x2 = box['x2']?.toDouble() ?? 0.0;
              double y2 = box['y2']?.toDouble() ?? 0.0;

              return BoundingBoxes(
                confidence: box['confidence']?.toDouble() ?? 0.0,
                label: box['label'] ?? 'unknown',
                x1: x1,
                y1: y1,
                x2: x2,
                y2: y2,
                width: (x2 - x1).toDouble(),
                height: (y2 - y1).toDouble(),
              );
            }).toList();
            allDetections.addAll(boxes);
          }

          return DefaultTabController(
              length: resultsList.length,
              child: Scaffold(
                appBar: AppBar(
                  title: const Text("Analysis Results"),
                  elevation: 0,
                  leading: IconButton(
                    icon: const Icon(Icons.arrow_back),
                    onPressed: () => Navigator.pop(context),
                  ),
                  actions: [
                    if (_isSharing)
                      const Center(
                        child: Padding(
                          padding: EdgeInsets.symmetric(horizontal: 16.0),
                          child: SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                                strokeWidth: 2, color: Colors.green),
                          ),
                        ),
                      )
                    else
                      Builder(builder: (context) {
                        return IconButton(
                          icon: const Icon(Icons.share_outlined),
                          onPressed: () {
                            final tabController =
                                DefaultTabController.of(context);
                            final activeIndex = tabController.index;
                            final activeResult = resultsList[activeIndex];
                            final diseaseId = activeResult['disease_id'];
                            final disease =
                                _resolveDisease(diseaseId, diseasesMap);
                            final resultId = activeResult['id'];
                            final activeSuggestions = allSuggestions
                                .where((sug) => sug['id'] == resultId)
                                .toList();

                            _shareAsImage(
                              context,
                              resultsList,
                              diseasesMap,
                              image,
                              record,
                              allSuggestions,
                              allDetections,
                              diseaseId,
                            );
                          },
                        );
                      }),
                    IconButton(
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () async {
                        final bool? confirm = await showDialog<bool>(
                          context: context,
                          builder: (BuildContext context) {
                            return AlertDialog(
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                              title: Row(
                                children: [
                                  Icon(
                                    Icons.warning_amber_rounded,
                                    color: Colors.red.shade600,
                                    size: 28,
                                  ),
                                  const SizedBox(width: 12),
                                  const Text(
                                    "Delete Record",
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                              content: const Text(
                                "Are you sure you want to permanently delete this diagnosis record? This action cannot be undone.",
                                style: TextStyle(fontSize: 15, height: 1.4),
                              ),
                              actionsPadding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 12,
                              ),
                              actions: [
                                TextButton(
                                  onPressed: () => Navigator.of(context).pop(false),
                                  child: Text(
                                    "Cancel",
                                    style: TextStyle(
                                      color: Colors.grey.shade600,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                ElevatedButton(
                                  onPressed: () => Navigator.of(context).pop(true),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.red.shade600,
                                    foregroundColor: Colors.white,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    elevation: 0,
                                  ),
                                  child: const Text(
                                    "Delete",
                                    style: TextStyle(fontWeight: FontWeight.w600),
                                  ),
                                ),
                              ],
                            );
                          },
                        );

                        if (confirm == true) {
                          try {
                            deleteDiagnosisRecord(
                                widget.recordId, widget.userId, widget.imageId);
                            if (context.mounted) {
                              Navigator.pop(context);
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                    content: Text("Record deleted successfully")),
                              );
                            }
                          } catch (e) {
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                    content: Text("Failed to delete record")),
                              );
                            }
                          }
                        }
                      },
                    ),
                  ],
                ),
                body: Stack(clipBehavior: Clip.none, children: [
                  // Hidden DiagnosticReportCard for capturing
                  // Positioned far off-screen to ensure it's rendered but not visible
                  Positioned(
                    left: -2000,
                    top: -2000,
                    child: RepaintBoundary(
                      key: _shareKey,
                      child: HeroMode(
                        enabled: false,
                        child: _sharingData != null
                            ? DiagnosticReportCard(
                                image: _sharingData!['image'],
                                record: _sharingData!['record'],
                                results: _sharingData!['results'],
                                diseases: _sharingData!['diseases'],
                                allSuggestions: _sharingData!['allSuggestions'],
                                detections: _sharingData!['detections'],
                                activeLabel: _sharingData!['activeLabel'],
                              )
                            : Container(
                                width: 400,
                                height: 600,
                                color: Colors.white,
                              ),
                      ),
                    ),
                  ),
                  Scrollbar(
                    thumbVisibility: true,
                    child: NestedScrollView(
                    headerSliverBuilder: (context, innerBoxIsScrolled) => [
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 20.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const SizedBox(height: 10),
                              Builder(builder: (context) {
                                final tabController =
                                    DefaultTabController.of(context);
                                return AnimatedBuilder(
                                  animation: tabController,
                                  builder: (context, _) {
                                    final activeIndex = tabController.index;

                                    final activeResult =
                                        resultsList[activeIndex] as Map;
                                    return HeroMode(
                                      enabled: false,
                                      child: DetectionHeader(
                                        imageUrl: image['file_name'],
                                        detections: allDetections,
                                        activeLabel: activeResult['disease_id'],
                                      ),
                                    );
                                  },
                                );
                              }),
                              const SizedBox(height: 20),
                              Builder(builder: (context) {
                                DateTime scanDate = DateTime.now();
                                if (record != null &&
                                    record['timestamp'] != null) {
                                  if (record['timestamp'] is Timestamp) {
                                    scanDate =
                                        (record['timestamp'] as Timestamp)
                                            .toDate();
                                  } else if (record['timestamp'] is String) {
                                    scanDate = DateTime.tryParse(
                                            record['timestamp']) ??
                                        DateTime.now();
                                  }
                                }
                                final dateStr =
                                    DateFormat('MMM dd, yyyy • hh:mm a')
                                        .format(scanDate);

                                // Build location string from record data
                                String? locationText;
                                if (record != null) {
                                  if (record['location_name'] != null) {
                                    locationText = record['location_name'];
                                  } else if (record['latitude'] != null &&
                                      record['longitude'] != null) {
                                    final lat =
                                        (record['latitude'] as num).toDouble();
                                    final lng =
                                        (record['longitude'] as num).toDouble();
                                    locationText =
                                        '${lat.toStringAsFixed(4)}, ${lng.toStringAsFixed(4)}';
                                  }
                                }

                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 16.0),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          const Icon(Icons.access_time,
                                              size: 16, color: Colors.grey),
                                          const SizedBox(width: 8),
                                          Text(
                                            "Scanned on $dateStr",
                                            style: const TextStyle(
                                                color: Colors.grey,
                                                fontSize: 14,
                                                fontWeight: FontWeight.w500),
                                          ),
                                        ],
                                      ),
                                      if (locationText != null) ...[
                                        const SizedBox(height: 6),
                                        Row(
                                          children: [
                                            Icon(Icons.location_on_outlined,
                                                size: 16,
                                                color: Colors.green.shade400),
                                            const SizedBox(width: 8),
                                            Expanded(
                                              child: Text(
                                                locationText,
                                                style: TextStyle(
                                                  color: Colors.green.shade400,
                                                  fontSize: 13,
                                                  fontWeight: FontWeight.w500,
                                                ),
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ],
                                  ),
                                );
                              }),
                            ],
                          ),
                        ),
                      ),
                      SliverPersistentHeader(
                        pinned: true,
                        delegate: SliverAppBarDelegate(
                          TabBar(
                            isScrollable: resultsList.length > 2,
                            labelColor: Colors.green,
                            unselectedLabelColor: Colors.grey,
                            indicatorColor: Colors.green,
                            tabs: resultsList.map((res) {
                              final result = Map<String, dynamic>.from(res);
                              final disease = _resolveDisease(
                                  result['disease_id'], diseasesMap);
                              return Tab(
                                text: disease['disease_name'] ?? 'Unknown',
                              );
                            }).toList(),
                          ),
                        ),
                      ),
                    ],
                    body: TabBarView(
                      children: resultsList.map((res) {
                        final result = Map<String, dynamic>.from(res);
                        final disease =
                            _resolveDisease(result['disease_id'], diseasesMap);
                        final resultId = result['id'];
                        final diseaseSuggestions = allSuggestions
                            .where((sug) => sug['id'] == resultId)
                            .toList();

                        return SingleChildScrollView(
                          padding: const EdgeInsets.all(24.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildDiseaseDetails(result, disease),
                              const SizedBox(height: 32),
                              const Divider(),
                              const SizedBox(height: 16),
                              const Text(
                                "Recommendations",
                                style: TextStyle(
                                    fontSize: 20, fontWeight: FontWeight.bold),
                              ),
                              const SizedBox(height: 16),
                              if (diseaseSuggestions.isEmpty)
                                const Text(
                                    "No recommendations found for this detection.")
                              else
                                ...diseaseSuggestions
                                    .map((sug) => buildSuggestionCard(sug))
                                    .toList(),
                              const SizedBox(height: 12),
                              Container(
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: Colors.orange.shade50,
                                  borderRadius: BorderRadius.circular(12),
                                  border:
                                      Border.all(color: Colors.orange.shade200),
                                ),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Icon(Icons.info_outline,
                                        color: Colors.orange.shade800,
                                        size: 20),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Text(
                                        "This analysis is AI-based and may not be 100% accurate. Please refer to an agricultural specialist for further confirmation.",
                                        style: TextStyle(
                                          color: Colors.orange.shade900,
                                          fontSize: 13,
                                          height: 1.4,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 24),
                            ],
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                  ),
                ]),
              ));
        });
  }

  /// Returns a resolved disease map. When [diseaseId] is 'Healthy' or not
  /// found in [diseasesMap], a friendly synthetic map is returned so the
  /// UI never shows 'Unknown Disease' for a Healthy scan.
  static Map<String, dynamic> _resolveDisease(
      String? diseaseId, Map<String, dynamic> diseasesMap) {
    if (diseaseId == 'Healthy' || diseaseId == null) {
      return {
        'disease_name': 'No Disease Detected',
        'description': 'This scan found none of the four diseases the app '
            'knows. That does not prove the crop is healthy.',
      };
    }
    final found = diseasesMap[diseaseId];
    if (found != null) {
      final map = Map<String, dynamic>.from(found);
      if (map['disease_name'] != null) {
        map['disease_name'] = formatName(map['disease_name']);
      }
      return map;
    }

    // Unknown disease ID — return a generic fallback.
    return {
      'disease_name': formatName(diseaseId),
      'description': 'No details available.'
    };
  }

  Widget _buildDiseaseDetails(
      Map<String, dynamic> result, Map<String, dynamic> disease) {
    final String name = disease['disease_name'] ?? 'Healthy Crop';
    final String severity = result['severity'] ?? 'None';
    final double confidence =
        (result['confidence_score'] as num?)?.toDouble() ?? 0.0;
    final String description =
        disease['description'] ?? 'No description available.';
    final String symptoms = (result['symptoms'] as String?)?.trim() ?? 'None';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        buildTitleSection(name, severity),
        const SizedBox(height: 16),
        buildConfidenceScore(confidence),
        const SizedBox(height: 24),
        const SizedBox(height: 24),
        buildInfoSection(
          'Symptoms',
          symptoms.isEmpty ? 'None' : symptoms,
        ),
      ],
    );
  }
}
