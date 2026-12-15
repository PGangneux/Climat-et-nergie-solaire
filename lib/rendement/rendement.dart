import 'package:climat_et_energie_solaire/provider/cre_provider.dart';
import 'package:climat_et_energie_solaire/rendement/calcul_rentabilite.dart';
import 'package:climat_et_energie_solaire/rendement/graphe_rendement.dart';
import 'package:climat_et_energie_solaire/sources_pied_de_page.dart';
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

  final _rachat = TextEditingController(text: tarifRachatDefaut.toString());

  final _autoconso = TextEditingController(
    text: (autoconsommationDefaut * 100).toStringAsFixed(0),
  );
  final _horizon = TextEditingController(text: horizonAns.toString());

  Map<int, double> _tarifs = {};

  // kVA veut dire kilovoltampère, une unité de puissance apparente
  int _kva = 6; // puissance kVA par défaut pour le prix CRE (6 kVA = tarif bleu option Base).
  String? _erreurCre;

  bool _coutSaisi = false;
  bool _prixSaisi = false;

  @override
  void initState() {
    super.initState();
    _majCout();
    // Récupère les tarifs CRE du kWh selon la puissance kVA.
    _chargerTarifs();
  }

  @override
  void didUpdateWidget(Rendement old) {
    super.didUpdateWidget(old);

    // si la puissance crête a changé, on met à jour le coût estimé.
    if (old.puissanceCrete != widget.puissanceCrete) {
      _majCout();
    }
  }

  @override
  void dispose() {
    for (final c in [_cout, _prix, _rachat, _autoconso, _horizon]) {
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
      setState(() => _erreurCre = e.toString());
    }
  }

  /// Applique automatiquement le prix CRE correspondant à la puissance kVA.
  void _appliquerPrixCre() {
    if (_prixSaisi) return;
    final p = _tarifs[_kva];
    if (p != null) {
      _prix.text = p.toStringAsFixed(4); // prix du kwh TTC avec 4 décimales
    }
  }

  /// Convertit une saisie en nombre décimal.
  double? _lire(TextEditingController c) {
    return double.tryParse(c.text.trim().replaceAll(',', '.'));
  }

  /// Champ de saisie compact aux couleurs du thème global.
  Widget _champ(
    String libelle,
    TextEditingController c,
    ColorScheme scheme, {
    String? suffixe,
    VoidCallback? onEdit,
  }) {
    return TextField(
      controller: c,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))],
      decoration: InputDecoration(
        labelText: libelle,
        suffixText: suffixe,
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
      onChanged: (_) {
        setState(() {
          onEdit?.call();
        });
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final prod = widget.productionAnnuelle;
    final pc = widget.puissanceCrete;

    if (prod == null || pc == null) {
      return Padding(
        padding: const EdgeInsets.all(16),
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Text(
              "Calculez d'abord la production dans l'onglet Solaire "
              "(surface et/ou puissance crête).",
              style: theme.textTheme.bodyMedium,
              textAlign: TextAlign.center,
            ),
          ),
        ),
      );
    }

    // Lecture des champs.
    final cout = _lire(_cout);
    final prix = _lire(_prix);
    final rachat = _lire(_rachat);
    final taux = _lire(_autoconso);
    final horizon = int.tryParse(_horizon.text.trim());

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
        taux <= 100 &&
        horizon != null &&
        horizon >= 1;

    // Calcul de la rentabilité.
    final r = valide
        ? calculerRentabilite(
            productionAnnuelle: prod,
            puissanceCrete: pc,
            coutInstallation: cout,
            prixKwh: prix,
            tarifRachat: rachat,
            tauxAutoconso: taux / 100,
            horizon: horizon,
          )
        : null;

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // En-tête : lieu et résumé de l'installation issue de Solaire.
          if (widget.ville.isNotEmpty) ...[
            Text(widget.ville, style: theme.textTheme.headlineMedium),
            const SizedBox(height: 4),
          ],
          Text(
            '${pc.toStringAsFixed(2)} kWc · ${prod.toStringAsFixed(0)} kWh/an',
            style: theme.textTheme.bodySmall,
          ),
          const SizedBox(height: 16),

          // Sur tablette/ordinateur : paramètres à gauche, rentabilité + graphique à droite.
          LayoutBuilder(
            builder: (context, constraints) {
              final carteParametres = Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Paramètres financiers',
                        style: theme.textTheme.titleMedium,
                      ),
                      const SizedBox(height: 14),
                      _champ(
                        'Coût du devis (TTC)',
                        _cout,
                        scheme,
                        suffixe: '€',
                        onEdit: () => _coutSaisi = true,
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          if (_tarifs.isNotEmpty) ...[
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
                          ],
                          Expanded(
                            child: _champ(
                              'Prix du kWh (TTC)',
                              _prix,
                              scheme,
                              suffixe: '€/kWh',
                              onEdit: () => _prixSaisi = true,
                            ),
                          ),
                        ],
                      ),
                      if (_erreurCre != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(
                            'Tarif CRE indisponible, saisissez le prix : $_erreurCre',
                            style: TextStyle(
                              color: scheme.error,
                              fontSize: 12.5,
                            ),
                          ),
                        ),
                      const SizedBox(height: 10),
                      _champ(
                        'Tarif de rachat (HT)',
                        _rachat,
                        scheme,
                        suffixe: '€/kWh',
                      ),
                      const SizedBox(height: 10),
                      _champ(
                        'Autoconsommation',
                        _autoconso,
                        scheme,
                        suffixe: '%',
                      ),
                      const SizedBox(height: 10),
                      _champ(
                        'Horizon de calcul',
                        _horizon,
                        scheme,
                        suffixe: 'ans',
                      ),
                    ],
                  ),
                ),
              );

              final colonneResultats = Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (r == null)
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Text(
                          'Vérifiez les valeurs saisies.',
                          style: theme.textTheme.bodyMedium,
                          textAlign: TextAlign.center,
                        ),
                      ),
                    )
                  else ...[
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Row(
                                  children: [
                                    Icon(
                                      Icons.bolt_outlined,
                                      size: 20,
                                      color: scheme.primary,
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      'Rentabilité',
                                      style: theme.textTheme.titleMedium,
                                    ),
                                  ],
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
                                    '1re année : ${r.gainAnnee1.toStringAsFixed(0)} €',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: scheme.onSecondaryContainer,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Text(
                              r.retourAns == null
                                  ? 'Non amorti en $horizon ans'
                                  : 'Retour en ${r.retourAns!.toStringAsFixed(1)} ans',
                              style: TextStyle(
                                fontSize: 26,
                                fontWeight: FontWeight.w700,
                                color: r.retourAns == null
                                    ? scheme.tertiary
                                    : scheme.primary,
                                letterSpacing: -0.4,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Gain cumulé sur $horizon ans : '
                              '${r.cumuls.isEmpty ? 0 : r.cumuls.last.toStringAsFixed(0)} €',
                              style: theme.textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    GrapheRendement(cumuls: r.cumuls, cout: r.coutInstallation),
                  ],
                ],
              );

              if (constraints.maxWidth >= 700) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 5, child: carteParametres),
                    const SizedBox(width: 16),
                    Expanded(flex: 6, child: colonneResultats),
                  ],
                );
              }

              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  carteParametres,
                  const SizedBox(height: 16),
                  colonneResultats,
                ],
              );
            },
          ),

          if (r != null)
            const SourcesPiedDePage(
              padding: EdgeInsets.symmetric(horizontal: 16),
              sources: [
                "Prix de l'électricité (tarif bleu, option Base TTC) : CRE – Historique des tarifs réglementés (tabular-api.data.gouv.fr)",
                'Tarif de revente du surplus (0,011 €/kWh HT) : photovoltaique.info (arrêté tarifaire en vigueur)',
                "Coût moyen d'installation (1 950 €/kWc TTC) : baromètres de devis (data.gouv.fr) et photovoltaique.info",
                'Production électrique estimée : NASA POWER (via Panneau solaire)',
                'Géocodage des lieux : © OpenStreetMap contributors (Nominatim)',
              ],
            ),
        ],
      ),
    );
  }
}
