import 'dart:math' as math;

import 'package:climat_et_energie_solaire/provider/nasa_firms_provider.dart';
import 'package:climat_et_energie_solaire/provider/nominatum_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

/// Carte des détections de feux autour d'un point, avec légende et synthèse.
class CarteFeux extends StatefulWidget {
  final Coordonnees coordonnees;
  final BilanFeux? bilan;

  /// Rayon de la recherche : fixe la zone dessinée et le zoom.
  final double rayonKm;

  const CarteFeux({
    super.key,
    required this.coordonnees,
    required this.bilan,
    required this.rayonKm,
  });

  @override
  State<CarteFeux> createState() => _CarteFeuxState();
}

class _CarteFeuxState extends State<CarteFeux> {
  // Seuils de puissance radiative (MW) pour distinguer trois niveaux d'intensité.
  static const double _seuilMoyen = 10;
  static const double _seuilFort = 50;

  // Palette : ocre (< 10 MW), terracotta (10–50 MW), bordeaux (≥ 50 MW).
  static const Color _couleurFaible = Color(0xFFD99B26);
  static const Color _couleurModere = Color(0xFFC25E48);
  static const Color _couleurFort = Color(0xFF713638);

  static const Distance _distance = Distance();

  final MapController _mapController = MapController();
  DetectionFeu? _selection;

  LatLng get _center => LatLng(widget.coordonnees.latitude, widget.coordonnees.longitude);

  List<Rectangle> get _zones => FirmsProvider.rectangles(
        widget.coordonnees.latitude,
        widget.coordonnees.longitude,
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
      ? _couleurFort
      : frp >= _seuilMoyen
          ? _couleurModere
          : _couleurFaible;

  static String _date(DateTime d) => '${d.day.toString().padLeft(2, '0')}/'
      '${d.month.toString().padLeft(2, '0')}/${d.year}';

  /// Date et heure exactes en UTC pour l'infobulle d'un point chaud.
  static String _dateHeure(DateTime d) => '${_date(d)} · '
      '${d.hour.toString().padLeft(2, '0')}:'
      '${d.minute.toString().padLeft(2, '0')} UTC';

  /// Sélectionne le point chaud le plus proche du clic (dans un rayon de ~22 px).
  void _selectionnerProche(LatLng point) {
    final detections = widget.bilan?.detections ?? const <DetectionFeu>[];
    if (detections.isEmpty) return;

    // Distance en mètres correspondant à 22 pixels sur la carte.
    final metresParPixel = 156543.03 * // résolution de référence à un zoom de 0 (en mètres/pixel).
        math.cos(point.latitude * math.pi / 180).abs() / // correction selon la latitude.
        math.pow(2, _mapController.camera.zoom); // plus le zoom augmente, plus le nombre de mètres par pixel diminue.
    final seuilMetres = 22 * metresParPixel; // rayon de sélection autour du clic.

    DetectionFeu? plusProche;
    double meilleurDist = double.infinity;

    for (final d in detections) {
      final dist = _distance.distance(point, LatLng(d.latitude, d.longitude));
      if (dist <= seuilMetres && dist < meilleurDist) {
        meilleurDist = dist;
        plusProche = d;
      }
    }

    setState(() => _selection = plusProche);
  }

  @override
  void didUpdateWidget(covariant CarteFeux oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.bilan != widget.bilan) {
      _selection = null;
    }

    if (oldWidget.coordonnees.latitude != widget.coordonnees.latitude ||
        oldWidget.coordonnees.longitude != widget.coordonnees.longitude ||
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

  /// Élément de légende (pastille + libellé agrandi).
  Widget _legende(Color couleur, String texte, ColorScheme scheme) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.circle, size: 11, color: couleur),
        const SizedBox(width: 6),
        Text(
          texte,
          style: TextStyle(fontSize: 13.5, color: scheme.onSurfaceVariant),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final cartoApiKey = dotenv.maybeGet('cartoApiKey');

    final suffixeCle = (cartoApiKey == null || cartoApiKey.isEmpty)
        ? ''
        : '?key=$cartoApiKey';

    final bilan = widget.bilan;
    final detections = bilan?.detections ?? const <DetectionFeu>[];
    final jour = bilan?.jourLePlusActif;
    final fort = bilan?.plusIntense;

    // Les feux les plus forts sont dessinés en dernier, donc au-dessus.
    final triees = [...detections]..sort((a, b) => a.frp.compareTo(b.frp));

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // En-tête de la carte (sans pilule).
            Text('Carte des foyers', style: theme.textTheme.titleMedium),
            const SizedBox(height: 2),
            Text(
              'Rayon de ${widget.rayonKm.toStringAsFixed(0)} km',
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 14),

            // Carte encadrée avec coins arrondis.
            ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: Container(
                height: 300,
                width: double.infinity,
                decoration: BoxDecoration(
                  border: Border.all(color: scheme.outlineVariant),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: FlutterMap(
                  mapController: _mapController,
                  options: MapOptions(
                    initialCameraFit: _cadrage,
                    onTap: (_, point) => _selectionnerProche(point),
                  ),
                  children: [
                    TileLayer(
                      urlTemplate:
                          'https://{s}.basemaps.cartocdn.com/light_all/{z}/{x}/{y}{r}.png$suffixeCle',
                      subdomains: const ['a', 'b', 'c', 'd'],
                      userAgentPackageName: 'https://github.com/PGangneux/Climat-et-nergie-solaire',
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
                            borderColor: scheme.secondary,
                            borderStrokeWidth: 1.5,
                          ),
                      ],
                    ),

                    // Points de détections FIRMS.
                    CircleLayer(
                      circles: [
                        for (final d in triees)
                          CircleMarker(
                            point: LatLng(d.latitude, d.longitude),
                            radius: d.frp >= _seuilFort
                                ? 5.5
                                : d.frp >= _seuilMoyen
                                    ? 4.5
                                    : 3.5,
                            color: _couleur(d.frp),
                          ),
                      ],
                    ),

                    // Point central du lieu choisi par l'utilisateur.
                    CircleLayer(
                      circles: [
                        CircleMarker(
                          point: _center,
                          radius: 6,
                          color: scheme.primary,
                          borderColor: Colors.white,
                          borderStrokeWidth: 2,
                        ),
                        // Contour sur le point chaud sélectionné.
                        if (_selection != null)
                          CircleMarker(
                            point: LatLng(
                              _selection!.latitude,
                              _selection!.longitude,
                            ),
                            radius: 8,
                            color: _couleur(_selection!.frp),
                            borderColor: scheme.inverseSurface,
                            borderStrokeWidth: 2,
                          ),
                      ],
                    ),

                    // Infobulle flottante au-dessus du point chaud cliqué (style graphique).
                    if (_selection != null)
                      MarkerLayer(
                        markers: [
                          Marker(
                            point: LatLng(
                              _selection!.latitude,
                              _selection!.longitude,
                            ),
                            width: 190,
                            height: 62,
                            alignment: Alignment.topCenter,
                            child: GestureDetector(
                              onTap: () => setState(() => _selection = null),
                              child: Padding(
                                padding: const EdgeInsets.only(bottom: 10),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    color: scheme.inverseSurface,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Text(
                                        '${_selection!.frp.toStringAsFixed(1)} MW',
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.w700,
                                          fontSize: 12.5,
                                        ),
                                      ),
                                      Text(
                                        _dateHeure(_selection!.dateUtc),
                                        style: const TextStyle(
                                          color: Colors.white70,
                                          fontSize: 11,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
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
            ),
            const SizedBox(height: 12),

            // Légende agrandie avec les seuils exacts en mégawatts (FRP).
            Wrap(
              spacing: 14,
              runSpacing: 6,
              children: [
                _legende(scheme.primary, 'Lieu choisi', scheme),
                _legende(
                  _couleurFaible,
                  'Faible (< ${_seuilMoyen.toInt()} MW)',
                  scheme,
                ),
                _legende(
                  _couleurModere,
                  'Modéré (${_seuilMoyen.toInt()}–${_seuilFort.toInt()} MW)',
                  scheme,
                ),
                _legende(
                  _couleurFort,
                  'Fort (≥ ${_seuilFort.toInt()} MW)',
                  scheme,
                ),
              ],
            ),

            // Synthèse des résultats + précision permanente sur les pixels chauds.
            const Divider(height: 24),
            if (bilan != null && detections.isEmpty)
              Text(
                'Pas de feu détecté.',
                style: theme.textTheme.bodyMedium,
              )
            else ...[
              if (jour != null)
                Text(
                  'Jour le plus actif : ${_date(jour.key)} (${jour.value} détections)',
                  style: theme.textTheme.bodyMedium,
                ),
              if (fort != null)
                Text(
                  'Détection la plus intense : ${fort.frp.toStringAsFixed(1)} MW '
                  'le ${_date(fort.dateUtc)}',
                  style: theme.textTheme.bodyMedium,
                ),
            ],
            if (bilan != null && bilan.joursNonCouverts.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  'Total partiel : ${bilan.joursNonCouverts.length} jour(s) '
                  'sans données.',
                  style: TextStyle(color: scheme.error, fontSize: 13),
                ),
              ),
            if (bilan != null) const SizedBox(height: 6),
            Text(
              'Une détection correspond à un pixel chaud (pas forcément un '
              'incendie distinct). Dates en UTC.',
              style: theme.textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}