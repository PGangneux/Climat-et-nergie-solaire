import 'dart:convert';

import 'package:climat_et_energie_solaire/climat/calcul_climat.dart';
import 'package:http/http.dart' as http;

class NasaPowerProvider {
  static const String baseUrl =
      'https://power.larc.nasa.gov/api/temporal/monthly/point';

  // Moyennes sur le long terme (une valeur par mois, JAN..DEC) (JANV 2001 - DEC 2020).
  static const String climatologieUrl =
      'https://power.larc.nasa.gov/api/temporal/climatology/point';

  // Valeur NASA pour "donnée manquante"
  static const double _valeurManquante = -999;

  // Caches en mémoire partagés : clé = coordonnées arrondies (+ période).
  static final Map<String, Future<Map<int, double>>> _cacheGlobal = {};
  static final Map<String, Future<Map<int, double>>>
      _cacheEnsoleillementGlobal = {};

  final http.Client _client;
  final bool _estClientPersonnalise;
  final Map<String, Future<Map<int, double>>> _cacheLocal = {};
  final Map<String, Future<Map<int, double>>> _cacheEnsoleillementLocal = {};

  NasaPowerProvider({http.Client? client})
      : _client = client ?? http.Client(),
        _estClientPersonnalise = client != null;

  /// Température moyenne (T2M) par année, en UNE seule requête
  /// pour toute la période [anneeDebut, anneeFin].
  Future<Map<int, double>> getTemperaturesAnnuelles({
    required double latitude,
    required double longitude,
    required int anneeDebut,
    required int anneeFin,
    void Function()? onCacheUtilise,
  }) {
    final cache = _estClientPersonnalise ? _cacheLocal : _cacheGlobal;
    final cle = '${latitude.toStringAsFixed(2)}|${longitude.toStringAsFixed(2)}'
        '|$anneeDebut|$anneeFin';

    final dejaEnCache = cache.containsKey(cle);
    final futur = cache.putIfAbsent(
      cle,
      () => _telecharger(latitude, longitude, anneeDebut, anneeFin),
    );
    if (dejaEnCache) {
      onCacheUtilise?.call();
    }

    // En cas d'échec, on ne garde pas l'erreur en cache.
    futur.catchError((_) {
      cache.remove(cle);
      return <int, double>{};
    });

    return futur;
  }

  static const List<String> _mois = [
    'JAN', 'FEB', 'MAR', 'APR', 'MAY', 'JUN',
    'JUL', 'AUG', 'SEP', 'OCT', 'NOV', 'DEC',
  ];

  /// Ensoleillement moyen sur une surface HORIZONTALE, en kWh/m²/jour,
  /// pour chaque mois (clé 1 = janvier ... 12 = décembre).
  /// Paramètre NASA : ALLSKY effet nuage SFC a la surface de la terre
  /// SW lumière du soleil (rayonnement a courte longeur d'onde) DWN qui arrive vers le bas, sur le sol
  /// communauté RE: énergies renouvelables (solaire, éolien).
  Future<Map<int, double>> getEnsoleillementMensuel({
    required double latitude,
    required double longitude,
    void Function()? onCacheUtilise,
  }) {
    final cache = _estClientPersonnalise
        ? _cacheEnsoleillementLocal
        : _cacheEnsoleillementGlobal;
    final cle =
        '${latitude.toStringAsFixed(2)}|${longitude.toStringAsFixed(2)}';

    final dejaEnCache = cache.containsKey(cle);
    final futur = cache.putIfAbsent(
      cle,
      () => _telechargerEnsoleillement(latitude, longitude),
    );
    if (dejaEnCache) {
      onCacheUtilise?.call();
    }

    // En cas d'échec, on ne garde pas l'erreur en cache.
    futur.catchError((_) {
      cache.remove(cle);
      return <int, double>{};
    });

    return futur;
  }

  Future<Map<int, double>> _telechargerEnsoleillement(
    double latitude,
    double longitude,
  ) async {
    final url = Uri.parse(climatologieUrl).replace(
      queryParameters: {
        'parameters': 'ALLSKY_SFC_SW_DWN', // rayonnement solaire horizontal (kWh/m²/jour)
        'community': 'RE', // RE : valeurs en kWh/m²/jour
        'longitude': longitude.toString(),
        'latitude': latitude.toString(),
        'format': 'JSON',
      },
    );

    final response = await _client.get(url);

    if (response.statusCode != 200) {
      throw Exception('Erreur NASA POWER : ${response.statusCode}');
    }

    final data = jsonDecode(response.body);
    final Map<String, dynamic> valeurs =
        data['properties']['parameter']['ALLSKY_SFC_SW_DWN'];

    final resultat = <int, double>{};
    for (var i = 0; i < _mois.length; i++) {
      final v = (valeurs[_mois[i]] as num?)?.toDouble();
      if (v == null || v == _valeurManquante) {
        throw Exception('Ensoleillement NASA POWER incomplet pour ce lieu');
      }
      resultat[i + 1] = v;
    }

    return resultat;
  }

  Future<Map<int, double>> _telecharger(
    double latitude,
    double longitude,
    int anneeDebut,
    int anneeFin,
  ) async {
    final url = Uri.parse(baseUrl).replace(
      queryParameters: {
        'parameters': 'T2M', // température moyenne de l'air à 2 m au-dessus du sol (°C)
        'community': 'RE',
        'longitude': longitude.toString(),
        'latitude': latitude.toString(),
        'start': anneeDebut.toString(),
        'end': anneeFin.toString(),
        'format': 'JSON',
      },
    );

    final response = await _client.get(url);

    if (response.statusCode != 200) {
      throw Exception('Erreur NASA POWER : ${response.statusCode}');
    }

    final data = jsonDecode(response.body);
    final Map<String, dynamic> mensuel =
        data['properties']['parameter']['T2M'];

    // Clés au format AAAAMM (01..12)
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

    final resultat = calculerMoyennesAnnuelles(parAnnee);

    if (resultat.isEmpty) {
      throw Exception('Aucune donnée NASA POWER pour cette position');
    }

    return resultat;
  }
}