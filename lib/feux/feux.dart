import 'package:climat_et_energie_solaire/feux/carte_feux.dart';
import 'package:climat_et_energie_solaire/feux/formulaire_feux.dart';
import 'package:climat_et_energie_solaire/provider/nasa_firms_provider.dart';
import 'package:climat_et_energie_solaire/provider/nominatum_provider.dart';
import 'package:climat_et_energie_solaire/sources_pied_de_page.dart';

import 'package:flutter/material.dart';

/// Détections de feux autour de la ville choisie, sur une période.
class Feux extends StatefulWidget {
  final Coordonnees coordonnees;
  final String ville;

  const Feux({super.key, required this.coordonnees, required this.ville});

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
    if (oldWidget.coordonnees.latitude != widget.coordonnees.latitude ||
        oldWidget.coordonnees.longitude != widget.coordonnees.longitude) {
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
        latitude: widget.coordonnees.latitude,
        longitude: widget.coordonnees.longitude,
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

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final bilan = _bilan;

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // En-tête : nom de la ville et badge du nombre de détections.
          Row(
            children: [
              Expanded(
                child: Text(
                  widget.ville,
                  style: theme.textTheme.headlineMedium,
                ),
              ),
              if (bilan != null)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: ShapeDecoration(
                    color: scheme.tertiaryContainer,
                    shape: const StadiumBorder(),
                  ),
                  child: Text(
                    '${bilan.nombre} détections',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Détections satellitaires dans un rayon de '
            '${_rayonKm.toStringAsFixed(0)} km sur la période choisie.',
            style: theme.textTheme.bodySmall,
          ),
          const SizedBox(height: 16),

          // Sur tablette/ordinateur : critères à gauche, carte des foyers à droite.
          LayoutBuilder(
            builder: (context, constraints) {
              final formulaire = FormulaireFeux(
                onRechercher: _rechercher,
                demanderCle: _demanderCle,
                chargement: _chargement,
              );
              final carte = CarteFeux(
                coordonnees: widget.coordonnees,
                bilan: bilan,
                rayonKm: _rayonKm,
              );

              if (constraints.maxWidth >= 700) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 5,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          formulaire,
                          if (_chargement) ...[
                            const SizedBox(height: 12),
                            LinearProgressIndicator(value: _avancement),
                          ],
                          if (_erreur != null) ...[
                            const SizedBox(height: 12),
                            Text(
                              'Erreur : $_erreur',
                              style: TextStyle(color: scheme.error),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(flex: 6, child: carte),
                  ],
                );
              }

              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  formulaire,
                  const SizedBox(height: 16),
                  if (_chargement) ...[
                    LinearProgressIndicator(value: _avancement),
                    const SizedBox(height: 12),
                  ],
                  if (_erreur != null) ...[
                    Text(
                      'Erreur : $_erreur',
                      style: TextStyle(color: scheme.error),
                    ),
                    const SizedBox(height: 12),
                  ],
                  carte,
                ],
              );
            },
          ),

          const SourcesPiedDePage(
            padding: EdgeInsets.symmetric(horizontal: 16),
            sources: [
              'Détections satellitaires de points chauds: NASA FIRMS (firms.modaps.eosdis.nasa.gov)',
              'Fonds de carte : © OpenStreetMap contributors, © CARTO',
              'Géocodage des lieux : © OpenStreetMap contributors (Nominatim)',
            ],
          ),
        ],
      ),
    );
  }
}
