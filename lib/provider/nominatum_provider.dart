import 'dart:convert';

import 'package:http/http.dart' as http;

class NominatumProvider {
  static const String baseUrl = 'https://nominatim.org/search';

  Future<List<double>> getCoordonnees(String city) async {
      // Cas "latitude, longitude" on utilise pas nominatum
    final morceaux = city.split(',');
    if (morceaux.length == 2) {
      final lat = double.tryParse(morceaux[0].trim());
      final lon = double.tryParse(morceaux[1].trim());
      if (lat != null && lon != null) {
        return [lat, lon];
      }
    }


    // Cas nom de ville
    // Uri.https encode les espaces, les &, etc.
    final url = Uri.https('nominatim.openstreetmap.org', '/search', {
      'q': city,
      'format': 'json',
      'limit': '1',
    });
    final response = await http.get(url, headers: {'User-Agent': 'FlutterApp'});
    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      if (data.isNotEmpty) {
        final lat = double.parse(data[0]['lat']);
        final lon = double.parse(data[0]['lon']);
        return [lat, lon];
      }
    }
    print('URL Nominatum : $url');
    print('Code erreur : ${response.statusCode}');
    print('Réponse Nominatum : ${response.body}');
    throw Exception("Aucune coordonnée trouvée pour $city");
  }
}
