import 'package:flutter/material.dart';

import 'package:climat_et_energie_solaire/barre_navigation.dart';

/// Message affiché tant qu'aucun lieu n'est choisi.
class InviteRecherche extends StatelessWidget {
  const InviteRecherche({super.key, required this.section});

  final Section section;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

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
                  section.icone,
                  size: 40,
                  color: theme.colorScheme.primary,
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
}