import 'package:climat_et_energie_solaire/provider/nominatum_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

/// Page plein écran affichant uniquement une carte pour choisir un lieu
/// par appui long (long press). Retourne les coordonnées [LatLng] choisies.
class CarteChoixLieu extends StatelessWidget {
  final Coordonnees? coordonneesInitiales;

  const CarteChoixLieu({super.key, this.coordonneesInitiales});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final cartoApiKey = dotenv.maybeGet('cartoApiKey');
    final suffixeCle = (cartoApiKey == null || cartoApiKey.isEmpty)
        ? ''
        : '?key=$cartoApiKey';

    // Si un lieu est déjà recherché, on centre la carte dessus ; sinon vue France.
    final coords = coordonneesInitiales;
    final centre = coords != null
        ? LatLng(coords.latitude, coords.longitude)
        : const LatLng(46.603354, 1.888334);
    final zoom = coords != null ? 10.0 : 5.5;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Rester appuyé pour choisir votre lieu',
          style: TextStyle(fontSize: 16),
        ),
      ),
      body: FlutterMap(
        options: MapOptions(
          initialCenter: centre,
          initialZoom: zoom,
          // Un appui long renvoie immédiatement les coordonnées à la barre de recherche.
          onLongPress: (_, point) => Navigator.of(context).pop(point),
        ),
        children: [
          TileLayer(
            urlTemplate:
                'https://{s}.basemaps.cartocdn.com/light_all/{z}/{x}/{y}{r}.png$suffixeCle',
            subdomains: const ['a', 'b', 'c', 'd'],
            userAgentPackageName: 'https://github.com/PGangneux/Climat-et-nergie-solaire',
          ),
          if (coords != null)
            MarkerLayer(
              markers: [
                Marker(
                  point: centre,
                  child: Icon(
                    Icons.location_on,
                    color: scheme.primary,
                    size: 36,
                  ),
                ),
              ],
            ),
          RichAttributionWidget(
            attributions: [
              TextSourceAttribution('© OpenStreetMap contributors © CARTO'),
            ],
          ),
        ],
      ),
    );
  }
}
