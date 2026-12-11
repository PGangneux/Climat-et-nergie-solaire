import 'package:climat_et_energie_solaire/solaire/calcul_production.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Saisie de la surface et/ou de la puissance crête : au moins un des deux
/// champs, nombres > 0 uniquement.
/// Aucun appel réseau ici : [onCalculer] reçoit les valeurs validées.
class FormulaireSolaire extends StatefulWidget {
  final void Function(double? surface, double? puissance) onCalculer;

  /// Désactive le bouton pendant un calcul.
  final bool chargement;

  const FormulaireSolaire({
    super.key,
    required this.onCalculer,
    this.chargement = false,
  });

  @override
  State<FormulaireSolaire> createState() => _FormulaireSolaireState();
}

class _FormulaireSolaireState extends State<FormulaireSolaire> {
  final _formKey = GlobalKey<FormState>();
  final _surface = TextEditingController();
  final _puissance = TextEditingController();

  // Chiffres, avec au plus un séparateur décimal (virgule ou point).
  static final _formatDecimal = TextInputFormatter.withFunction(
    (ancien, nouveau) =>
        RegExp(r'^\d*[.,]?\d*$').hasMatch(nouveau.text) ? nouveau : ancien,
  );

  @override
  void dispose() {
    _surface.dispose();
    _puissance.dispose();
    super.dispose();
  }

  /// Retourne le nombre saisi s'il est strictement positif, sinon null.
  double? _lire(String? texte) {
    final v = double.tryParse((texte ?? '').trim().replaceAll(',', '.'));
    return (v != null && v.isFinite && v > 0) ? v : null;
  }

  /// Un champ vide est accepté si l'autre est rempli.
  String? _valider(String? texte) {
    if ((texte ?? '').trim().isEmpty) {
      final toutVide =
          _surface.text.trim().isEmpty && _puissance.text.trim().isEmpty;
      return toutVide ? 'Remplissez au moins un champ' : null;
    }
    return _lire(texte) == null ? 'Nombre > 0 requis' : null;
  }

  /// Si les deux sont saisis, ils doivent rester cohérents.
  String? _validerPuissance(String? texte) {
    final erreur = _valider(texte);
    if (erreur != null) return erreur;

    final surface = _lire(_surface.text);
    final puissance = _lire(texte);
    if (surface != null &&
        puissance != null &&
        rendementModule(puissanceCrete: puissance, surface: surface) >
            rendementModuleMax) {
      return 'Puissance trop élevée';
    }
    return null;
  }

  void _soumettre() {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    widget.onCalculer(_lire(_surface.text), _lire(_puissance.text));
  }

  /// Champ compact avec libellé au-dessus et unité affichée à la fin du champ de saisie.
  Widget _champ({
    required TextEditingController controleur,
    required String libelle,
    required String aide,
    required String unite,
    required String? Function(String?) validateur,
    required ColorScheme scheme,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          libelle,
          style: TextStyle(fontSize: 12.5, color: scheme.onSurfaceVariant),
        ),
        const SizedBox(height: 6),
        TextFormField(
          controller: controleur,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [_formatDecimal],
          validator: validateur,
          decoration: InputDecoration(
            hintText: aide,
            suffixText: unite,
            isDense: true,
            filled: true,
            fillColor: scheme.surface,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 12,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide(color: scheme.outlineVariant),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide(color: scheme.outlineVariant),
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // En-tête de la carte : titre + précision sur la saisie.
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Votre installation', style: theme.textTheme.titleMedium),
                  Text(
                    'Surface et/ou puissance',
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // Les deux champs placés côte à côte.
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: _champ(
                      controleur: _surface,
                      libelle: 'Surface (m²)',
                      aide: '20',
                      unite: 'm²',
                      validateur: _valider,
                      scheme: scheme,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _champ(
                      controleur: _puissance,
                      libelle: 'Puissance crête (kWc)',
                      aide: '4.0',
                      unite: 'kWc',
                      validateur: _validerPuissance,
                      scheme: scheme,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Bouton soummision.
              FilledButton.icon(
                onPressed: widget.chargement ? null : _soumettre,
                icon: const Icon(Icons.solar_power_outlined, size: 18),
                label: const Text('Calculer la production'),
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}