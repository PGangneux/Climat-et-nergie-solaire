import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:climat_et_energie_solaire/barre_navigation.dart';
import 'package:climat_et_energie_solaire/provider/nominatum_provider.dart';
import 'package:climat_et_energie_solaire/climat/climat.dart';
import 'package:climat_et_energie_solaire/feux/feux.dart';
import 'package:climat_et_energie_solaire/recherche/barre_recherche.dart';
import 'package:climat_et_energie_solaire/recherche/tiroir_favoris.dart';
import 'package:climat_et_energie_solaire/rendement/rendement.dart';
import 'package:climat_et_energie_solaire/solaire/solaire.dart';
import 'package:climat_et_energie_solaire/theme.dart';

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
      theme: EcoClimatTheme.themeData,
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
  final TextEditingController _searchController = TextEditingController();

  Section sectionActive = Section.climat;

  // Favoris persistés localement et affichés dans la barre latérale.
  Set<String> _favoris = {};
  bool _chargementFavoris = true;

  // Source de vérité unique, partagée par TOUTES les pages :
  // on géocode une fois par recherche.
  Coordonnees? coordonnees;
  String? ville;
  bool chargement = false;
  String? erreur;

  // Résultat de la page Solaire, réutilisé par la page Rendement.
  double? productionAnnuelle;
  double? puissanceCrete;

  @override
  void initState() {
    super.initState();
    _chargerFavoris();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _chargerFavoris() async {
    final prefs = await SharedPreferences.getInstance();
    final liste = prefs.getStringList('favoris');
    if (!mounted) return;
    setState(() {
      _favoris = {...?liste};
      _chargementFavoris = false;
    });
  }

  Future<void> _basculerFavori(String texte) async {
    final valeur = texte.trim();
    if (valeur.isEmpty) return;

    setState(() {
      if (!_favoris.remove(valeur)) {
        _favoris.add(valeur);
      }
    });

    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('favoris', _favoris.toList());
  }

  void _choisirFavori(String favori) {
    _searchController.text = favori;
    rechercher(favori);
  }

  Future<LieuNomine?> _choisirParmiLieux(
    String requete,
    List<LieuNomine> lieux,
  ) {
    return showDialog<LieuNomine>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Plusieurs lieux pour « $requete »'),
        content: SizedBox(
          width: 420,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 360),
            child: ListView.separated(
              shrinkWrap: true,
              itemCount: lieux.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (_, index) {
                final lieu = lieux[index];
                return ListTile(
                  leading: Icon(
                    Icons.place_outlined,
                    color: Theme.of(ctx).colorScheme.primary,
                  ),
                  title: Text(
                    lieu.nom,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  subtitle: Text(
                    '${lieu.coordonnees.latitude.toStringAsFixed(4)}, '
                    '${lieu.coordonnees.longitude.toStringAsFixed(4)}',
                  ),
                  onTap: () => Navigator.of(ctx).pop(lieu),
                );
              },
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Annuler'),
          ),
        ],
      ),
    );
  }

  Future<void> rechercher(String localisation) async {
    final query = localisation.trim();
    if (query.isEmpty) return;

    setState(() {
      chargement = true;
      erreur = null;
    });

    try {
      final lieux = await _nominatum.rechercherLieux(query);
      if (!mounted) return;

      if (lieux.length == 1) {
        setState(() {
          coordonnees = lieux.first.coordonnees;
          ville = query;
          chargement = false;
        });
        return;
      }

      setState(() => chargement = false);
      final choix = await _choisirParmiLieux(query, lieux);
      if (!mounted || choix == null) return;

      _searchController.text = choix.nomCourt;
      setState(() {
        coordonnees = choix.coordonnees;
        ville = choix.nomCourt;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        erreur = e.toString();
        chargement = false;
      });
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

  Widget _inviteRecherche() {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  sectionActive.icone,
                  size: 40,
                  color: scheme.primary,
                ),
                const SizedBox(height: 12),
                Text(
                  'Choisissez un lieu pour commencer',
                  style: theme.textTheme.titleMedium,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  'Entrez une ville, une région ou un pays dans la barre '
                  'de recherche, utilisez votre position ou choisissez un '
                  'point sur la carte.',
                  style: theme.textTheme.bodySmall,
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final estGrandEcran = MediaQuery.sizeOf(context).width >= 720;

    final contenuPrincipal = Column(
      children: [
        // Barre de recherche commune à toutes les pages.
        // Elle est hors de l'IndexedStack : elle ne change jamais
        // quand on navigue, et son texte est conservé.
        BarreRecherche(
          controller: _searchController,
          onSearch: rechercher,
          favoris: _favoris,
          onToggleFavori: _basculerFavori,
          chargementFavoris: _chargementFavoris,
          coordonneesInitiales: coordonnees,
        ),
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
          child: (coordonnees == null || ville == null)
              ? _inviteRecherche()
              : IndexedStack(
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
    );

    return Scaffold(
      appBar: AppBar(title: Text(sectionActive.libelle)),
      // Barre latérale des favoris : ajoute automatiquement le menu hamburger dans l'AppBar.
      drawer: TiroirFavoris(
        favoris: _favoris,
        onChoisir: _choisirFavori,
        onSupprimer: _basculerFavori,
      ),
      body: estGrandEcran
          ? Row(
              children: [
                RailNavigation(
                  sectionActive: sectionActive,
                  onSectionChoisie: (s) => setState(() => sectionActive = s),
                ),
                const VerticalDivider(width: 1),
                Expanded(
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 980),
                      child: contenuPrincipal,
                    ),
                  ),
                ),
              ],
            )
          : contenuPrincipal,
      bottomNavigationBar: estGrandEcran
          ? null
          : BarreNavigation(
              sectionActive: sectionActive,
              onSectionChoisie: (s) => setState(() => sectionActive = s),
            ),
    );
  }
}