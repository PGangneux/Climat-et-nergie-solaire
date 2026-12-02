
import 'package:climat_et_energie_solaire/provider/nasa_power_provider.dart';
import 'package:flutter/material.dart';

class CarteTemperature extends StatelessWidget {
  final List<double> coordonnees;
  final String ville;
  final int annee;

  const CarteTemperature({
    super.key,
    required this.coordonnees,
    required this.ville,
    required this.annee,
  });

  Future<double> chargerTemperature() async {
    return NasaPowerProvider().getTemperatureMoyenne(
      latitude: coordonnees[0],
      longitude: coordonnees[1],
      annee: annee,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      child: FutureBuilder<double>(
        future: chargerTemperature(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const ListTile(
              title: Text('Chargement...'),
              leading: CircularProgressIndicator(),
            );
          }

          if (snapshot.hasError) {
            return ListTile(
              title: Text(ville),
              subtitle: Text('Erreur : ${snapshot.error}'),
            );
          }

          if (!snapshot.hasData) {
            return const ListTile(
              title: Text('Aucune température disponible'),
            );
          }

          final temperature = snapshot.data!;

          return ListTile(
            title: Text(ville),
            subtitle: Text(
              '${temperature.toStringAsFixed(1)} °C ($annee)',
            ),
            leading: const Icon(
              Icons.thermostat,
              color: Colors.orange,
            ),
          );
        },
      ),
    );
  }
}
