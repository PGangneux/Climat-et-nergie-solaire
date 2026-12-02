import 'dart:convert';

import 'package:http/http.dart' as http;

class NasaPowerProvider {
  static const String baseUrl =
      'https://power.larc.nasa.gov/api/temporal/monthly/point';

  Future<double> getTemperatureMoyenne({
    required double latitude,
    required double longitude,
    required int annee,
  }) async {
    final url = Uri.parse(baseUrl).replace(
      queryParameters: {
        'parameters': 'T2M',
        'community': 'RE',
        'longitude': longitude.toString(),
        'latitude': latitude.toString(),
        'start': annee.toString(),
        'end': annee.toString(),
        'format': 'JSON',
      },
    );

    final response = await http.get(url);

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);

      final Map<String, dynamic> temperatures = data['properties']['parameter']['T2M'];
      final double temperatureMoyenne = temperatures.values.reduce((a, b) => a + b) / temperatures.length; 

      return temperatureMoyenne;
    } else {
      print('URL NASA : $url');
      print('Code erreur : ${response.statusCode}');
      print('Réponse NASA : ${response.body}');

      throw Exception('Erreur NASA POWER : ${response.statusCode}');
    }
  }
}
