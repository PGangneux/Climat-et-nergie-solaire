import 'package:climat_et_energie_solaire/climat/calcul_climat.dart';
import 'package:climat_et_energie_solaire/climat/carte_temperature.dart';
import 'package:climat_et_energie_solaire/provider/nasa_power_provider.dart';
import 'package:climat_et_energie_solaire/provider/nominatum_provider.dart';
import 'package:climat_et_energie_solaire/climat/graphe_temperature.dart';
import 'package:climat_et_energie_solaire/sources_pied_de_page.dart';

import 'package:flutter/material.dart';

/// Affiche la température moyenne par année (1981 -> année courante)
/// avec UN SEUL appel NASA, mémorisé dans le state.
class Climat extends StatefulWidget {
  final Coordonnees coordonnees;
  final String ville;

  const Climat({super.key, required this.coordonnees, required this.ville});

  @override
  State<Climat> createState() => _ClimatState();
}

class _ClimatState extends State<Climat> {
  static const int _premiereAnnee = 1981;

  late Future<Map<int, double>> _futureTemperatures;
  bool _afficherGraphique = false;

  void _notifierCache() {
    // Affiche un message après le rendu du widget, sinon le SnackBar ne s'affiche pas.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Données climatiques chargées depuis le cache'),
            duration: Duration(milliseconds: 1500),
          ),
        );
    });
  }

  Future<Map<int, double>> _charger() {
    return NasaPowerProvider().getTemperaturesAnnuelles(
      latitude: widget.coordonnees.latitude,
      longitude: widget.coordonnees.longitude,
      anneeDebut: _premiereAnnee,
      anneeFin: DateTime.now().year - 1,
      onCacheUtilise: _notifierCache,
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
    // Nouvelle ville : on recharge les températures.
    if (oldWidget.coordonnees != widget.coordonnees) {
      setState(() {
        _futureTemperatures = _charger();
      });
    }
  }

  Widget _texteDeCombien(Map<int, double> temperatures, List<int> annees) {
    final res = calculerEcartPeriodes(
      temperatures: temperatures,
      annees: annees,
    );
    if (res == null) return const SizedBox.shrink();

    final ecart = res.ecart;
    final signe = ecart >= 0 ? '+' : '';
    final verbe = ecart >= 0 ? 'augmenté' : 'diminué';

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'De combien ? ($signe${ecart.toStringAsFixed(1)} °C)',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Text(
              'À ${widget.ville}, la température moyenne a $verbe de '
              '${ecart >= 0 ? '${ecart.toStringAsFixed(1)}' : ecart.abs().toStringAsFixed(1)} °C '
              'entre ${res.anneeDebutMin}–${res.anneeDebutMax} '
              '(${res.moyenneDebut.toStringAsFixed(1)} °C) et '
              '${res.anneeFinMin}–${res.anneeFinMax} '
              '(${res.moyenneFin.toStringAsFixed(1)} °C).',
            ),
            const SizedBox(height: 8),
            Text(
              "Mesure retenue : l'écart entre la moyenne des ${res.taillePeriode} premières "
              'années et celle des ${res.taillePeriode} dernières années complètes, qui '
              "neutralise les variations d'une année isolée.",
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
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
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: SegmentedButton<bool>(
                segments: const [
                  ButtonSegment(
                    value: false,
                    label: Text('Cartes'),
                    icon: Icon(Icons.grid_view),
                  ),
                  ButtonSegment(
                    value: true,
                    label: Text('Graphique'),
                    icon: Icon(Icons.show_chart),
                  ),
                ],
                selected: {_afficherGraphique},
                onSelectionChanged: (selection) {
                  setState(() => _afficherGraphique = selection.first);
                },
              ),
            ),

            const SizedBox(height: 16),

            if (_afficherGraphique)
              SizedBox(
                height: 250,
                child: GrapheTemperature(
                  temperatures: temperatures,
                  annees: annees,
                ),
              )
            else
              // Grille de cartes à défilement horizontal (gauche à droite), adaptée à la largeur.
              LayoutBuilder(
                builder: (context, constraints) {
                  final largeur = constraints.maxWidth;
                  final lignes = largeur >= 720 ? 3 : 2;
                  final hauteur = largeur >= 720 ? 310.0 : 210.0;
                  final largeurCarte = largeur >= 720 ? 195.0 : 175.0;

                  return SizedBox(
                    height: hauteur,
                    child: GridView.builder(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.all(8),
                      // Grille avec un nombre fixe de lignes, et largeur fixe pour chaque carte.
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: lignes,
                        mainAxisSpacing: 8,
                        crossAxisSpacing: 8,
                        mainAxisExtent: largeurCarte,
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
                  );
                },
              ),

            const SizedBox(height: 16),

            _texteDeCombien(temperatures, annees),

            const SizedBox(height: 16),

            const SourcesPiedDePage(
              padding: EdgeInsets.symmetric(horizontal: 16),
              sources: [
                'Températures moyennes annuelles (T2M, depuis 1981) : NASA POWER (power.larc.nasa.gov)',
                'Géocodage des lieux : © OpenStreetMap contributors (Nominatim)',
              ],
            ),
          ],
        );
      },
    );
  }
}
