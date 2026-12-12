import 'package:flutter/material.dart';

/// Barre latérale (Drawer) affichant les lieux favoris de l'utilisateur.
class TiroirFavoris extends StatelessWidget {
  final Set<String> favoris;
  final ValueChanged<String> onChoisir;
  final ValueChanged<String> onSupprimer;

  const TiroirFavoris({
    super.key,
    required this.favoris,
    required this.onChoisir,
    required this.onSupprimer,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final liste = favoris.toList();

    return Drawer(
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // En-tête de la barre latérale avec compteur de favoris.
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
              child: Row(
                children: [
                  Icon(Icons.bookmark_outline, color: scheme.primary),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Favoris',
                      style: theme.textTheme.titleLarge,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: ShapeDecoration(
                      color: scheme.secondaryContainer,
                      shape: const StadiumBorder(),
                    ),
                    child: Text(
                      '${liste.length}',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: scheme.onSecondaryContainer,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),

            // Liste des favoris ou message vide.
            Expanded(
              child: liste.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Text(
                          'Aucun favori enregistré.\nAjoutez un lieu avec l\'étoile.',
                          style: theme.textTheme.bodySmall,
                          textAlign: TextAlign.center,
                        ),
                      ),
                    )
                  : ListView.builder(
                      itemCount: liste.length,
                      itemBuilder: (context, index) {
                        final favori = liste[index];
                        return ListTile(
                          leading: Icon(
                            Icons.place_outlined,
                            color: scheme.primary,
                          ),
                          title: Text(favori),
                          trailing: IconButton(
                            icon: const Icon(Icons.delete_outline),
                            tooltip: 'Retirer des favoris',
                            onPressed: () => onSupprimer(favori),
                          ),
                          onTap: () {
                            Navigator.of(context).pop();
                            onChoisir(favori);
                          },
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
