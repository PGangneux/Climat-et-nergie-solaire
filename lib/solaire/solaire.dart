import 'package:climat_et_energie_solaire/provider/nasa_power_provider.dart';
import 'package:climat_et_energie_solaire/solaire/calcul_production.dart';
import 'package:climat_et_energie_solaire/solaire/formulaire_solaire.dart';
import 'package:climat_et_energie_solaire/solaire/graphe_solaire.dart';

import 'package:flutter/material.dart';

/// Estime la production photovoltaïque mensuelle pour la ville choisie.
class Solaire extends StatefulWidget {
  final List<double> coordonnees; // [latitude, longitude]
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
  static const List<String> _nomsMois = [
    'Janvier', 'Février', 'Mars', 'Avril', 'Mai', 'Juin',
    'Juillet', 'Août', 'Septembre', 'Octobre', 'Novembre', 'Décembre',
  ];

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
        oldWidget.coordonnees[0] != widget.coordonnees[0] ||
            oldWidget.coordonnees[1] != widget.coordonnees[1];

    // Nouvelle ville : on recalcule avec les mêmes valeurs du formulaire.
    if (villeChangee && (_surface != null || _puissance != null)) {
      _calculer(_surface, _puissance);
    }
  }

  Future<void> _calculer(double? surface, double? puissance) async {
    final requete = ++_requete;
    final taille = dimensionner(surface: surface, puissanceCrete: puissance);
    widget.onResultat?.call(null, null);

    setState(() {
      _surface = surface;
      _puissance = puissance;
      _production = {};
      _chargement = true;
      _erreur = null;
    });

    try {
      final ensoleillement = await NasaPowerProvider().getEnsoleillementMensuel(
        latitude: widget.coordonnees[0],
        longitude: widget.coordonnees[1],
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
        _production.values.fold(0.0, (a, b) => a! + b),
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

  /// Rappelle la taille retenue et signale la valeur estimée.
  String _resumeInstallation() {
    final t = dimensionner(surface: _surface, puissanceCrete: _puissance);
    final surface = '${t.surface.toStringAsFixed(1)} m²'
        '${_surface == null ? ' (estimée)' : ''}';
    final puissance = '${t.puissanceCrete.toStringAsFixed(2)} kWc'
        '${_puissance == null ? ' (estimée)' : ''}';
    final rendement = rendementModule(
      puissanceCrete: t.puissanceCrete,
      surface: t.surface,
    );
    return '$surface - $puissance\n'
        'Rendement module : ${(rendement * 100).toStringAsFixed(1)} % '
        '- PR : ${ratioPerformanceDefaut.toStringAsFixed(2)}';
  }

  @override
  Widget build(BuildContext context) {
    final annuelle = _production.values.fold(0.0, (a, b) => a + b);

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          FormulaireSolaire(onCalculer: _calculer, chargement: _chargement),
          const SizedBox(height: 16),
          if (_chargement) const LinearProgressIndicator(),
          if (_erreur != null)
            Text(
              'Erreur : $_erreur',
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          if (_production.isNotEmpty) ...[
            Text('Production annuelle estimée à ${widget.ville} :'),
            Text(
              '${annuelle.toStringAsFixed(0)} kWh',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            Text(_resumeInstallation(), textAlign: TextAlign.center),
            const SizedBox(height: 8),
          ],
          GrapheSolaire(production: _production),
        ],
      ),
    );
  }
}