import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

import 'package:climat_et_energie_solaire/barre_recherche.dart';
import 'package:climat_et_energie_solaire/climat.dart';
import 'package:climat_et_energie_solaire/provider/nominatum_provider.dart';
import 'package:climat_et_energie_solaire/temperatures_ville.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await dotenv.load(fileName: 'assets/env');
    debugPrint('DOTENV : initialisation réussie');
  } catch (e) {
    debugPrint('DOTENV : ERREUR : $e');
    dotenv.loadFromString(envString: '');
  }

  runApp(const ClimatApp());
}

class ClimatApp extends StatelessWidget {
  const ClimatApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Climat et énergie solaire',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.green),
        useMaterial3: true,
      ),
      home: const AppShell(),
    );
  }
}

class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  final NominatumProvider _nominatum = NominatumProvider();

  // Source de vérité unique : on géocode UNE fois par recherche,
  // puis on partage les coordonnées avec la carte et les températures.
  List<double>? coordonnees;
  String? ville;
  bool chargement = false;
  String? erreur;

  Future<void> rechercher(String localisation) async {
    final query = localisation.trim();
    if (query.isEmpty) return;

    setState(() {
      chargement = true;
      erreur = null;
    });

    try {
      final coords = await _nominatum.getCoordonnees(query);
      if (!mounted) return;
      setState(() {
        coordonnees = coords;
        ville = query;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => erreur = e.toString());
    } finally {
      if (mounted) setState(() => chargement = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final coords = coordonnees;
    final nomVille = ville;

    return Scaffold(
      appBar: AppBar(title: const Text('Climat et énergie solaire')),
      body: Column(
        children: [
          // Barre de recherche fixe en haut
          BarreRecherche(onSearch: rechercher),

          if (chargement) const LinearProgressIndicator(),

          // Zone de résultats défilante
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(8),
              children: [
                if (erreur != null)
                  Padding(
                    padding: const EdgeInsets.all(8),
                    child: Text(
                      'Erreur : $erreur',
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ),

                if (coords != null && nomVille != null)
                  TemperaturesVille(coordonnees: coords, ville: nomVille),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
