import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

import 'package:climat_et_energie_solaire/barre_navigation.dart';
import 'package:climat_et_energie_solaire/barre_recherche.dart';
import 'package:climat_et_energie_solaire/inutile/map_carte.dart';
import 'package:climat_et_energie_solaire/provider/nominatum_provider.dart';
import 'package:climat_et_energie_solaire/climat/climat.dart';
import 'package:climat_et_energie_solaire/feux/feux.dart';
import 'package:climat_et_energie_solaire/rendement/rendement.dart';
import 'package:climat_et_energie_solaire/solaire/solaire.dart';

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

  Section sectionActive = Section.climat;

  // Source de vérité unique, partagée par TOUTES les pages :
  // on géocode une fois par recherche.
  List<double>? coordonnees;
  String? ville;
  bool chargement = false;
  String? erreur;

  // Résultat de la page Solaire, réutilisé par la page Rendement.
  double? productionAnnuelle;
  double? puissanceCrete;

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

  Widget _pageClimat() {
    final coords = coordonnees;
    final nomVille = ville;

    // ListView : la page défile verticalement (carte, graphique, cartes).
    return ListView(
      children: [
        if (coords != null && nomVille != null)
          Climat(coordonnees: coords, ville: nomVille),
        const SizedBox(height: 16),
      ],
    );
  }

  Widget _pageSolaire() {
    final coords = coordonnees;
    final nomVille = ville;

    // ListView : la page défile verticalement (carte, graphique, cartes).
    return ListView(
      children: [
        if (coords != null && nomVille != null)
          Solaire(
            coordonnees: coords,
            ville: nomVille,
            // Après le build en cours : on ne modifie pas l'état pendant un build.
            onResultat: (prod, pc) => WidgetsBinding.instance.addPostFrameCallback((_) {
              if (!mounted) return;
              setState(() {
                productionAnnuelle = prod;
                puissanceCrete = pc;
              });
            }),
          ),
        const SizedBox(height: 16),
      ],
    );
  }

  Widget _pageRendement() {
    return ListView(
      children: [
        Rendement(
          productionAnnuelle: productionAnnuelle,
          puissanceCrete: puissanceCrete,
          ville: ville ?? '',
        ),
      ],
    );
  }

  Widget _pageFeux() {
    final coords = coordonnees;
    final nomVille = ville;

    // ListView : la page défile verticalement (carte, graphique, cartes).
    return ListView(
      children: [
        if (coords != null && nomVille != null)
          Feux(coordonnees: coords, ville: nomVille),
        const SizedBox(height: 16),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(sectionActive.libelle)),
      body: Column(
        children: [
          // Barre de recherche commune à toutes les pages.
          // Elle est hors de l'IndexedStack : elle ne change jamais
          // quand on navigue, et son texte / ses favoris sont conservés.
          BarreRecherche(onSearch: rechercher),
          if (chargement) const LinearProgressIndicator(),
          if (erreur != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text(
                'Erreur : $erreur',
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
          Expanded(
            child: IndexedStack(
              index: sectionActive.index,
              children: [
                _pageClimat(), // Section.climat
                _pageSolaire(),
                // Ces pages pourront lire `coordonnees` et `ville` d'ici.
                _pageRendement(),
                _pageFeux(),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: BarreNavigation(
        sectionActive: sectionActive,
        onSectionChoisie: (s) => setState(() => sectionActive = s),
      ),
    );
  }
}