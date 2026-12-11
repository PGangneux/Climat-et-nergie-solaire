import 'package:climat_et_energie_solaire/provider/cre_provider.dart';
import 'package:climat_et_energie_solaire/rendement/calcul_rentabilite.dart';
import 'package:climat_et_energie_solaire/rendement/graphe_rendement.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Retour sur investissement d'une installation photovoltaïque.
///
/// La production et la puissance crête viennent de la page Solaire.
class Rendement extends StatefulWidget {
  final double? productionAnnuelle;
  final double? puissanceCrete;
  final String ville;

  const Rendement({
    super.key,
    required this.productionAnnuelle,
    required this.puissanceCrete,
    required this.ville,
  });

  @override
  State<Rendement> createState() => _RendementState();
}

class _RendementState extends State<Rendement> {
  final _cre = CreProvider();

  final _cout = TextEditingController();
  final _prix = TextEditingController();

  final _rachat = TextEditingController(
    text: tarifRachatDefaut.toString(),
  );

  final _autoconso = TextEditingController(
    text: (autoconsommationDefaut * 100).toStringAsFixed(0),
  );

  Map<int, double> _tarifs = {};

  int _kva = 6;
  String? _erreurCre;

  bool _coutSaisi = false;
  bool _prixSaisi = false;

  @override
  void initState() {
    super.initState();
    _majCout();
    _chargerTarifs();
  }

  @override
  void didUpdateWidget(Rendement old) {
    super.didUpdateWidget(old);

    if (old.puissanceCrete != widget.puissanceCrete) {
      _majCout();
    }
  }

  @override
  void dispose() {
    for (final c in [
      _cout,
      _prix,
      _rachat,
      _autoconso,
    ]) {
      c.dispose();
    }

    super.dispose();
  }

  /// Met à jour le coût estimé selon la puissance crête.
  void _majCout() {
    final pc = widget.puissanceCrete;

    if (_coutSaisi || pc == null) return;

    _cout.text = coutInstallation(pc).toStringAsFixed(0);
  }

  /// Récupère les tarifs du kWh auprès du fournisseur CRE.
  Future<void> _chargerTarifs() async {
    try {
      final tarifs = await _cre.getPrixKwhBase();

      if (!mounted) return;

      setState(() {
        _tarifs = tarifs;
        _erreurCre = null;

        if (tarifs.isNotEmpty) {
          final cles = tarifs.keys.toList()..sort();

          _kva = tarifs.containsKey(6) ? 6 : cles.first;

          _appliquerPrixCre();
        }
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _erreurCre = e.toString();
      });
    }
  }

  /// Applique automatiquement le prix CRE correspondant à la puissance kVA.
  void _appliquerPrixCre() {
    if (_prixSaisi) return;

    final p = _tarifs[_kva];

    if (p != null) {
      _prix.text = p.toStringAsFixed(4);
    }
  }

  /// Convertit une saisie en nombre décimal.
  double? _lire(TextEditingController c) {
    return double.tryParse(
      c.text.trim().replaceAll(',', '.'),
    );
  }

  /// Champ de saisie réutilisable.
  Widget _champ(
    String libelle,
    TextEditingController c, {
    String? suffixe,
    VoidCallback? onEdit,
  }) {
    return TextField(
      controller: c,
      keyboardType: const TextInputType.numberWithOptions(
        decimal: true,
      ),
      inputFormatters: [
        FilteringTextInputFormatter.allow(
          RegExp(r'[0-9.,]'),
        ),
      ],
      decoration: InputDecoration(
        labelText: libelle,
        suffixText: suffixe,
        border: const OutlineInputBorder(),
        isDense: true,
      ),
      onChanged: (_) {
        setState(() {
          onEdit?.call();
        });
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final prod = widget.productionAnnuelle;
    final pc = widget.puissanceCrete;

    if (prod == null || pc == null) {
      return const Padding(
        padding: EdgeInsets.all(24),
        child: Text(
          "Calculez d'abord la production dans l'onglet Solaire "
          "(surface et/ou puissance crête).",
          textAlign: TextAlign.center,
        ),
      );
    }

    // Lecture des champs.
    final cout = _lire(_cout);
    final prix = _lire(_prix);
    final rachat = _lire(_rachat);
    final taux = _lire(_autoconso);

    // Vérification des valeurs saisies.
    final valide =
        prod > 0 &&
        pc > 0 &&
        cout != null &&
        cout > 0 &&
        prix != null &&
        prix >= 0 &&
        rachat != null &&
        rachat >= 0 &&
        taux != null &&
        taux >= 0 &&
        taux <= 100;

    // Calcul de la rentabilité.
    final r = valide
        ? calculerRentabilite(
            productionAnnuelle: prod,
            puissanceCrete: pc,
            coutInstallation: cout,
            prixKwh: prix,
            tarifRachat: rachat,
            tauxAutoconso: taux / 100,
          )
        : null;

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Informations sur l'installation.
          Text(
            '${widget.ville} : ${pc.toStringAsFixed(2)} kWc, '
            '${prod.toStringAsFixed(0)} kWh/an',
            textAlign: TextAlign.center,
          ),

          const SizedBox(height: 12),

          // Coût de l'installation.
          _champ(
            'Coût du devis (TTC)',
            _cout,
            suffixe: '€',
            onEdit: () => _coutSaisi = true,
          ),

          const SizedBox(height: 8),

          // Puissance souscrite et prix du kWh.
          Row(
            children: [
              if (_tarifs.isNotEmpty)
                DropdownButton<int>(
                  value: _kva,
                  items: [
                    for (final k in (_tarifs.keys.toList()..sort()))
                      DropdownMenuItem(
                        value: k,
                        child: Text('$k kVA'),
                      ),
                  ],
                  onChanged: (k) {
                    setState(() {
                      _kva = k ?? _kva;
                      _prixSaisi = false;
                      _appliquerPrixCre();
                    });
                  },
                ),

              const SizedBox(width: 12),

              Expanded(
                child: _champ(
                  'Prix du kWh (TTC)',
                  _prix,
                  suffixe: '€/kWh',
                  onEdit: () => _prixSaisi = true,
                ),
              ),
            ],
          ),

          if (_erreurCre != null)
            Text(
              'Tarif CRE indisponible, saisissez le prix : $_erreurCre',
              style: TextStyle(
                color: Theme.of(context).colorScheme.error,
              ),
            ),

          const SizedBox(height: 8),

          // Tarif de rachat du surplus.
          _champ(
            'Tarif de rachat (HT)',
            _rachat,
            suffixe: '€/kWh',
          ),

          const SizedBox(height: 8),

          // Part de la production consommée directement.
          _champ(
            'Autoconsommation',
            _autoconso,
            suffixe: '%',
          ),

          const SizedBox(height: 16),

          if (r == null)
            const Text(
              'Vérifiez les valeurs saisies.',
              textAlign: TextAlign.center,
            )
          else ...[
            // Temps de retour sur investissement.
            Text(
              r.retourAns == null
                  ? 'Non amorti en $horizonAns ans'
                  : 'Retour sur investissement : '
                      '${r.retourAns!.toStringAsFixed(1)} ans',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.headlineSmall,
            ),

            const SizedBox(height: 8),

            // Résultats financiers.
            Text(
              'Gain la 1re année : '
              '${r.gainAnnee1.toStringAsFixed(0)} €\n'
              'Gain cumulé sur $horizonAns ans : '
              '${r.cumuls.isEmpty ? 0 : r.cumuls.last.toStringAsFixed(0)} €',
              textAlign: TextAlign.center,
            ),

            const SizedBox(height: 16),

            // Graphique de rentabilité.
            GrapheRendement(
              cumuls: r.cumuls,
              cout: r.coutInstallation,
            ),
          ],
        ],
      ),
    );
  }
}