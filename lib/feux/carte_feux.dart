import 'package:climat_et_energie_solaire/provider/nasa_firms_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

/// Carte des détections de feux autour d'un point.
/// Indépendante de MapSearchScreen, qui reste inchangé.
class CarteFeux extends StatefulWidget {
  final List<double> coordonnees; // [latitude, longitude]
  final List<DetectionFeu> detections;

  /// Rayon de la recherche : fixe la zone dessinée et le zoom.
  final double rayonKm;

  const CarteFeux({
    super.key,
    required this.coordonnees,
    required this.detections,
    required this.rayonKm,
  });

  @override
  State<CarteFeux> createState() => _CarteFeuxState();
}

class _CarteFeuxState extends State<CarteFeux> {
  // Seuils de puissance (MW) choisis pour la lisibilité, pas officiels.
  static const double _seuilMoyen = 10;
  static const double _seuilFort = 50;

  static const Color _faible = Color(0xFFFFB300);
  static const Color _moyen = Color(0xFFF4511E);
  static const Color _fort = Color(0xFF8E0000);

  final MapController _mapController = MapController();

  LatLng get _center =>
      LatLng(widget.coordonnees[0], widget.coordonnees[1]);

  List<Rectangle> get _zones => FirmsProvider.rectangles(
        widget.coordonnees[0],
        widget.coordonnees[1],
        widget.rayonKm,
      );

  /// Cadrage qui montre toute la zone de recherche.
  CameraFit get _cadrage {
    final z = _zones.first;
    return CameraFit.bounds(
      bounds: LatLngBounds(LatLng(z.sud, z.ouest), LatLng(z.nord, z.est)),
      padding: const EdgeInsets.all(24),
    );
  }

  static Color _couleur(double frp) => frp >= _seuilFort
      ? _fort
      : frp >= _seuilMoyen
          ? _moyen
          : _faible;

  @override
  void didUpdateWidget(covariant CarteFeux oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.coordonnees[0] != widget.coordonnees[0] ||
        oldWidget.coordonnees[1] != widget.coordonnees[1] ||
        oldWidget.rayonKm != widget.rayonKm) {
      // Après l'affichage, pour ne pas bouger la carte pendant le build.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _mapController.fitCamera(_cadrage);
      });
    }
  }

  @override
  void dispose() {
    _mapController.dispose();
    super.dispose();
  }

  Widget _legende(Color couleur, String texte) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.circle, size: 12, color: couleur),
        const SizedBox(width: 4),
        Text(texte),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final cartoApiKey = dotenv.maybeGet('cartoApiKey');

    final suffixeCle = (cartoApiKey == null || cartoApiKey.isEmpty)
        ? ''
        : '?key=$cartoApiKey';

    // Les feux les plus forts sont dessinés en dernier, donc au-dessus.
    final triees = [...widget.detections]
      ..sort((a, b) => a.frp.compareTo(b.frp));

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          height: 350,
          width: double.infinity,
          child: FlutterMap(
            mapController: _mapController,
            options: MapOptions(initialCameraFit: _cadrage),
            children: [
              TileLayer(
                urlTemplate:
                    'https://{s}.basemaps.cartocdn.com/light_all/{z}/{x}/{y}{r}.png$suffixeCle',
                subdomains: const ['a', 'b', 'c', 'd'],
                userAgentPackageName: 'climat_et_energie_solaire',
              ),

              // Contour de la zone interrogée.
              PolygonLayer(
                polygons: [
                  for (final z in _zones)
                    Polygon(
                      points: [
                        LatLng(z.sud, z.ouest),
                        LatLng(z.sud, z.est),
                        LatLng(z.nord, z.est),
                        LatLng(z.nord, z.ouest),
                      ],
                      borderColor: Colors.blueGrey,
                      borderStrokeWidth: 2,
                    ),
                ],
              ),

              // CircleLayer reste fluide avec des milliers de points.
              CircleLayer(
                circles: [
                  for (final d in triees)
                    CircleMarker(
                      point: LatLng(d.latitude, d.longitude),
                      radius: 4, // en pixels
                      color: _couleur(d.frp),
                    ),
                ],
              ),

              MarkerLayer(
                markers: [
                  Marker(
                    point: _center,
                    child: const Icon(
                      Icons.location_on,
                      color: Colors.blue,
                      size: 32,
                    ),
                  ),
                ],
              ),

              RichAttributionWidget(
                attributions: [
                  TextSourceAttribution(
                    '© OpenStreetMap contributors © CARTO',
                  ),
                  TextSourceAttribution('Détections : NASA FIRMS'),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 16,
          children: [
            _legende(_faible, 'moins de ${_seuilMoyen.toInt()} MW'),
            _legende(
              _moyen,
              '${_seuilMoyen.toInt()} à ${_seuilFort.toInt()} MW',
            ),
            _legende(_fort, '${_seuilFort.toInt()} MW et plus'),
          ],
        ),
      ],
    );
  }
}