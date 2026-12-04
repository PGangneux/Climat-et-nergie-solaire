import 'package:climat_et_energie_solaire/map_search.dart';
import 'package:flutter/material.dart';

class Climat extends StatelessWidget {
  final List<double>? coordonnees;

  const Climat({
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