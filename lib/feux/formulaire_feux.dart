import 'package:climat_et_energie_solaire/provider/nasa_firms_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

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
  static final DateTime _premiereDate = DateTime(2018, 1, 1);

  final _formKey = GlobalKey<FormState>();
  final _texteDebut = TextEditingController();
  final _texteFin = TextEditingController();
  final _rayon = TextEditingController(text: '50');
  final _cle = TextEditingController();

  DateTime? _debut;
  DateTime? _fin;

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
      return 'Période limitée à ${FirmsProvider.joursMaximum} jours';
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
    widget.onRechercher(
      _debut!,
      _fin!,
      double.parse(_rayon.text),
      widget.demanderCle ? _cle.text.trim() : null,
    );
  }

  Widget _champDate({
    required TextEditingController controleur,
    required String libelle,
    required bool estDebut,
    required String? Function(String?) validateur,
  }) {
    return TextFormField(
      controller: controleur,
      readOnly: true,
      onTap: () => _choisirDate(estDebut: estDebut),
      validator: validateur,
      decoration: InputDecoration(
        labelText: libelle,
        hintText: 'JJ/MM/AAAA',
        suffixIcon: const Icon(Icons.calendar_today),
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
          const Text('Choisissez la période et le rayon de recherche.'),
          const SizedBox(height: 12),
          _champDate(
            controleur: _texteDebut,
            libelle: 'Date début',
            estDebut: true,
            validateur: (_) =>
                _debut == null ? 'Choisissez une date de début' : null,
          ),
          const SizedBox(height: 12),
          _champDate(
            controleur: _texteFin,
            libelle: 'Date fin',
            estDebut: false,
            validateur: _validerFin,
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _rayon,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            validator: _validerRayon,
            decoration: const InputDecoration(
              labelText: 'Rayon (km)',
              border: OutlineInputBorder(),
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
              decoration: const InputDecoration(
                labelText: 'MAP_KEY FIRMS',
                border: OutlineInputBorder(),
              ),
            ),
          ],
          const SizedBox(height: 12),
          ElevatedButton(
            onPressed: widget.chargement ? null : _soumettre,
            child: const Text('Rechercher les feux'),
          ),
        ],
      ),
    );
  }
}