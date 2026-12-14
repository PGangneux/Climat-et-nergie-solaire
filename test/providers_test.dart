import 'dart:convert';

import 'package:climat_et_energie_solaire/provider/cre_provider.dart';
import 'package:climat_et_energie_solaire/provider/nasa_firms_provider.dart';
import 'package:climat_et_energie_solaire/provider/nasa_power_provider.dart';
import 'package:climat_et_energie_solaire/provider/nominatum_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  group('NominatumProvider (MockClient)', () {
    test('parse directement "lat, lon" sans appel réseau', () async {
      var appels = 0;
      final client = MockClient((_) async {
        appels++;
        return http.Response('[]', 500);
      });

      final provider = NominatumProvider(client: client);
      final lieux = await provider.rechercherLieux('45.76404, 4.83566');

      expect(lieux.length, 1);
      expect(lieux.first.coordonnees, const Coordonnees(45.76404, 4.83566));
      expect(appels, 0);
    });

    test('géocode une ville via Nominatim, met en cache et vérifie User-Agent', () async {
      var appels = 0;
      final client = MockClient((request) async {
        appels++;
        expect(request.url.host, 'nominatim.openstreetmap.org');
        expect(request.url.queryParameters['q'], 'Lyon');
        expect(request.headers['User-Agent'], isNotEmpty);

        return http.Response(
          jsonEncode([
            {'lat': '45.7578137', 'lon': '4.8320114'},
          ]),
          200,
        );
      });

      final provider = NominatumProvider(client: client);
      final l1 = await provider.rechercherLieux('Lyon');
      final l2 = await provider.rechercherLieux('  lyon ');

      expect(l1.length, 1);
      expect(l1.first.coordonnees, const Coordonnees(45.7578137, 4.8320114));
      expect(l2, l1);
      expect(appels, 1);
    });

    test('rechercherLieux retourne plusieurs homonymes typés', () async {
      final client = MockClient((request) async {
        expect(request.url.queryParameters['limit'], '5');
        return http.Response(
          jsonEncode([
            {
              'display_name': 'Valence, Drôme, Auvergne-Rhône-Alpes, France',
              'lat': '44.9333',
              'lon': '4.8924',
            },
            {
              'display_name': 'Valence, Communauté valencienne, Espagne',
              'lat': '39.4699',
              'lon': '-0.3763',
            },
          ]),
          200,
        );
      });

      final lieux = await NominatumProvider(
        client: client,
      ).rechercherLieux('Valence');

      expect(lieux.length, 2);
      expect(lieux[0].nomCourt, 'Valence, Drôme');
      expect(lieux[0].coordonnees, const Coordonnees(44.9333, 4.8924));
      expect(lieux[1].nomCourt, 'Valence, Communauté valencienne');
      expect(lieux[1].coordonnees, const Coordonnees(39.4699, -0.3763));
    });

    test('lève une exception si aucun résultat ou erreur HTTP', () async {
      final clientVide = MockClient((_) async => http.Response('[]', 200));
      expect(
        () => NominatumProvider(client: clientVide).rechercherLieux('Inconnue'),
        throwsException,
      );

      final clientErreur = MockClient((_) async => http.Response('Erreur', 429));
      expect(
        () => NominatumProvider(client: clientErreur).rechercherLieux('Paris'),
        throwsException,
      );
    });
  });

  group('NasaPowerProvider (MockClient)', () {
    test('getTemperaturesAnnuelles ignore mois 13 et -999, calcule les moyennes et utilise le cache', () async {
      var appels = 0;
      var cacheSignale = 0;
      final client = MockClient((request) async {
        appels++;
        expect(request.url.host, 'power.larc.nasa.gov');
        expect(request.url.queryParameters['parameters'], 'T2M');

        return http.Response(
          jsonEncode({
            'properties': {
              'parameter': {
                'T2M': {
                  '202001': 10.0,
                  '202002': 14.0,
                  '202003': -999, // valeur manquante ignorée
                  '202013': 99.0, // moyenne annuelle NASA ignorée
                  '202101': 15.0,
                },
              },
            },
          }),
          200,
        );
      });

      final provider = NasaPowerProvider(client: client);

      final res1 = await provider.getTemperaturesAnnuelles(
        latitude: 45.76,
        longitude: 4.83,
        anneeDebut: 2020,
        anneeFin: 2021,
        onCacheUtilise: () => cacheSignale++,
      );
      final res2 = await provider.getTemperaturesAnnuelles(
        latitude: 45.76,
        longitude: 4.83,
        anneeDebut: 2020,
        anneeFin: 2021,
        onCacheUtilise: () => cacheSignale++,
      );

      expect(res1[2020], closeTo(12.0, 1e-9));
      expect(res1[2021], closeTo(15.0, 1e-9));
      expect(res2, res1);
      expect(appels, 1);
      expect(cacheSignale, 1);
    });

    test('getEnsoleillementMensuel parse JAN..DEC vers 1..12 et gère les données incomplètes', () async {
      var cacheSignale = 0;
      final clientOk = MockClient((request) async {
        expect(request.url.queryParameters['parameters'], 'ALLSKY_SFC_SW_DWN');
        return http.Response(
          jsonEncode({
            'properties': {
              'parameter': {
                'ALLSKY_SFC_SW_DWN': {
                  'JAN': 1.5,
                  'FEB': 2.3,
                  'MAR': 3.5,
                  'APR': 4.6,
                  'MAY': 5.5,
                  'JUN': 6.2,
                  'JUL': 6.5,
                  'AUG': 5.8,
                  'SEP': 4.2,
                  'OCT': 2.7,
                  'NOV': 1.6,
                  'DEC': 1.2,
                },
              },
            },
          }),
          200,
        );
      });

      final provider = NasaPowerProvider(client: clientOk);
      final mois = await provider.getEnsoleillementMensuel(
        latitude: 43.30,
        longitude: 5.37,
        onCacheUtilise: () => cacheSignale++,
      );
      await provider.getEnsoleillementMensuel(
        latitude: 43.30,
        longitude: 5.37,
        onCacheUtilise: () => cacheSignale++,
      );

      expect(mois.length, 12);
      expect(mois[1], closeTo(1.5, 1e-9));
      expect(mois[7], closeTo(6.5, 1e-9));
      expect(mois[12], closeTo(1.2, 1e-9));
      expect(cacheSignale, 1);

      final clientIncomplet = MockClient(
        (_) async => http.Response(
          jsonEncode({
            'properties': {
              'parameter': {
                'ALLSKY_SFC_SW_DWN': {'JAN': -999},
              },
            },
          }),
          200,
        ),
      );
      expect(
        () => NasaPowerProvider(client: clientIncomplet).getEnsoleillementMensuel(
          latitude: 43.30,
          longitude: 5.37,
        ),
        throwsException,
      );
    });
  });

  group('CreProvider (MockClient)', () {
    test('parse les tarifs Base en vigueur en ignorant les barèmes futurs', () async {
      var appels = 0;
      final client = MockClient((request) async {
        appels++;
        expect(request.url.host, 'tabular-api.data.gouv.fr');

        return http.Response(
          jsonEncode({
            'data': [
              // Barème futur ignoré
              {
                'P_SOUSCRITE': 6,
                'PART_VARIABLE_TTC': 0.9999,
                'DATE_DEBUT': '2099-01-01',
              },
              // Barème en vigueur le plus récent pour 6 kVA et 9 kVA
              {
                'P_SOUSCRITE': 6,
                'PART_VARIABLE_TTC': 0.2516,
                'DATE_DEBUT': '2025-02-01',
              },
              {
                'P_SOUSCRITE': 9,
                'PART_VARIABLE_TTC': 0.2516,
                'DATE_DEBUT': '2025-02-01',
              },
              // Ancien barème pour 6 kVA (ignoré car déjà retenu)
              {
                'P_SOUSCRITE': 6,
                'PART_VARIABLE_TTC': 0.1900,
                'DATE_DEBUT': '2023-08-01',
              },
              // Ligne incomplète ignorée
              {
                'P_SOUSCRITE': null,
                'PART_VARIABLE_TTC': 0.20,
                'DATE_DEBUT': '2024-01-01',
              },
            ],
          }),
          200,
        );
      });

      final provider = CreProvider(client: client);
      final tarifs1 = await provider.getPrixKwhBase();
      final tarifs2 = await provider.getPrixKwhBase();

      expect(tarifs1[6], closeTo(0.2516, 1e-9));
      expect(tarifs1[9], closeTo(0.2516, 1e-9));
      expect(tarifs2, tarifs1);
      expect(appels, 1);
    });

    test('lève une exception en cas d erreur HTTP', () async {
      final client = MockClient((_) async => http.Response('Server Error', 503));
      expect(() => CreProvider(client: client).getPrixKwhBase(), throwsException);
    });
  });

  group('FirmsProvider (MockClient)', () {
    test('rectangles coupe en deux zones au franchissement de ±180°', () {
      final standard = FirmsProvider.rectangles(45.0, 5.0, 50);
      expect(standard.length, 1);

      final dateline = FirmsProvider.rectangles(0.0, 179.9, 50);
      expect(dateline.length, 2);
    });

    test('rechercher interroge disponibilités puis CSV area et filtre type=0', () async {
      final appels = <String>[];
      final progressions = <(int, int)>[];

      final client = MockClient((request) async {
        final path = request.url.path;
        appels.add(path);

        if (path.contains('/data_availability/')) {
          return http.Response(
            'data_id,min_date,max_date\n'
            'VIIRS_NOAA20_SP,2024-01-01,2024-08-10\n'
            'VIIRS_NOAA20_NRT,2024-08-11,2024-08-15\n',
            200,
          );
        }

        if (path.contains('/area/csv/')) {
          return http.Response(
            'latitude,longitude,acq_date,acq_time,frp,confidence,type\n'
            '43.5123,5.4123,2024-08-10,930,42.5,h,0\n'
            '43.5500,5.4500,2024-08-10,1345,80.0,n,2\n',
            200,
          );
        }

        return http.Response('Not found', 404);
      });

      final provider = FirmsProvider(mapKey: 'TEST_KEY', client: client);
      final bilan = await provider.rechercher(
        latitude: 43.5,
        longitude: 5.4,
        debut: DateTime.utc(2024, 8, 10),
        fin: DateTime.utc(2024, 8, 12),
        rayonKm: 25,
        progression: (fait, total) => progressions.add((fait, total)),
      );

      // 1 jour en SP + 2 jours en NRT => 2 tranches + 1 appel disponibilités = 3 requêtes
      expect(appels.length, 3);
      expect(progressions, const [(1, 2), (2, 2)]);
      expect(bilan.sources, {'VIIRS_NOAA20_SP', 'VIIRS_NOAA20_NRT'});
      // Le pixel type=2 (source fixe/volcan) est écarté ; seul type=0 est gardé pour chacune des 2 tranches.
      expect(bilan.nombre, 2);
      expect(bilan.detections.first.frp, closeTo(42.5, 1e-9));
      expect(
        bilan.detections.first.dateUtc,
        DateTime.utc(2024, 8, 10, 9, 30),
      );
      expect(bilan.plusIntense?.frp, closeTo(42.5, 1e-9));
    });

    test('lève une exception si la clé MAP_KEY est manquante', () async {
      final client = MockClient((_) async => http.Response('', 200));
      final provider = FirmsProvider(mapKey: '', client: client);

      expect(
        () => provider.rechercher(
          latitude: 43.5,
          longitude: 5.4,
          debut: DateTime.utc(2024, 8, 10),
          fin: DateTime.utc(2024, 8, 10),
        ),
        throwsException,
      );
    });
  });
}
