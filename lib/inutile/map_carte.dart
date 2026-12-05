import 'package:climat_et_energie_solaire/inutile/map_search.dart';
import 'package:flutter/material.dart';

class MapCarte extends StatelessWidget {
  final List<double>? coordonnees;

  const MapCarte({
    super.key,
    required this.coordonnees,
  });

  @override
  Widget build(BuildContext context) {
    final coords = coordonnees;

    if (coords == null) {
      return const Center(
        child: Text('Recherchez une localisation'),
      );
    }

    // Pas de ValueKey : la carte reste en vie et se déplace via didUpdateWidget.
    return MapSearchScreen(coordonnees: coords);
  }
}