import 'dart:convert';

import 'package:http/http.dart' as http;

class NasaPowerProvider {
  static const String baseUrl =
      'https://power.larc.nasa.gov/api/temporal/monthly/point';

  // Valeur NASA pour "donnée manquante"
  static const double _valeurManquante = -999;

  // Cache en mémoire partagé : clé = coordonnées arrondies + période.
  static final Map<String, Future<Map<int, double>>> _cache = {};

  /// Température moyenne (T2M) par année, en UNE seule requête
  /// pour toute la période [anneeDebut, anneeFin].
  Future<Map<int, double>> getTemperaturesAnnuelles({
    required double latitude,
    required double longitude,
    required int anneeDebut,
    required int anneeFin,
  }) {
    final cle = '${latitude.toStringAsFixed(2)}|${longitude.toStringAsFixed(2)}'
        '|$anneeDebut|$anneeFin';

    final futur = _cache.putIfAbsent(
      cle,
      () => _telecharger(latitude, longitude, anneeDebut, anneeFin),
    );

    // En cas d'échec, on ne garde pas l'erreur en cache.
    futur.catchError((_) {
      _cache.remove(cle);
      return <int, double>{};
    });

    return futur;
  }

  Future<Map<int, double>> _telecharger(
    double latitude,
    double longitude,
    int anneeDebut,
    int anneeFin,
  ) async {
    final url = Uri.parse(baseUrl).replace(
      queryParameters: {
        'parameters': 'T2M',
        'community': 'RE',
        'longitude': longitude.toString(),
        'latitude': latitude.toString(),
        'start': anneeDebut.toString(),
        'end': anneeFin.toString(),
        'format': 'JSON',
      },
    );

    final response = await http.get(url);

    if (response.statusCode != 200) {
      throw Exception('Erreur NASA POWER : ${response.statusCode}');
    }

    final data = jsonDecode(response.body);
    final Map<String, dynamic> mensuel =
        data['properties']['parameter']['T2M'];

    // Clés au format AAAAMM (01..12). Le mois "13" est la moyenne annuelle
    // fournie par NASA : on l'ignore et on recalcule nous-mêmes.
    final Map<int, List<double>> parAnnee = {};

    mensuel.forEach((cle, valeur) {
      if (cle.length != 6) return;
      final annee = int.tryParse(cle.substring(0, 4));
      final mois = int.tryParse(cle.substring(4));
      if (annee == null || mois == null || mois < 1 || mois > 12) return;

      final v = (valeur as num).toDouble();
      if (v == _valeurManquante) return;

      parAnnee.putIfAbsent(annee, () => []).add(v);
    });

    final resultat = <int, double>{};
    parAnnee.forEach((annee, valeurs) {
      if (valeurs.isNotEmpty) {
        resultat[annee] = valeurs.reduce((a, b) => a + b) / valeurs.length;
      }
    });

    if (resultat.isEmpty) {
      throw Exception('Aucune donnée NASA POWER pour cette position');
    }

    return resultat;
  }
}