import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

class MapSearchScreen extends StatefulWidget {
  final List<double> coordonnees;

  const MapSearchScreen({
    super.key,
    required this.coordonnees,
  });

  @override
  State<MapSearchScreen> createState() => _MapSearchScreenState();
}

class _MapSearchScreenState extends State<MapSearchScreen> {
  final MapController _mapController = MapController();

  LatLng get _center =>
      LatLng(widget.coordonnees[0], widget.coordonnees[1]);

  @override
  void didUpdateWidget(covariant MapSearchScreen oldWidget) {
    super.didUpdateWidget(oldWidget);

    final ancien = oldWidget.coordonnees;
    final nouveau = widget.coordonnees;

    if (ancien[0] != nouveau[0] || ancien[1] != nouveau[1]) {
      _mapController.move(_center, 12.0);
    }
  }

  @override
  void dispose() {
    _mapController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cartoApiKey = dotenv.maybeGet('cartoApiKey');

    final suffixeCle =
        (cartoApiKey == null || cartoApiKey.isEmpty)
            ? ''
            : '?key=$cartoApiKey';

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Text(
            'Latitude : ${widget.coordonnees[0].toStringAsFixed(4)}   '
            'Longitude : ${widget.coordonnees[1].toStringAsFixed(4)}',
          ),
        ),

        SizedBox(
          height: 350,
          width: double.infinity,
          child: FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: _center,
              initialZoom: 12.0,
            ),
            children: [
              TileLayer(
                urlTemplate:
                    'https://{s}.basemaps.cartocdn.com/light_all/{z}/{x}/{y}{r}.png$suffixeCle',
                subdomains: const ['a', 'b', 'c', 'd'],
                userAgentPackageName: 'climat_et_energie_solaire',
              ),

              RichAttributionWidget(
                attributions: [
                  TextSourceAttribution(
                    '© OpenStreetMap contributors © CARTO',
                  ),
                ],
              ),

              MarkerLayer(
                markers: [
                  Marker(
                    point: _center,
                    child: const Icon(
                      Icons.location_on,
                      color: Colors.red,
                      size: 40,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}