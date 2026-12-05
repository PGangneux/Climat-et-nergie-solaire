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
      return toutVide ? 'Remplissez au moins un des deux champs' : null;
    }
    return _lire(texte) == null ? 'Entrez un nombre supérieur à 0' : null;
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
      return 'Puissance trop élevée pour cette surface';
    }
    return null;
  }

  void _soumettre() {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    widget.onCalculer(_lire(_surface.text), _lire(_puissance.text));
  }

  Widget _champ({
    required TextEditingController controleur,
    required String libelle,
    required String aide,
    required String? Function(String?) validateur,
  }) {
    return TextFormField(
      controller: controleur,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      inputFormatters: [_formatDecimal],
      validator: validateur,
      decoration: InputDecoration(
        labelText: libelle,
        hintText: aide,
        border: const OutlineInputBorder(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _formKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('Indiquez la surface et/ou la puissance crête.'),
          const SizedBox(height: 12),
          _champ(
            controleur: _surface,
            libelle: 'Surface des panneaux (m²)',
            aide: 'Ex. : 15',
            validateur: _valider,
          ),
          const SizedBox(height: 12),
          _champ(
            controleur: _puissance,
            libelle: 'Puissance crête totale (kWc)',
            aide: 'Ex. : 3',
            validateur: _validerPuissance,
          ),
          const SizedBox(height: 12),
          ElevatedButton(
            onPressed: widget.chargement ? null : _soumettre,
            child: const Text('Calculer'),
          ),
        ],
      ),
    );
  }
}