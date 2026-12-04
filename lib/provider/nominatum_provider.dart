import 'dart:convert';

import 'package:http/http.dart' as http;

class NominatumProvider {
  // Cache mémoire : évite de re-géocoder la même recherche
  // (et respecte la limite de 1 requête/seconde de Nominatim).
  static final Map<String, List<double>> _cache = {};

  Future<List<double>> getCoordonnees(String recherche) async {
    final query = recherche.trim();

    // Cas "latitude, longitude" : on n'utilise pas Nominatim
    final morceaux = query.split(',');
    if (morceaux.length == 2) {
      final lat = double.tryParse(morceaux[0].trim());
      final lon = double.tryParse(morceaux[1].trim());
      if (lat != null && lon != null) {
        return [lat, lon];
      }
    }

    final cle = query.toLowerCase();
    final enCache = _cache[cle];
    if (enCache != null) return enCache;

    // Uri.https encode les espaces, les &, etc.
    final url = Uri.https('nominatim.openstreetmap.org', '/search', {
      'q': query,
      'format': 'json',
      'limit': '1',
    });

    final response = await http.get(url, headers: {
      // Nominatim exige un User-Agent identifiable : adapte-le à ton app.
      'User-Agent': 'climat_et_energie_solaire/1.0 (contact: ton-email@exemple.fr)',
    });

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      if (data is List && data.isNotEmpty) {
        final lat = double.parse(data[0]['lat']);
        final lon = double.parse(data[0]['lon']);
        final coords = [lat, lon];
        _cache[cle] = coords;
        return coords;
      }
      throw Exception('Aucune coordonnée trouvée pour $query');
    }

    throw Exception('Erreur Nominatim : ${response.statusCode}');
  }
}