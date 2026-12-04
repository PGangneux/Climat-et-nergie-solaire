import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:geolocator/geolocator.dart';

class BarreRecherche extends StatefulWidget {
  final Function(String) onSearch;

  const BarreRecherche({super.key, required this.onSearch});

  @override
  State<BarreRecherche> createState() => _BarreRechercheState();
}

class _BarreRechercheState extends State<BarreRecherche> {
  final TextEditingController textController = TextEditingController();
  Set<String> favoris = {};
  bool chargement = true;
  bool localisationEnCours = false;

  void _afficherMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  void submitSearch() {
    final query = textController.text.trim();

    if (query.isNotEmpty) {
      widget.onSearch(query);
    }
  }

  Future<void> _utiliserMaPosition() async {
    if (localisationEnCours) return;
    setState(() => localisationEnCours = true);

    try {
      final serviceActif = await Geolocator.isLocationServiceEnabled();
      if (!mounted) return;
      if (!serviceActif) {
        _afficherMessage('Activer le service de localisation');
        return;
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (!mounted) return;

      if (permission == LocationPermission.denied) {
        _afficherMessage('Permission de localisation refusée');
        return;
      }
      if (permission == LocationPermission.deniedForever) {
        _afficherMessage('Permission de localisation bloquée');
        return;
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 30),
        ),
      );

      if (!mounted) return;

      textController.text =
          '${position.latitude.toStringAsFixed(5)}, '
          '${position.longitude.toStringAsFixed(5)}';
      submitSearch();
    } catch (e) {
      if (mounted) {
        _afficherMessage("Erreur lors de l'obtention de la localisation: $e");
        debugPrint("Erreur localisation: $e");
      }
    } finally {
      if (mounted) {
        setState(() => localisationEnCours = false);
      }
    }
  }

  Future<void> _chargerFavoris() async {
    final prefs = await SharedPreferences.getInstance();
    final liste = prefs.getStringList("favoris");

    // Le widget a pu être détruit pendant le chargement
    if (!mounted) return;

    setState(() {
      favoris = {...?liste};
      chargement = false;
    });
  }

  Future<void> _sauvegarderFavoris() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList("favoris", favoris.toList());
  }

  // Ajoute le favori s'il est absent, le retire sinon
  Future<void> _basculerFavori(String texte) async {
    final valeur = texte.trim();
    if (valeur.isEmpty) return;

    setState(() {
      if (!favoris.remove(valeur)) {
        favoris.add(valeur);
      }
    });

    await _sauvegarderFavoris();
  }

  void _choisirFavori(String favori) {
    textController.text = favori;
    submitSearch();
  }

  @override
  void initState() {
    super.initState();
    _chargerFavoris();
  }

  @override
  void dispose() {
    textController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Barre de recherche
          TextField(
            controller: textController,
            onSubmitted: (_) => submitSearch(),
            decoration: InputDecoration(
              hintText: "Entrez une ville/région/pays",
              suffixIcon: IconButton(
                icon: const Icon(Icons.search),
                onPressed: submitSearch,
              ),
              border: const OutlineInputBorder(),
            ),
          ),

          const SizedBox(height: 10),

          Row(
            children: [
              // Bouton "Ma position"
              ElevatedButton.icon(
                onPressed: localisationEnCours ? null : _utiliserMaPosition,
                icon: localisationEnCours
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.my_location),
                label: const Text("Ma position"),
              ),
              const SizedBox(width: 8),

              // Bouton pour ajouter ou retirer un favori
              Expanded(
                child: ValueListenableBuilder<TextEditingValue>(
                  valueListenable: textController,
                  builder: (context, value, _) {
                    final texte = value.text.trim();
                    final estFavori = favoris.contains(texte);

                    return ElevatedButton.icon(
                      onPressed: chargement || texte.isEmpty
                          ? null
                          : () => _basculerFavori(texte),
                      icon: Icon(estFavori ? Icons.star : Icons.star_border),
                      label: Text(
                        estFavori ? "Retirer" : "Favori",
                        overflow: TextOverflow.ellipsis,
                      ),
                    );
                  },
                ),
              ),
            ],
          ),

          const SizedBox(height: 10),

          // Liste des favoris
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final favori in favoris)
                InputChip(
                  label: Text(favori),
                  onPressed: () => _choisirFavori(favori),
                  onDeleted: () => _basculerFavori(favori),
                ),
            ],
          ),
        ],
      ),
    );
  }
}