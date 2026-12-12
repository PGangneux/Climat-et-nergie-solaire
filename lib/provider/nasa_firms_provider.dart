import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:http/http.dart' as http;

/// Capteur satellite. Un seul à la fois : additionner plusieurs satellites
/// compterait plusieurs fois les mêmes feux.
/// SP = archive consolidée, NRT = quasi temps réel.
enum CapteurFirms {
  noaa20('VIIRS_NOAA20_SP', 'VIIRS_NOAA20_NRT'),
  noaa21('VIIRS_NOAA21_SP', 'VIIRS_NOAA21_NRT'),
  // Suomi NPP : plus de nouvelles données depuis le 2 novembre 2026.
  snpp('VIIRS_SNPP_SP', 'VIIRS_SNPP_NRT'),
  modis('MODIS_SP', 'MODIS_NRT');

  const CapteurFirms(this.sp, this.nrt);

  final String sp;
  final String nrt;
}

/// Un pixel chaud vu par un satellite. Ce n'est PAS un incendie :
/// un même feu peut produire des dizaines de détections.
class DetectionFeu {
  final double latitude;
  final double longitude;
  final DateTime dateUtc;

  /// Puissance radiative du feu (FRP), en mégawatts.
  final double frp;

  /// VIIRS : l (faible), n (nominale), h (haute). MODIS : 0 à 100.
  final String confiance;

  const DetectionFeu({
    required this.latitude,
    required this.longitude,
    required this.dateUtc,
    required this.frp,
    required this.confiance,
  });
}

class BilanFeux {
  final List<DetectionFeu> detections;

  /// Sources réellement interrogées (SP et/ou NRT).
  final Set<String> sources;

  /// Jours demandés pour lesquels le capteur n'a pas de données.
  /// S'il y en a, le total est partiel.
  final List<DateTime> joursNonCouverts;

  const BilanFeux({
    required this.detections,
    required this.sources,
    required this.joursNonCouverts,
  });

  int get nombre => detections.length;

  /// Nombre de détections par jour (UTC).
  Map<DateTime, int> get parJour {
    final resultat = <DateTime, int>{};
    for (final d in detections) {
      final jour =
          DateTime.utc(d.dateUtc.year, d.dateUtc.month, d.dateUtc.day);
      resultat[jour] = (resultat[jour] ?? 0) + 1;
    }
    return resultat;
  }

  MapEntry<DateTime, int>? get jourLePlusActif {
    final jours = parJour.entries;
    if (jours.isEmpty) return null;
    return jours.reduce((a, b) => b.value > a.value ? b : a);
  }

  /// Détection à la puissance radiative la plus forte.
  DetectionFeu? get plusIntense => detections.isEmpty
      ? null
      : detections.reduce((a, b) => b.frp > a.frp ? b : a);
}

/// Rectangle géographique, dans l'ordre attendu par l'API "area".
typedef Rectangle = ({double ouest, double sud, double est, double nord});

class FirmsProvider {
  static const String _base = 'https://firms.modaps.eosdis.nasa.gov/api';

  /// Maximum accepté par l'API pour une requête.
  static const int joursParRequete = 5;

  /// Garde-fou pour ne pas épuiser le quota de la clé.
  static const int joursMaximum = 366;


  // API Firms ne comprend pas les km, il faut donc convertir en degrés.
  // Un degré de latitude = 111,32 km environ. Un degré de longitude
  // = 111,32 km x cos(latitude). 
  // On arrondit à 1e-6 près pour éviter les divisions par zéro aux pôles.
  static const double _kmParDegre = 111.32;

  /// Clé fournie à la compilation : --dart-define=FIRMS_MAP_KEY=...
  static const String _cleCompilation =
      String.fromEnvironment('FIRMS_MAP_KEY');

  final String cle;
  final http.Client _client;

  /// [mapKey] : clé saisie par l'utilisateur, sinon celle de la compilation.
  /// [client] : client HTTP injectable (utile pour les tests avec MockClient).
  FirmsProvider({String? mapKey, http.Client? client})
      : cle = (mapKey ?? _cleCompilation).trim(),
        _client = client ?? http.Client();

  /// Rectangle(s) s'étendant à [rayonKm] au nord, au sud, à l'est et à
  /// l'ouest du point. Deux rectangles si on franchit la longitude 180.
  static List<Rectangle> rectangles(
    double latitude,
    double longitude,
    double rayonKm,
  ) {
    final dLat = rayonKm / _kmParDegre; // l'écart à ajouter et à retirer, en degrés de latitude

    // Un degré de longitude = 111,32 km x cos(latitude). On arrondit à 1e-6
    final latitudeRad = latitude * math.pi / 180; 
    final cosLat = math.cos(latitudeRad).abs();
    // On limite à 180° pour éviter de dépasser la longitude maximale.
    // ecart à ajouter et à retirer, en degrés de longitude
    final dLon = math.min(180.0, rayonKm / (_kmParDegre * math.max(cosLat, 1e-6)));

    final sud = math.max(-90.0, latitude - dLat);
    final nord = math.min(90.0, latitude + dLat);
    final ouest = longitude - dLon;
    final est = longitude + dLon;

    Rectangle r(double o, double e) =>
        (ouest: o, sud: sud, est: e, nord: nord);


    // On ne peut pas dépasser la longitude -180 : 
    // on coupe en deux rectangles si nécessaire.
    if (ouest < -180) return [r(ouest + 360, 180), r(-180, est)];

    // On ne peut pas dépasser la longitude 180 :
    // on coupe en deux rectangles si nécessaire.
    if (est > 180) return [r(ouest, 180), r(-180, est - 360)];


    return [r(ouest, est)];
  }

  /// Détections autour d'un point, entre [debut] et [fin] inclus.
  /// [progression] reçoit (requêtes faites, requêtes totales).
  Future<BilanFeux> rechercher({
    required double latitude,
    required double longitude,
    required DateTime debut,
    required DateTime fin,
    double rayonKm = 50,
    CapteurFirms capteur = CapteurFirms.noaa20,
    void Function(int fait, int total)? progression,
  }) async {
    if (cle.isEmpty) throw Exception('Clé FIRMS (MAP_KEY) manquante');
    if (rayonKm <= 0) throw ArgumentError('Le rayon doit être positif');

    // En UTC pour éviter les décalages dus au changement d'heure.
    final premier = DateTime.utc(debut.year, debut.month, debut.day);
    final dernier = DateTime.utc(fin.year, fin.month, fin.day);
    if (dernier.isBefore(premier)) {
      throw ArgumentError('La date de fin précède la date de début');
    }
    if (dernier.difference(premier).inDays >= joursMaximum) {
      throw ArgumentError('Période limitée à $joursMaximum jours');
    }

    // On regarde quelle source (SP ou NRT) est disponible
    final dispo = await _disponibilites();

    // Vérifie si la source a des données pour ce jour.
    bool couvre(String source, DateTime jour) {
      final p = dispo[source];
      return p != null && !jour.isBefore(p.min) && !jour.isAfter(p.max);
    }

    // Découpage en tranches de 5 jours au plus, d'une seule source.
    final tranches = <({String source, DateTime debut, int jours})>[];
    final nonCouverts = <DateTime>[];
    var interrompu = true;

    for (var jour = premier;
        !jour.isAfter(dernier);
        jour = jour.add(const Duration(days: 1))) {
      // L'archive (SP) est prioritaire sur le quasi temps réel (NRT).
      final source = couvre(capteur.sp, jour)
          ? capteur.sp
          : couvre(capteur.nrt, jour)
              ? capteur.nrt
              : null;

      if (source == null) {
        nonCouverts.add(jour);
        interrompu = true; // pas de source pour ce jour
        continue;
      }

      // si la source est la même que la tranche précédente, on l'allonge d'un jour
      // sauf si on a déjà 5 jours, auquel cas on commence une nouvelle tranche.
      if (!interrompu &&
          tranches.last.source == source &&
          tranches.last.jours < joursParRequete) {
        final t = tranches.removeLast();
        tranches.add((source: t.source, debut: t.debut, jours: t.jours + 1));
      } else {
        // nouvelle tranche
        tranches.add((source: source, debut: jour, jours: 1));
      }
      interrompu = false;
    }

    if (tranches.isEmpty) {
      throw Exception('Aucune donnée sur la période demandée');
    }

    final zones = rectangles(latitude, longitude, rayonKm);
    final total = tranches.length * zones.length;
    final detections = <DetectionFeu>[];
    var fait = 0;

    // Requêtes l'une après l'autre, pour ménager le serveur et le quota.
    for (final t in tranches) {
      for (final z in zones) {
        final aire = [z.ouest, z.sud, z.est, z.nord]
            .map((v) => v.toStringAsFixed(4))
            .join(',');
        final lignes = await _csv(
          '$_base/area/csv/${Uri.encodeComponent(cle)}/${t.source}'
          '/$aire/${t.jours}/${_iso(t.debut)}',
          colonneAttendue: 'latitude',
        );
        detections.addAll(_lireDetections(lignes));
        progression?.call(++fait, total);
      }
    }

    return BilanFeux(
      detections: detections,
      sources: {for (final t in tranches) t.source},
      joursNonCouverts: nonCouverts,
    );
  }

  /// Période disponible pour chaque source (API data_availability).
  /// pour chaque source, de quelle date à quelle date y a-t-il des données ?
  /// Retourne une Map (source -> (min, max)).
  Future<Map<String, ({DateTime min, DateTime max})>> _disponibilites() async {
    final lignes = await _csv(
      '$_base/data_availability/csv/${Uri.encodeComponent(cle)}/ALL',
      colonneAttendue: 'data_id',
    );
    return {
      for (final l in lignes)
        l['data_id']!: (
          min: DateTime.parse('${l['min_date']}T00:00:00Z'),
          max: DateTime.parse('${l['max_date']}T00:00:00Z'),
        ),
    };
  }

  /// Télécharge un CSV et retourne une Map (colonne -> valeur) par ligne.
  Future<List<Map<String, String>>> _csv(
    String url, {
    required String colonneAttendue,
  }) async {
    final http.Response reponse;
    try {
      reponse =
          await _client.get(Uri.parse(url)).timeout(const Duration(seconds: 60));
    } on TimeoutException {
      throw Exception('FIRMS ne répond pas');
    } catch (_) {
      // On ne relaie pas l'erreur d'origine : elle contient l'URL, donc la clé.
      throw Exception('Impossible de contacter FIRMS');
    }

    if (reponse.statusCode != 200) {
      throw Exception(
        'Erreur FIRMS ${reponse.statusCode} (clé invalide ou quota dépassé ?)',
      );
    }

    final lignes = const LineSplitter()
        .convert(reponse.body)
        .where((l) => l.trim().isNotEmpty)
        .toList();
    final colonnes =
        lignes.isEmpty ? <String>[] : lignes.first.trim().split(',');


    return [
      for (final ligne in lignes.skip(1))
        Map.fromIterables(colonnes, ligne.trim().split(',')),
    ];
  }

  Iterable<DetectionFeu> _lireDetections(
    List<Map<String, String>> lignes,
  ) sync* {
    for (final l in lignes) {
      // Colonne présente dans les archives : 0 = feu de végétation présumé,
      // les autres valeurs (volcan, source fixe, en mer) sont écartées.
      final type = l['type'];
      if (type != null && type != '0') continue;

      // Heure au format HHMM, parfois sans les zéros de tête.
      final heure = l['acq_time']!.padLeft(4, '0');

      yield DetectionFeu(
        latitude: double.parse(l['latitude']!),
        longitude: double.parse(l['longitude']!),
        dateUtc: DateTime.parse(
          '${l['acq_date']}T${heure.substring(0, 2)}:${heure.substring(2)}:00Z',
        ),
        frp: double.tryParse(l['frp'] ?? '') ?? 0,
        confiance: l['confidence'] ?? '',
      );
    }
  }

  static String _iso(DateTime d) => d.toIso8601String().substring(0, 10);
}