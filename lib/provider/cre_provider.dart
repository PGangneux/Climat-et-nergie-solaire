import 'dart:convert';

import 'package:http/http.dart' as http;

/// Prix du kWh du tarif réglementé (option Base) d'après le CSV de la CRE,
/// lu via l'API tabulaire de data.gouv.fr (cre.fr n'autorise pas le CORS).
///
/// Colonnes : DATE_DEBUT, DATE_FIN, P_SOUSCRITE (kVA), PART_FIXE_HT,
/// PART_FIXE_TTC, PART_VARIABLE_HT, PART_VARIABLE_TTC (€/kWh).
/// Le fichier est chronologique (les nouveaux barèmes sont ajoutés à la fin) :
/// on trie par __id décroissant et on lit une seule page des lignes récentes.
class CreProvider {
  static const String _url =
      'https://tabular-api.data.gouv.fr/api/resources/c13d05e5-9e55-4d03-bf7e-042a2ade7e49/data/';

  static Map<int, double>? _cacheGlobal; // une requête par session
  final http.Client _client;
  final bool _estClientPersonnalise;
  Map<int, double>? _cacheLocal;

  CreProvider({http.Client? client})
      : _client = client ?? http.Client(),
        _estClientPersonnalise = client != null;

  /// Prix TTC du kWh en vigueur, par puissance souscrite (kVA).
  Future<Map<int, double>> getPrixKwhBase() async {
    final cache = _estClientPersonnalise ? _cacheLocal : _cacheGlobal;
    if (cache != null) return cache;

    // 50 lignes permettent de récupérer jusqu'à 10 périodes tarifaires complètes
    final uri = Uri.parse(_url)
        .replace(queryParameters: {'__id__sort': 'desc', 'page_size': '50'});
    final reponse = await _client.get(uri);
    if (reponse.statusCode != 200) {
      throw Exception('API data.gouv.fr : HTTP ${reponse.statusCode}');
    }
    final lignes = (jsonDecode(utf8.decode(reponse.bodyBytes))['data'] as List)
        .cast<Map<String, dynamic>>();

    // Lignes du plus récent au plus ancien : on garde, pour chaque puissance,
    // la première dont le barème a déjà commencé (ignore les barèmes futurs).
    final maintenant = DateTime.now();
    final retenu = <int, (DateTime?, double)>{};
    for (final l in lignes) {
      final puissanceBrute = l['P_SOUSCRITE'];
      final prixBrut = l['PART_VARIABLE_TTC'];
      if (puissanceBrute == null || prixBrut == null) continue;
      final puissance = (puissanceBrute as num).toInt();
      final prix = (prixBrut as num).toDouble();

      final dateBrute = l['DATE_DEBUT'];
      final DateTime debut = DateTime.parse(dateBrute);

      if (debut.isAfter(maintenant)) continue;

      retenu.putIfAbsent(puissance, () => (debut, prix));
    }
    if (retenu.isEmpty) throw Exception('Aucun tarif Base trouvé');

    // Enregistre le résultat puis le renvoie.
    final resultat = {for (final e in retenu.entries) e.key: e.value.$2};
    if (_estClientPersonnalise) {
      _cacheLocal = resultat;
    } else {
      _cacheGlobal = resultat;
    }
    return resultat;
  }
}
