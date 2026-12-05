import 'package:climat_et_energie_solaire/climat/carte_temperature.dart';
import 'package:climat_et_energie_solaire/provider/nasa_power_provider.dart';
import 'package:climat_et_energie_solaire/climat/graphe_temperature.dart';

import 'package:flutter/material.dart';

/// Affiche la température moyenne par année (1981 -> année courante)
/// avec UN SEUL appel NASA, mémorisé dans le state.
class Climat extends StatefulWidget {
  final List<double> coordonnees; // [latitude, longitude]
  final String ville;

  const Climat({
    super.key,
    required this.coordonnees,
    required this.ville,
  });

  @override
  State<Climat> createState() => _ClimatState();
}

class _ClimatState extends State<Climat> {
  static const int _premiereAnnee = 1981;

  late Future<Map<int, double>> _futureTemperatures;

  Future<Map<int, double>> _charger() {
    return NasaPowerProvider().getTemperaturesAnnuelles(
      latitude: widget.coordonnees[0],
      longitude: widget.coordonnees[1],
      anneeDebut: _premiereAnnee,
      anneeFin: DateTime.now().year - 1,
    );
  }

  @override
  void initState() {
    super.initState();
    _futureTemperatures = _charger();
  }

  @override
  void didUpdateWidget(covariant Climat oldWidget) {
    super.didUpdateWidget(oldWidget);
    final a = oldWidget.coordonnees;
    final b = widget.coordonnees;
    if (a[0] != b[0] || a[1] != b[1]) {
      setState(() {
        _futureTemperatures = _charger();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Map<int, double>>(
      future: _futureTemperatures,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          return Center(child: Text('Erreur : ${snapshot.error}'));
        }

        final temperatures = snapshot.data;
        if (temperatures == null || temperatures.isEmpty) {
          return const Center(child: Text('Aucune température disponible'));
        }

        final annees = temperatures.keys.toList()..sort();

        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Graphique général
            SizedBox(height: 250, child: GrapheTemperature(temperatures: temperatures, annees: annees)),

            const SizedBox(height: 20),

            // Grille de cartes : 2 lignes, défilement horizontal
            SizedBox(
              height: 320,
              child: GridView.builder(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.all(8),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  mainAxisSpacing: 8,
                  crossAxisSpacing: 8,
                  childAspectRatio: 0.65,
                ),
                itemCount: annees.length,
                itemBuilder: (context, index) {
                  final annee = annees[index];

                  return CarteTemperature(
                    ville: widget.ville,
                    annee: annee,
                    temperature: temperatures[annee]!,
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }
}
