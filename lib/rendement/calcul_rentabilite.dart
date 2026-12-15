/// Hypothèses de référence (modifiables dans le formulaire).
const double prixInstallationParKwc = 1950;
const double tarifRachatDefaut = 0.011;
const double autoconsommationDefaut = 0.5;
const int horizonAns = 25;

/// Coût estimé par défaut : puissance × prix de référence TTC.
double coutInstallation(double puissanceCrete) =>
    puissanceCrete * prixInstallationParKwc;

class ResultatRentabilite {
  final double gainAnnee1;
  final double? retourAns;
  final List<double> gainsAnnuels;
  final List<double> cumuls;
  final double coutInstallation;

  const ResultatRentabilite({
    required this.gainAnnee1,
    required this.retourAns,
    required this.gainsAnnuels,
    required this.cumuls,
    required this.coutInstallation,
  });
}

/// Calcule la rentabilité d'une installation photovoltaïque.
ResultatRentabilite calculerRentabilite({
  required double productionAnnuelle,
  required double puissanceCrete,
  required double coutInstallation,
  required double prixKwh,
  required double tarifRachat,
  required double tauxAutoconso,
  int horizon = horizonAns,
}) {
  final cout = coutInstallation;

  final gains = <double>[];
  final cumuls = <double>[];

  double cumul = 0;
  double? retour;

  for (var n = 1; n <= horizon; n++) {
    // Production annuelle supposée constante.
    final kwh = productionAnnuelle;

    // Évolution supposée du prix de l'électricité.
    final prix = prixKwh;

    // Économies sur l'électricité autoconsommée
    // + revenus liés à la vente du surplus.
    final gain = kwh *
        (tauxAutoconso * prix +
            (1 - tauxAutoconso) * tarifRachat);

    final avant = cumul;
    cumul += gain;

    gains.add(gain);
    cumuls.add(cumul);

    // Calcul du temps de retour sur investissement.
    if (retour == null && cumul >= cout && gain > 0) {
      // Retour sur investissement : nombre d'années + fraction de l'année.
      retour = (n - 1) + (cout - avant) / gain;
    }
  }

  return ResultatRentabilite(
    gainAnnee1: gains.isEmpty ? 0 : gains.first,
    retourAns: cout <= 0 ? 0 : retour,
    gainsAnnuels: gains,
    cumuls: cumuls,
    coutInstallation: cout,
  );
}