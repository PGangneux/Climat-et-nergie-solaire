import 'package:climat_et_energie_solaire/feux/carte_feux.dart';
import 'package:climat_et_energie_solaire/feux/formulaire_feux.dart';
import 'package:climat_et_energie_solaire/provider/nasa_firms_provider.dart';

import 'package:flutter/material.dart';

/// Détections de feux autour de la ville choisie, sur une période.
class Feux extends StatefulWidget {
  final List<double> coordonnees; // [latitude, longitude]
  final String ville;

  const Feux({
    super.key,
    required this.coordonnees,
    required this.ville,
  });

  @override
  State<Feux> createState() => _FeuxState();
}

class _FeuxState extends State<Feux> {
  // Vrai si aucune clé n'a été passée avec --dart-define.
  final bool _demanderCle = FirmsProvider().cle.isEmpty;

  BilanFeux? _bilan;
  double _rayonKm = 50; // rayon de la dernière recherche
  bool _chargement = false;
  double? _avancement; // de 0 à 1
  String? _erreur;

  // Numéro de la dernière recherche : permet d'ignorer une réponse périmée.
  int _requete = 0;

  @override
  void didUpdateWidget(Feux oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Nouvelle ville : les anciens résultats ne sont plus valables.
    if (oldWidget.coordonnees[0] != widget.coordonnees[0] ||
        oldWidget.coordonnees[1] != widget.coordonnees[1]) {
      _requete++;
      _bilan = null;
      _erreur = null;
      _chargement = false;
    }
  }

  Future<void> _rechercher(
    DateTime debut,
    DateTime fin,
    double rayonKm,
    String? mapKey,
  ) async {
    final requete = ++_requete;

    setState(() {
      _rayonKm = rayonKm;
      _bilan = null;
      _erreur = null;
      _chargement = true;
      _avancement = null;
    });

    try {
      final bilan = await FirmsProvider(mapKey: mapKey).rechercher(
        latitude: widget.coordonnees[0],
        longitude: widget.coordonnees[1],
        debut: debut,
        fin: fin,
        rayonKm: rayonKm,
        progression: (fait, total) {
          if (!mounted || requete != _requete) return;
          setState(() => _avancement = fait / total);
        },
      );
      if (!mounted || requete != _requete) return;
      setState(() {
        _bilan = bilan;
        _chargement = false;
      });
    } catch (e) {
      if (!mounted || requete != _requete) return;
      setState(() {
        _erreur = e.toString();
        _chargement = false;
      });
    }
  }

  static String _date(DateTime d) => '${d.day.toString().padLeft(2, '0')}/'
      '${d.month.toString().padLeft(2, '0')}/${d.year}';

  Widget _resultats(BilanFeux bilan) {
    final jour = bilan.jourLePlusActif;
    final fort = bilan.plusIntense;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          '${bilan.nombre} détections autour de ${widget.ville}',
          style: Theme.of(context).textTheme.titleMedium,
          textAlign: TextAlign.center,
        ),
        if (jour != null)
          Text('Jour le plus actif : ${_date(jour.key)} (${jour.value})'),
        if (fort != null)
          Text(
            'Détection la plus intense : ${fort.frp.toStringAsFixed(1)} MW '
            'le ${_date(fort.dateUtc)}',
            textAlign: TextAlign.center,
          ),
        if (bilan.joursNonCouverts.isNotEmpty)
          Text(
            'Total partiel : ${bilan.joursNonCouverts.length} jour(s) '
            'sans données.',
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        const SizedBox(height: 8),
        Text(
          'Une détection est un pixel chaud, pas un incendie : un même feu '
          'peut en produire des dizaines. Dates en UTC.',
          style: Theme.of(context).textTheme.bodySmall,
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final bilan = _bilan;

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          FormulaireFeux(
            onRechercher: _rechercher,
            demanderCle: _demanderCle,
            chargement: _chargement,
          ),
          const SizedBox(height: 16),
          if (_chargement) LinearProgressIndicator(value: _avancement),
          if (_erreur != null)
            Text(
              'Erreur : $_erreur',
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          if (bilan != null) _resultats(bilan),
          const SizedBox(height: 16),
          CarteFeux(
            coordonnees: widget.coordonnees,
            detections: bilan?.detections ?? const [],
            rayonKm: _rayonKm,
          ),
        ],
      ),
    );
  }
}