import 'package:flutter/material.dart';

/// Bloc discret en bas de page listant les sources de données utilisées.
class SourcesPiedDePage extends StatelessWidget {
  final List<String> sources;
  final EdgeInsetsGeometry padding;

  const SourcesPiedDePage({
    super.key,
    required this.sources,
    this.padding = EdgeInsets.zero,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final styleTexte = theme.textTheme.bodySmall?.copyWith(
      color: scheme.onSurfaceVariant,
      fontSize: 12,
      height: 1.4,
    );

    return Padding(
      padding: padding.add(const EdgeInsets.only(top: 32, bottom: 12)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Divider(height: 1, color: scheme.outlineVariant),
          const SizedBox(height: 14),
          Row(
            children: [
              Icon(
                Icons.info_outline,
                size: 14,
                color: scheme.onSurfaceVariant,
              ),
              const SizedBox(width: 6),
              Text(
                'Sources',
                style: styleTexte?.copyWith(fontWeight: FontWeight.w600),
              ),
            ],
          ),
          const SizedBox(height: 4),
          for (final source in sources)
            Padding(
              padding: const EdgeInsets.only(bottom: 2),
              child: Text('• $source', style: styleTexte),
            ),
        ],
      ),
    );
  }
}
