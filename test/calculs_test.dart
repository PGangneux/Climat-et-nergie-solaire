import 'package:climat_et_energie_solaire/climat/calcul_climat.dart';
import 'package:climat_et_energie_solaire/rendement/calcul_rentabilite.dart';
import 'package:climat_et_energie_solaire/solaire/calcul_production.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Calculs climatiques (calcul_climat.dart)', () {
    test('calculerMoyennesAnnuelles calcule la moyenne par année', () {
      final moyennes = calculerMoyennesAnnuelles({
        2020: [10.0, 14.0, 12.0],
        2021: [15.0, 17.0],
        2022: [],
      });

      expect(moyennes.length, 2);
      expect(moyennes[2020], closeTo(12.0, 1e-9));
      expect(moyennes[2021], closeTo(16.0, 1e-9));
      expect(moyennes.containsKey(2022), isFalse);
    });

    test('calculerEcartPeriodes utilise des blocs de 10 ans si >= 20 ans', () {
      final annees = List<int>.generate(25, (i) => 2000 + i);
      final temperatures = <int, double>{
        for (var i = 0; i < annees.length; i++)
          // 10 premières années (2000..2009) à 10°C, 10 dernières (2015..2024) à 12°C
          annees[i]: i < 10 ? 10.0 : (i >= 15 ? 12.0 : 11.0),
      };

      final ecart = calculerEcartPeriodes(
        temperatures: temperatures,
        annees: annees,
      );

      expect(ecart, isNotNull);
      expect(ecart!.taillePeriode, 10);
      expect(ecart.anneeDebutMin, 2000);
      expect(ecart.anneeDebutMax, 2009);
      expect(ecart.anneeFinMin, 2015);
      expect(ecart.anneeFinMax, 2024);
      expect(ecart.moyenneDebut, closeTo(10.0, 1e-9));
      expect(ecart.moyenneFin, closeTo(12.0, 1e-9));
      expect(ecart.ecart, closeTo(2.0, 1e-9));
    });

    test('calculerEcartPeriodes adapte la taille si < 20 ans et gère le vide', () {
      expect(
        calculerEcartPeriodes(temperatures: const {}, annees: const []),
        isNull,
      );

      final ecart = calculerEcartPeriodes(
        temperatures: const {2020: 11.0, 2021: 13.0, 2022: 14.0, 2023: 16.0},
        annees: const [2020, 2021, 2022, 2023],
      );

      expect(ecart, isNotNull);
      expect(ecart!.taillePeriode, 2);
      expect(ecart.moyenneDebut, closeTo(12.0, 1e-9));
      expect(ecart.moyenneFin, closeTo(15.0, 1e-9));
      expect(ecart.ecart, closeTo(3.0, 1e-9));
    });

    test('calculerTendanceLineaire retrouve la droite exacte', () {
      expect(
        calculerTendanceLineaire(
          temperatures: const {2020: 12.0},
          annees: const [2020],
        ),
        isNull,
      );

      // y = 0.5 * (annee - 2000) + 10
      final annees = [2000, 2001, 2002, 2003, 2004];
      final temperatures = {
        for (final a in annees) a: 10.0 + 0.5 * (a - 2000),
      };

      final droite = calculerTendanceLineaire(
        temperatures: temperatures,
        annees: annees,
      );

      expect(droite, isNotNull);
      expect(droite!.penteParAn, closeTo(0.5, 1e-9));
      expect(droite.xDebut, 2000.0);
      expect(droite.yDebut, closeTo(10.0, 1e-9));
      expect(droite.xFin, 2004.0);
      expect(droite.yFin, closeTo(12.0, 1e-9));
    });
  });

  group('Calculs solaires (calcul_production.dart)', () {
    test('dimensionner déduit puissance ou surface manquante et exige au moins un champ', () {
      expect(() => dimensionner(), throwsArgumentError);

      final depuisSurface = dimensionner(surface: 20);
      expect(depuisSurface.surface, 20);
      expect(depuisSurface.puissanceCrete, closeTo(4.0, 1e-9));

      final depuisPuissance = dimensionner(puissanceCrete: 6);
      expect(depuisPuissance.puissanceCrete, 6);
      expect(depuisPuissance.surface, closeTo(30.0, 1e-9));

      final lesDeux = dimensionner(surface: 20, puissanceCrete: 5);
      expect(lesDeux.surface, 20);
      expect(lesDeux.puissanceCrete, 5);
    });

    test('rendementModule calcule Pc / surface', () {
      expect(
        rendementModule(puissanceCrete: 3.0, surface: 15.0),
        closeTo(0.20, 1e-9),
      );
    });

    test('calculerProductionMensuelle applique E(m) = H(m) * jours * Pc * PR', () {
      final ensoleillement = {
        for (var m = 1; m <= 12; m++) m: 4.0,
      };

      final prod = calculerProductionMensuelle(
        ensoleillement: ensoleillement,
        puissanceCrete: 3.0,
      );

      expect(prod.length, 12);
      // Janvier : 4.0 * 31 * 3.0 * 0.75 = 279.0 kWh
      expect(prod[1], closeTo(279.0, 1e-9));
      // Février : 4.0 * 28.25 * 3.0 * 0.75 = 254.25 kWh
      expect(prod[2], closeTo(254.25, 1e-9));
    });
  });

  group('Calculs de rentabilité (calcul_rentabilite.dart)', () {
    test('coutInstallation multiplie la puissance crête par le coût de référence', () {
      expect(coutInstallation(6), closeTo(6 * prixInstallationParKwc, 1e-9));
    });

    test('calculerRentabilite calcule gains annuels, cumuls et retour sur investissement', () {
      // Production 5000 kWh/an, 50% à 0.20€ + 50% à 0.04€ => 600 €/an
      // Coût 6000 € => amorti exactement en 10 ans
      final res = calculerRentabilite(
        productionAnnuelle: 5000,
        puissanceCrete: 4,
        coutInstallation: 6000,
        prixKwh: 0.20,
        tarifRachat: 0.04,
        tauxAutoconso: 0.5,
      );

      expect(res.gainAnnee1, closeTo(600.0, 1e-9));
      expect(res.gainsAnnuels.length, horizonAns);
      expect(res.cumuls.length, horizonAns);
      expect(res.cumuls.first, closeTo(600.0, 1e-9));
      expect(res.cumuls.last, closeTo(600.0 * horizonAns, 1e-9));
      expect(res.retourAns, closeTo(10.0, 1e-9));
    });

    test('calculerRentabilite retourne null si non amorti sur l horizon', () {
      final res = calculerRentabilite(
        productionAnnuelle: 1000,
        puissanceCrete: 3,
        coutInstallation: 10000,
        prixKwh: 0.10,
        tarifRachat: 0.01,
        tauxAutoconso: 0.5,
        horizon: 10,
      );

      expect(res.retourAns, isNull);
    });
  });
}
