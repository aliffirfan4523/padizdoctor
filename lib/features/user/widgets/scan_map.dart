import '../../../core/l10n/tr.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../../core/theme/look.dart';
import '../../../model/MyActivityData.dart';

/// A pin with the number of scans at each place. The streets need internet;
/// the pins don't.
class ScanMap extends StatelessWidget {
  final List<ScanPlace> places;
  final MapController? controller;
  final bool still;
  final double noteBottom;
  const ScanMap(this.places,
      {super.key, this.controller, this.still = false, this.noteBottom = 10});

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    final points = [for (final p in places) LatLng(p.latitude, p.longitude)];
    final spread = points.toSet().length > 1;
    return Stack(children: [
      FlutterMap(
        mapController: controller,
        options: MapOptions(
          backgroundColor: look.paleGreen,
          initialCenter: points.isEmpty ? const LatLng(4.2, 102) : points.first,
          initialZoom: points.isEmpty ? 6 : 14,
          initialCameraFit: spread
              ? CameraFit.coordinates(
                  coordinates: points,
                  padding: const EdgeInsets.all(48),
                  maxZoom: 15)
              : null,
          interactionOptions: InteractionOptions(
              flags: still ? InteractiveFlag.none : InteractiveFlag.all),
        ),
        children: [
          TileLayer(
            urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
            userAgentPackageName: 'com.padizdoctor.app',
          ),
          MarkerLayer(markers: [
            for (final p in places)
              Marker(
                width: 40,
                height: 46,
                alignment: Alignment.topCenter,
                point: LatLng(p.latitude, p.longitude),
                child: Stack(alignment: Alignment.topCenter, children: [
                  Icon(Icons.location_on, size: 44, color: look.fill),
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: CircleAvatar(
                      radius: 10,
                      backgroundColor: look.fill,
                      child: Text('${p.scans.length}',
                          textScaler: TextScaler.noScaling,
                          style: const TextStyle(
                              fontFamily: Look.font,
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: Colors.white)),
                    ),
                  ),
                ]),
              ),
          ]),
        ],
      ),
      Positioned(
        left: 10,
        right: 10,
        bottom: noteBottom,
        child: IgnorePointer(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            decoration: BoxDecoration(
                color: look.panel, borderRadius: BorderRadius.circular(12)),
            child: Text(
                tr('Streets show only with internet. © OpenStreetMap contributors'),
                style: look.small(12).copyWith(color: look.text)),
          ),
        ),
      ),
    ]);
  }
}
