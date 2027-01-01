import '../../../core/l10n/tr.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:intl/intl.dart';
import 'package:latlong2/latlong.dart';

import '../../../core/theme/look.dart';
import '../../../core/widgets/look_widgets.dart';
import '../../../model/MyActivityData.dart';
import '../services/scan_summary.dart';
import '../widgets/scan_map.dart';

class FullMapScreen extends StatefulWidget {
  final List<ScanSummary> scans;
  const FullMapScreen({super.key, required this.scans});

  @override
  State<FullMapScreen> createState() => _FullMapScreenState();
}

class _FullMapScreenState extends State<FullMapScreen> {
  final _map = MapController();
  bool? _clear; // Null shows all.

  Future<void> _moveToMe() async {
    try {
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      final position = await Geolocator.getCurrentPosition(
          locationSettings:
              const LocationSettings(timeLimit: Duration(seconds: 15)));
      _map.move(LatLng(position.latitude, position.longitude), 15);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(tr('Could not find where you are.'))));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    final places = ActivityData([
      for (final s in widget.scans)
        if (_clear == null || s.clear == _clear) s
    ]).places;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        body: Column(children: [
          Expanded(
            child: Stack(children: [
              ScanMap(places,
                  key: ValueKey(_clear), controller: _map, noteBottom: 40),
              PhotoTopBar(
                leading: PhotoButton(Icons.arrow_back_rounded, tr('Back'),
                    () => Navigator.maybePop(context)),
                actions: [
                  PhotoButton(
                      Icons.my_location_rounded, tr('Where I am'), _moveToMe)
                ],
              ),
              const PanelTop(),
            ]),
          ),
          SizedBox(
            height: MediaQuery.sizeOf(context).height * .45,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(22, 0, 22, 24),
              children: [
                Text(tr('Where you scanned'), style: look.title(24)),
                const SizedBox(height: 12),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  for (final (value, label) in [
                    (null, tr('All')),
                    (false, tr('Diseased')),
                    (true, tr('Clear')),
                  ])
                    PillTab(label,
                        selected: _clear == value,
                        onTap: () => setState(() => _clear = value)),
                ]),
                const SizedBox(height: 10),
                if (places.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Text(tr('No places to show.'),
                        style: look.bodyText.copyWith(color: look.muted)),
                  ),
                for (final p in places)
                  PlaceRow(
                    p,
                    detail:
                        _visits(p.scans.length, p.scans.first.time),
                    onTap: () => _map.move(LatLng(p.latitude, p.longitude), 16),
                  ),
              ],
            ),
          ),
        ]),
      ),
    );
  }
}

String _visits(int count, DateTime? last) {
  final scans = count == 1 ? tr('1 scan') : tr('{n} scans', {'n': count});
  return last == null
      ? scans
      : tr('{scans}, last on {date}',
          {'scans': scans, 'date': DateFormat('d MMM').format(last)});
}

class PlaceRow extends StatelessWidget {
  final ScanPlace place;
  final String detail;
  final VoidCallback onTap;
  const PlaceRow(this.place,
      {super.key, required this.detail, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(children: [
          const IconDisc(Icons.location_on_rounded, size: 40),
          const SizedBox(width: 14),
          Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(place.name, style: look.rowTitle.copyWith(fontSize: 16)),
              Text(detail, style: look.small(14)),
            ]),
          ),
          Icon(Icons.chevron_right_rounded, color: look.muted),
        ]),
      ),
    );
  }
}
