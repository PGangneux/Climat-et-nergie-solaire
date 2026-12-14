import 'dart:convert';

import 'package:http/http.dart' as http;

/// Coordonnées géographiques typées (latitude et longitude en degrés).
class Coordonnees {
  final double latitude;
  final double longitude;

  const Coordonnees(this.latitude, this.longitude);

  @override
  bool operator ==(Object other) =>
      other is Coordonnees &&
      other.latitude == latitude &&
      other.longitude == longitude;

  @override
  int get hashCode => Object.hash(latitude, longitude);

  @override
  String toString() => 'Coordonnees($latitude, $longitude)';
}

/// Résultat d'une recherche Nominatim (nom complet et coordonnées typées).
class LieuNomine {
  final String nom;
  final Coordonnees coordonnees;

  const LieuNomine({required this.nom, required this.coordonnees});

  /// Libellé raccourci (2 premiers segments) pour l'affichage en titre.
  String get nomCourt {
    final parts = nom
        .split(',')
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();
    if (parts.isEmpty) return nom;
    if (parts.length <= 2) return parts.join(', ');
    return '${parts[0]}, ${parts[1]}';
  }

  @override
  bool operator ==(Object other) =>
      other is LieuNomine &&
      other.nom == nom &&
      other.coordonnees == coordonnees;

  @override
  int get hashCode => Object.hash(nom, coordonnees);
}

class NominatumProvider {
  // Cache mémoire global : évite de re-géocoder la même recherche
  // (et respecte la limite de 1 requête/seconde de Nominatim).
  static final Map<String, List<LieuNomine>> _cacheGlobal = {};
  static DateTime? _derniereRequete;

  final http.Client _client; // objet responsable de l'envoi des requêtes HTTP
  // utile pour les tests, car chaque instance peut avoir son propre cache.
  final Map<String, List<LieuNomine>> _cacheLocal = {};
  final bool _estClientPersonnalise; // Client personnalisé : utilisation d'un cache local.

  NominatumProvider({http.Client? client})
    : _client = client ?? http.Client(),
      _estClientPersonnalise = client != null;


  /// Retourne la liste des lieux correspondant à [recherche] (jusqu'à [limite]).
  Future<List<LieuNomine>> rechercherLieux(
    String recherche, {
    int limite = 5,
  }) async {
    final query = recherche.trim();

    // Cas "latitude, longitude" : on n'utilise pas Nominatim.
    final morceaux = query.split(',');
    if (morceaux.length == 2) {
      final lat = double.tryParse(morceaux[0].trim());
      final lon = double.tryParse(morceaux[1].trim());
      if (lat != null && lon != null) {
        return [LieuNomine(nom: query, coordonnees: Coordonnees(lat, lon))];
      }
    }

    final cache = _estClientPersonnalise ? _cacheLocal : _cacheGlobal;
    final cle = '${query.toLowerCase()}|$limite';
    final enCache = cache[cle];
    if (enCache != null) return enCache;

    // Respect de la limite Nominatim : 1 requête par seconde au maximum.
    if (!_estClientPersonnalise) {
      if (_derniereRequete != null) {
        final ecoule = DateTime.now().difference(_derniereRequete!);
        const intervalle = Duration(seconds: 1);
        if (ecoule < intervalle) {
          await Future.delayed(intervalle - ecoule);
        }
      }
      _derniereRequete = DateTime.now();
    }

    // Uri.https encode les espaces, les &, etc.
    final url = Uri.https('nominatim.openstreetmap.org', '/search', {
      'q': query,
      'format': 'json',
      'limit': limite.toString(),
    });

    final response = await _client.get(
      url,
      headers: {
        // Remplacez l'URL/contact ci-dessous par votre dépôt Git ou email.
        'User-Agent': 'https://github.com/PGangneux/Climat-et-nergie-solaire',
      },
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      if (data is List && data.isNotEmpty) {
        final lieux = <LieuNomine>[
          for (final item in data)
            LieuNomine(
              nom: (item['display_name'] as String?)?.trim().isNotEmpty == true
                  ? (item['display_name'] as String).trim()
                  : query,
              coordonnees: Coordonnees(
                double.parse(item['lat']),
                double.parse(item['lon']),
              ),
            ),
        ];
        cache[cle] = lieux;
        return lieux;
      }
      throw Exception('Aucune coordonnée trouvée pour $query');
    }

    throw Exception('Erreur Nominatim : ${response.statusCode}');
  }
}
