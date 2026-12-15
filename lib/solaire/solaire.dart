import 'package:climat_et_energie_solaire/provider/nasa_power_provider.dart';
import 'package:climat_et_energie_solaire/provider/nominatum_provider.dart';
import 'package:climat_et_energie_solaire/solaire/calcul_production.dart';
import 'package:climat_et_energie_solaire/solaire/formulaire_solaire.dart';
import 'package:climat_et_energie_solaire/solaire/graphe_solaire.dart';
import 'package:climat_et_energie_solaire/sources_pied_de_page.dart';

import 'package:flutter/material.dart';

/// Estime la production photovoltaïque mensuelle pour la ville choisie.
class Solaire extends StatefulWidget {
  final Coordonnees coordonnees;
  final String ville;

  /// Appelé avec (production annuelle en kWh, puissance crête en kWc),
  /// ou (null, null) quand le résultat n'est plus valable.
  final void Function(double? production, double? puissanceCrete)? onResultat;

  const Solaire({
    super.key,
    required this.coordonnees,
    required this.ville,
    this.onResultat,
  });

  @override
  State<Solaire> createState() => _SolaireState();
}

class _SolaireState extends State<Solaire> {
  Map<int, double> _production = {};
  double? _surface;
  double? _puissance;
  bool _chargement = false;
  String? _erreur;

  // Numéro du dernier calcul : permet d'ignorer une réponse périmée.
  int _requete = 0;

  @override
  void didUpdateWidget(Solaire oldWidget) {
    super.didUpdateWidget(oldWidget);
    final villeChangee =
        oldWidget.coordonnees.latitude != widget.coordonnees.latitude ||
        oldWidget.coordonnees.longitude != widget.coordonnees.longitude;

    // Nouvelle ville : on recalcule avec les mêmes valeurs du formulaire.
    if (villeChangee && (_surface != null || _puissance != null)) {
      _calculer(_surface, _puissance);
    }
  }

  void _notifierCache() {
    if (!mounted) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text("Données d'ensoleillement chargées depuis le cache"),
            duration: Duration(milliseconds: 1500),
          ),
        );
    });
  }

  Future<void> _calculer(double? surface, double? puissance) async {
    final requete = ++_requete;
    final taille = dimensionner(surface: surface, puissanceCrete: puissance);
    widget.onResultat?.call(null, null); // résultat non encore disponible

    setState(() {
      _surface = surface;
      _puissance = puissance;
      _production = {};
      _chargement = true;
      _erreur = null;
    });

    try {
      final ensoleillement = await NasaPowerProvider().getEnsoleillementMensuel(
        latitude: widget.coordonnees.latitude,
        longitude: widget.coordonnees.longitude,
        onCacheUtilise: _notifierCache,
      );
      if (!mounted || requete != _requete) return;
      setState(() {
        _production = calculerProductionMensuelle(
          ensoleillement: ensoleillement,
          puissanceCrete: taille.puissanceCrete,
        );
        _chargement = false;
      });
      widget.onResultat?.call(
        _production.values.fold(0.0, (a, b) => a! + b), // production annuelle en kWh
        taille.puissanceCrete,
      );
    } catch (e) {
      if (!mounted || requete != _requete) return;
      setState(() {
        _erreur = e.toString();
        _chargement = false;
      });
    }
  }

  /// Rappelle la taille retenue et le rendement énergétique moyen
  /// annuelle: double kWh/kWc·an, pour l'affichage du résumé.
  String _resumeInstallation(double annuelle) {
    final t = dimensionner(surface: _surface, puissanceCrete: _puissance);
    final rendement = (annuelle / t.puissanceCrete).toStringAsFixed(0);
    return 'Estimation à ${widget.ville} pour une puissance crête de '
        '${t.puissanceCrete.toStringAsFixed(1)} kWc '
        '(${t.surface.toStringAsFixed(1)} m²), basée sur un rendement énergétique moyen '
        'de $rendement kWh/kWc·an.';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final annuelle = _production.values.fold(0.0, (a, b) => a + b);

    // Rendement énergétique moyen affiché en sous-titre dès qu'un calcul est disponible.
    final rendementTexte = _production.isNotEmpty
        ? 'Rendement énergétique moyen : '
              '${(annuelle / dimensionner(surface: _surface, puissanceCrete: _puissance).puissanceCrete).toStringAsFixed(0)} kWh/kWc·an'
        : 'Estimation du potentiel photovoltaïque';

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // En-tête de la ville.
          Text(widget.ville, style: theme.textTheme.headlineMedium),
          const SizedBox(height: 4),
          Text(rendementTexte, style: theme.textTheme.bodySmall),
          const SizedBox(height: 16),

          // Sur tablette/ordinateur : saisie + résumé à gauche, graphique à droite.
          LayoutBuilder(
            builder: (context, constraints) {
              final carteFormulaire = FormulaireSolaire(
                onCalculer: _calculer,
                chargement: _chargement,
              );
              final carteResultat = _production.isEmpty
                  ? null
                  : Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Row(
                                  children: [
                                    Icon(
                                      Icons.wb_sunny_outlined,
                                      size: 20,
                                      color: scheme.primary,
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      'Production annuelle',
                                      style: theme.textTheme.titleMedium,
                                    ),
                                  ],
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 4,
                                  ),
                                  decoration: ShapeDecoration(
                                    color: scheme.secondaryContainer,
                                    shape: const StadiumBorder(),
                                  ),
                                  child: Text(
                                    '~${(annuelle / 12).toStringAsFixed(0)} kWh/mois',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: scheme.onSecondaryContainer,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Text(
                              '${annuelle.toStringAsFixed(0)} kWh / an',
                              style: TextStyle(
                                fontSize: 28,
                                fontWeight: FontWeight.w700,
                                color: scheme.primary,
                                letterSpacing: -0.5,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              _resumeInstallation(annuelle),
                              style: theme.textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                    );
              final graphe = GrapheSolaire(production: _production);

              if (constraints.maxWidth >= 700) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 5,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          carteFormulaire,
                          if (_chargement) ...[
                            const SizedBox(height: 12),
                            const Center(child: CircularProgressIndicator()),
                          ],
                          if (_erreur != null) ...[
                            const SizedBox(height: 12),
                            Text(
                              'Erreur : $_erreur',
                              style: TextStyle(color: scheme.error),
                            ),
                          ],
                          if (carteResultat != null) ...[
                            const SizedBox(height: 16),
                            carteResultat,
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(flex: 6, child: graphe),
                  ],
                );
              }

              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  carteFormulaire,
                  const SizedBox(height: 16),
                  if (_chargement) const Center(child: CircularProgressIndicator()),
                  if (_erreur != null)
                    Text(
                      'Erreur : $_erreur',
                      style: TextStyle(color: scheme.error),
                    ),
                  if (carteResultat != null) ...[
                    carteResultat,
                    const SizedBox(height: 16),
                  ],
                  graphe,
                ],
              );
            },
          ),

          const SourcesPiedDePage(
            sources: [
              'Ensoleillement mensuel : NASA POWER (power.larc.nasa.gov)',
              'Paramètres par défaut (ratio de performance 0,75 ; rendement module 20 %) : photovoltaique.info',
              'Géocodage des lieux : © OpenStreetMap contributors (Nominatim)',
            ],
          ),
        ],
      ),
    );
  }
}
