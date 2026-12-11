import 'package:climat_et_energie_solaire/provider/nasa_firms_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Saisie de la période et du rayon de recherche.
/// Aucun appel réseau ici : [onRechercher] reçoit les valeurs validées.
class FormulaireFeux extends StatefulWidget {
  final void Function(
    DateTime debut,
    DateTime fin,
    double rayonKm,
    String? mapKey,
  ) onRechercher;

  /// Désactive le bouton pendant une recherche.
  final bool chargement;

  /// Affiche le champ MAP_KEY (aucune clé fournie à la compilation).
  final bool demanderCle;

  const FormulaireFeux({
    super.key,
    required this.onRechercher,
    required this.demanderCle,
    this.chargement = false,
  });

  @override
  State<FormulaireFeux> createState() => _FormulaireFeuxState();
}

class _FormulaireFeuxState extends State<FormulaireFeux> {
  static const double _rayonMaximum = 500;
  static const String _prefCleFirms = 'firms_map_key';
  static final DateTime _premiereDate = DateTime(2018, 1, 1);

  final _formKey = GlobalKey<FormState>();
  final _texteDebut = TextEditingController();
  final _texteFin = TextEditingController();
  final _rayon = TextEditingController(text: '50');
  final _cle = TextEditingController();

  DateTime? _debut;
  DateTime? _fin;
  String? _raccourciActif; // '7j', '30j', 'ete' ou null si saisie manuelle.

  @override
  void initState() {
    super.initState();
    if (widget.demanderCle) {
      _chargerCle();
    }
  }

  /// Récupère la clé FIRMS mémorisée localement sur l'appareil.
  Future<void> _chargerCle() async {
    final prefs = await SharedPreferences.getInstance();
    final cleSauvee = prefs.getString(_prefCleFirms);
    if (!mounted || cleSauvee == null || cleSauvee.isEmpty) return;
    if (_cle.text.isEmpty) {
      _cle.text = cleSauvee;
    }
  }

  @override
  void dispose() {
    _texteDebut.dispose();
    _texteFin.dispose();
    _rayon.dispose();
    _cle.dispose();
    super.dispose();
  }

  /// Format français JJ/MM/AAAA.
  static String _format(DateTime d) => '${d.day.toString().padLeft(2, '0')}/'
      '${d.month.toString().padLeft(2, '0')}/${d.year}';

  /// Applique une période prédéfinie ('7j', '30j' ou 'ete').
  void _appliquerRaccourci(String cle) {
    final aujourdHui = DateTime.now();
    late final DateTime debut;
    late final DateTime fin;

    if (cle == '7j') {
      fin = aujourdHui;
      debut = aujourdHui.subtract(const Duration(days: 6));
    } else if (cle == '30j') {
      fin = aujourdHui;
      debut = aujourdHui.subtract(const Duration(days: 29));
    } else {
      // Dernier été déjà commencé (juin -> août).
      final annee = aujourdHui.month >= 6 ? aujourdHui.year : aujourdHui.year - 1;
      debut = DateTime(annee, 6, 1);
      final finEte = DateTime(annee, 8, 31);
      fin = finEte.isAfter(aujourdHui) ? aujourdHui : finEte;
    }

    setState(() {
      _raccourciActif = cle;
      _debut = debut;
      _fin = fin;
      _texteDebut.text = _format(debut);
      _texteFin.text = _format(fin);
    });
  }

  /// Ouvre le calendrier : pas de date mal écrite possible.
  Future<void> _choisirDate({required bool estDebut}) async {
    final date = await showDatePicker(
      context: context,
      initialDate: (estDebut ? _debut : _fin) ?? DateTime.now(),
      firstDate: _premiereDate,
      lastDate: DateTime.now(),
    );
    if (date == null || !mounted) return;

    setState(() {
      _raccourciActif = null;
      if (estDebut) {
        _debut = date;
        _texteDebut.text = _format(date);
      } else {
        _fin = date;
        _texteFin.text = _format(date);
      }
    });
  }

  String? _validerFin(String? _) {
    final debut = _debut;
    final fin = _fin;
    if (fin == null) return 'Choisissez une date de fin';
    if (debut == null) return null;
    if (fin.isBefore(debut)) return 'La fin précède le début';

    // En UTC pour ne pas être gêné par le changement d'heure.
    final ecart = DateTime.utc(fin.year, fin.month, fin.day)
        .difference(DateTime.utc(debut.year, debut.month, debut.day))
        .inDays;
    if (ecart >= FirmsProvider.joursMaximum) {
      return 'Limité à ${FirmsProvider.joursMaximum} jours';
    }
    return null;
  }

  String? _validerRayon(String? texte) {
    final v = double.tryParse(texte ?? '');
    return (v == null || v <= 0 || v > _rayonMaximum)
        ? 'Entre 1 et ${_rayonMaximum.toInt()} km'
        : null;
  }

  void _soumettre() {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    final mapKey = widget.demanderCle ? _cle.text.trim() : null;
    if (mapKey != null && mapKey.isNotEmpty) {
      // Sauvegarde la clé FIRMS dans SharedPreferences pour les prochains lancements.
      SharedPreferences.getInstance().then(
        (prefs) => prefs.setString(_prefCleFirms, mapKey),
      );
    }
    widget.onRechercher(
      _debut!,
      _fin!,
      double.parse(_rayon.text),
      mapKey,
    );
  }

  /// Décoration sobre commune aux champs de la carte.
  InputDecoration _decoChamp({
    required ColorScheme scheme,
    String? hint,
    String? suffixe,
    Widget? iconeFin,
  }) {
    return InputDecoration(
      hintText: hint,
      suffixText: suffixe,
      suffixIcon: iconeFin,
      isDense: true,
      filled: true,
      fillColor: scheme.surface,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: scheme.outlineVariant),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: scheme.outlineVariant),
      ),
    );
  }

  Widget _champDate({
    required TextEditingController controleur,
    required String libelle,
    required bool estDebut,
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
          readOnly: true,
          onTap: () => _choisirDate(estDebut: estDebut),
          validator: validateur,
          style: const TextStyle(fontSize: 13.5),
          decoration: _decoChamp(
            scheme: scheme,
            hint: 'JJ/MM/AAAA',
            iconeFin: Icon(
              Icons.calendar_today_outlined,
              size: 16,
              color: scheme.onSurfaceVariant,
            ),
          ),
        ),
      ],
    );
  }

  /// Petite pilule de sélection rapide de période (7 j / 30 j / Été).
  Widget _boutonRaccourci(String cle, String label, ColorScheme scheme) {
    final actif = _raccourciActif == cle;
    return InkWell(
      onTap: () => _appliquerRaccourci(cle),
      borderRadius: BorderRadius.circular(999),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: ShapeDecoration(
          color: actif ? scheme.primary : scheme.surface,
          shape: StadiumBorder(
            side: BorderSide(
              color: actif ? scheme.primary : scheme.outlineVariant,
            ),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: actif ? scheme.onPrimary : scheme.onSurface,
          ),
        ),
      ),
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
              // En-tête : titre et raccourcis de période.
              Row(
                children: [
                  Expanded(
                    child: Text(
                      "Période d'observation",
                      style: theme.textTheme.titleMedium,
                    ),
                  ),
                  _boutonRaccourci('7j', '7 j', scheme),
                  const SizedBox(width: 6),
                  _boutonRaccourci('30j', '30 j', scheme),
                  const SizedBox(width: 6),
                  _boutonRaccourci('ete', 'Été', scheme),
                ],
              ),
              const SizedBox(height: 14),

              // Champs Du et Au côte à côte.
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: _champDate(
                      controleur: _texteDebut,
                      libelle: 'Du',
                      estDebut: true,
                      validateur: (_) => _debut == null ? 'Requis' : null,
                      scheme: scheme,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _champDate(
                      controleur: _texteFin,
                      libelle: 'Au',
                      estDebut: false,
                      validateur: _validerFin,
                      scheme: scheme,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Rayon de recherche en km.
              TextFormField(
                controller: _rayon,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                validator: _validerRayon,
                decoration: _decoChamp(
                  scheme: scheme,
                  hint: 'Rayon (1 à 500)',
                  suffixe: 'km',
                ),
              ),

              if (widget.demanderCle) ...[
                const SizedBox(height: 12),
                TextFormField(
                  controller: _cle,
                  obscureText: true,
                  validator: (v) => (v ?? '').trim().isEmpty
                      ? 'Saisissez votre MAP_KEY FIRMS'
                      : null,
                  decoration: _decoChamp(
                    scheme: scheme,
                    hint: 'MAP_KEY FIRMS',
                  ),
                ),
              ],
              const SizedBox(height: 16),

              // Bouton principal en pilule verte.
              FilledButton.icon(
                onPressed: widget.chargement ? null : _soumettre,
                icon: const Icon(Icons.satellite_alt_outlined, size: 18),
                label: const Text('Actualiser les détections'),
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