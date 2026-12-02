import 'package:climat_et_energie_solaire/carte_temperature.dart';
import 'package:flutter/material.dart';
import 'package:climat_et_energie_solaire/provider/nominatum_provider.dart';


class TemperaturesVille extends StatelessWidget {
  final String ville;

  const TemperaturesVille({
    super.key,
    required this.ville,
  });

  @override
  Widget build(BuildContext context) {
    final int anneeActuelle = DateTime.now().year;

    return FutureBuilder<List<double>>(
      future: NominatumProvider().getCoordonnees(ville),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(),
          );
        }

        if (snapshot.hasError) {
          return Center(
            child: Text('Erreur : ${snapshot.error}'),
          );
        }

        if (!snapshot.hasData) {
          return const Center(
            child: Text('Aucune coordonnée trouvée'),
          );
        }

        final List<double> coordonnees = snapshot.data!;
        final int nombreAnnees = anneeActuelle - 1981 + 1;

        return SizedBox(
          height: 400,
          child: GridView.builder(
            scrollDirection: Axis.horizontal,
            gridDelegate:
                const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 0.8,
            ),
            itemCount: nombreAnnees,
            itemBuilder: (context, index) {
              final annee = 1981 + index;

              return CarteTemperature(
                coordonnees: coordonnees,
                ville: ville,
                annee: annee,
              );
            },
          ),
        );
      },
    );
  }
}
