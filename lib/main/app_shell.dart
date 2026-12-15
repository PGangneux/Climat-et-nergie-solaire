import 'package:flutter/material.dart';

import 'package:climat_et_energie_solaire/barre_navigation.dart';
import 'package:climat_et_energie_solaire/main/contenu_sections.dart';
import 'package:climat_et_energie_solaire/recherche/invite_recherche.dart';
import 'package:climat_et_energie_solaire/provider/nominatum_provider.dart';
import 'package:climat_et_energie_solaire/recherche/barre_recherche.dart';
import 'package:climat_et_energie_solaire/recherche/dialogue_choix_lieu.dart';
import 'package:climat_et_energie_solaire/recherche/favoris_stockage.dart';
import 'package:climat_et_energie_solaire/recherche/tiroir_favoris.dart';

class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  final NominatumProvider _nominatum = NominatumProvider();
  final FavorisStockage _stockage = FavorisStockage();
  final TextEditingController _searchController = TextEditingController();

  Section sectionActive = Section.climat;

  // Favoris persistés localement et affichés dans la barre latérale.
  Set<String> _favoris = {};
  bool _chargementFavoris = true;

  // partagée par TOUTES les pages :
  // on géocode une fois par recherche.
  Coordonnees? coordonnees;
  String? ville;
  bool chargement = false;
  String? erreur;

  // Résultat de la page Solaire, réutilisé par la page Rendement.
  double? productionAnnuelle;
  double? puissanceCrete;


  Future<void> _chargerFavoris() async {
    final favoris = await _stockage.charger();
    if (!mounted) return;
    setState(() {
      _favoris = favoris;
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

    await _stockage.enregistrer(_favoris);
  }

  void _choisirFavori(String favori) {
    _searchController.text = favori;
    rechercher(favori);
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
      final choix = await choisirParmiLieux(context, query, lieux);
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

  void _choisirSection(Section section) {
    setState(() => sectionActive = section);
  }

  // Callback pour recevoir le résultat de la page Solaire.
  void _recevoirResultatSolaire(double? production, double? puissance) {
    // Après le build en cours : on ne modifie pas l'état pendant un build.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      setState(() {
        productionAnnuelle = production;
        puissanceCrete = puissance;
      });
    });
  }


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

  @override
  Widget build(BuildContext context) {
    final estGrandEcran = MediaQuery.sizeOf(context).width >= 720;
    final coords = coordonnees;
    final nomVille = ville;

    final contenuPrincipal = Column(
      children: [
        // Barre de recherche commune à toutes les pages.
        BarreRecherche(
          controller: _searchController,
          onSearch: rechercher,
          favoris: _favoris,
          onToggleFavori: _basculerFavori,
          chargementFavoris: _chargementFavoris,
          coordonneesInitiales: coordonnees,
        ),
        if (chargement) const CircularProgressIndicator(),
        if (erreur != null)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text(
              'Erreur : $erreur',
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ),
        // Contenu principal : invite de recherche ou contenu de la section active.
        Expanded(
          child: (coords == null || nomVille == null)
              ? InviteRecherche(section: sectionActive)
              : ContenuSections(
                  sectionActive: sectionActive,
                  coordonnees: coords,
                  ville: nomVille,
                  productionAnnuelle: productionAnnuelle,
                  puissanceCrete: puissanceCrete,
                  onResultatSolaire: _recevoirResultatSolaire,
                ),
        ),
      ],
    );

    return Scaffold(
      appBar: AppBar(title: Text(sectionActive.libelle)),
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
                  onSectionChoisie: _choisirSection,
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
              onSectionChoisie: _choisirSection,
            ),
    );
  }
}