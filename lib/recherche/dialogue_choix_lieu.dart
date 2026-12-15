import 'package:flutter/material.dart';

import 'package:climat_et_energie_solaire/provider/nominatum_provider.dart';

/// Demande à l'utilisateur de choisir parmi plusieurs lieux.
/// Retourne `null` s'il annule.
Future<LieuNomine?> choisirParmiLieux(
  BuildContext context,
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