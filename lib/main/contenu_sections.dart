import 'package:flutter/material.dart';

import 'package:climat_et_energie_solaire/barre_navigation.dart';
import 'package:climat_et_energie_solaire/climat/climat.dart';
import 'package:climat_et_energie_solaire/feux/feux.dart';
import 'package:climat_et_energie_solaire/provider/nominatum_provider.dart';
import 'package:climat_et_energie_solaire/rendement/rendement.dart';
import 'package:climat_et_energie_solaire/solaire/solaire.dart';

/// Les quatre pages de l'application, une seule visible à la fois.
class ContenuSections extends StatelessWidget {
  const ContenuSections({
    super.key,
    required this.sectionActive,
    required this.coordonnees,
    required this.ville,
    required this.productionAnnuelle,
    required this.puissanceCrete,
    required this.onResultatSolaire,
  });

  final Section sectionActive;
  final Coordonnees coordonnees;
  final String ville;
  final double? productionAnnuelle;
  final double? puissanceCrete;
  final void Function(double? production, double? puissance) onResultatSolaire;

  // ListView : chaque page défile verticalement.
  Widget _page(Widget contenu) {
    return ListView(
      children: [contenu, const SizedBox(height: 16)],
    );
  }

  @override
  Widget build(BuildContext context) {
    return IndexedStack(
      index: sectionActive.index,
      // Même ordre que dans l'enum Section.
      children: [
        _page(Climat(coordonnees: coordonnees, ville: ville)),
        _page(
          Solaire(
            coordonnees: coordonnees,
            ville: ville,
            onResultat: onResultatSolaire,
          ),
        ),
        ListView(
          children: [
            Rendement(
              productionAnnuelle: productionAnnuelle,
              puissanceCrete: puissanceCrete,
              ville: ville,
            ),
          ],
        ),
        _page(Feux(coordonnees: coordonnees, ville: ville)),
      ],
    );
  }
}