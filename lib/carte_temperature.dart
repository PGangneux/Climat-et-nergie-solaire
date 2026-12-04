import 'package:flutter/material.dart';

/// Simple affichage : les données sont déjà chargées par TemperaturesVille,
/// donc plus aucun appel réseau ici.
class CarteTemperature extends StatelessWidget {
  final String ville;
  final int annee;
  final double temperature;

  const CarteTemperature({
    super.key,
    required this.ville,
    required this.annee,
    required this.temperature,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        title: Text(ville, overflow: TextOverflow.ellipsis),
        subtitle: Text('${temperature.toStringAsFixed(1)} °C ($annee)'),
        leading: const Icon(
          Icons.thermostat,
          color: Colors.orange,
        ),
      ),
    );
  }
}