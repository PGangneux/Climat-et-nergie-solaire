import 'package:climat_et_energie_solaire/provider/nominatum_provider.dart';
import 'package:climat_et_energie_solaire/recherche/carte_choix_lieu.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

/// Barre de recherche commune à toute l'application :
/// saisie texte, mise en favori, géolocalisation GPS et choix sur carte.
class BarreRecherche extends StatefulWidget {
  final TextEditingController controller;
  final Function(String) onSearch;
  final Set<String> favoris;
  final ValueChanged<String> onToggleFavori;
  final bool chargementFavoris;
  final Coordonnees? coordonneesInitiales;

  const BarreRecherche({
    super.key,
    required this.controller,
    required this.onSearch,
    required this.favoris,
    required this.onToggleFavori,
    this.chargementFavoris = false,
    this.coordonneesInitiales,
  });

  @override
  State<BarreRecherche> createState() => _BarreRechercheState();
}

class _BarreRechercheState extends State<BarreRecherche> {
  bool localisationEnCours = false;

  void _afficherMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  void submitSearch() {
    final query = widget.controller.text.trim();
    if (query.isNotEmpty) {
      FocusScope.of(context).unfocus();
      widget.onSearch(query);
    }
  }

  /// Ouvre la carte plein écran pour choisir un point par appui long.
  Future<void> _choisirSurCarte() async {
    final LatLng? point = await Navigator.of(context).push<LatLng>(
      MaterialPageRoute(
        builder: (_) => CarteChoixLieu(
          coordonneesInitiales: widget.coordonneesInitiales,
        ),
      ),
    );

    if (!mounted || point == null) return;

    widget.controller.text =
        '${point.latitude.toStringAsFixed(5)}, '
        '${point.longitude.toStringAsFixed(5)}';
    submitSearch();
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

      widget.controller.text =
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

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Champ de recherche avec loupe et étoile favori intégrées.
          TextField(
            controller: widget.controller,
            onSubmitted: (_) => submitSearch(),
            decoration: InputDecoration(
              hintText: 'Entrez une ville/région/pays',
              filled: true,
              fillColor: scheme.surfaceContainerLowest,
              isDense: true,
              prefixIcon: IconButton(
                icon: const Icon(Icons.search),
                tooltip: 'Rechercher',
                onPressed: submitSearch,
              ),
              suffixIcon: ValueListenableBuilder<TextEditingValue>(
                valueListenable: widget.controller,
                builder: (context, value, _) {
                  final texte = value.text.trim();
                  final estFavori = widget.favoris.contains(texte);

                  return IconButton(
                    onPressed: widget.chargementFavoris || texte.isEmpty
                        ? null
                        : () => widget.onToggleFavori(texte),
                    icon: Icon(
                      estFavori ? Icons.star : Icons.star_border,
                      color: estFavori ? scheme.primary : scheme.onSurfaceVariant,
                    ),
                  );
                },
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(28),
                borderSide: BorderSide(color: scheme.outlineVariant),
              ),
            ),
          ),
          const SizedBox(height: 10),

          // Actions rapides : GPS ou choix manuel sur la carte.
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: localisationEnCours ? null : _utiliserMaPosition,
                  icon: localisationEnCours
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.my_location, size: 18),
                  label: const Text('Ma position'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _choisirSurCarte,
                  icon: const Icon(Icons.map_outlined, size: 18),
                  label: const Text('Carte'),
                ),
              ),
            ],
          ),
        
          const Divider(
            height: 20,
            thickness: 1,
          ),
        ],
      ),
    );
  }
}
