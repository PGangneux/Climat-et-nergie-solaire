/// Fonctions pures de calcul climatique (moyennes, écart entre périodes,
/// droite de tendance), sans dépendance Flutter ni réseau.
library;

/// Résultat de la comparaison entre la période initiale et la période récente.
class EcartClimatique {
  final int taillePeriode;
  final int anneeDebutMin;
  final int anneeDebutMax;
  final int anneeFinMin;
  final int anneeFinMax;
  final double moyenneDebut;
  final double moyenneFin;
  final double ecart;

  const EcartClimatique({
    required this.taillePeriode,
    required this.anneeDebutMin,
    required this.anneeDebutMax,
    required this.anneeFinMin,
    required this.anneeFinMax,
    required this.moyenneDebut,
    required this.moyenneFin,
    required this.ecart,
  });
}

/// Extrémités et pente annuelle de la droite de tendance linéaire.
class DroiteTendance {
  final double xDebut;
  final double yDebut;
  final double xFin;
  final double yFin;
  final double penteParAn;

  const DroiteTendance({
    required this.xDebut,
    required this.yDebut,
    required this.xFin,
    required this.yFin,
    required this.penteParAn,
  });
}

/// Calcule la température moyenne annuelle à partir des relevés mensuels.
Map<int, double> calculerMoyennesAnnuelles(
  Map<int, List<double>> valeursParAnnee,
) {
  final resultat = <int, double>{};
  valeursParAnnee.forEach((annee, valeurs) {
    if (valeurs.isNotEmpty) {
      resultat[annee] = valeurs.reduce((a, b) => a + b) / valeurs.length;
    }
  });
  return resultat;
}

/// Compare la moyenne des premières années à celle des dernières années
/// (par blocs de 10 ans quand la série compte au moins 20 ans).
EcartClimatique? calculerEcartPeriodes({
  required Map<int, double> temperatures,
  required List<int> annees,
}) {
  if (annees.isEmpty) return null;

  final int taille = annees.length >= 20 ? 10 : (annees.length ~/ 2).clamp(1, 10);
  final List<int> debut = annees.take(taille).toList(); // prend les premières années
  final List<int> fin = annees.skip(annees.length - taille).toList(); // prend les dernières années

  final double moyDebut =
      debut.map((a) => temperatures[a]!).reduce((a, b) => a + b) / debut.length;
  final double moyFin =
      fin.map((a) => temperatures[a]!).reduce((a, b) => a + b) / fin.length;

  return EcartClimatique(
    taillePeriode: taille,
    anneeDebutMin: debut.first,
    anneeDebutMax: debut.last,
    anneeFinMin: fin.first,
    anneeFinMax: fin.last,
    moyenneDebut: moyDebut,
    moyenneFin: moyFin,
    ecart: moyFin - moyDebut,
  );
}

/// Calcule la droite de tendance par régression linéaire
/// sur les températures annuelles ordonnées.
DroiteTendance? calculerTendanceLineaire({
  required Map<int, double> temperatures,
  required List<int> annees,
}) {
  final n = annees.length;
  if (n < 2) return null;

  final moyenneX = annees.map((a) => a.toDouble()).reduce((a, b) => a + b) / n;
  final moyenneY =
      annees.map((a) => temperatures[a]!).reduce((a, b) => a + b) / n;

  double numerateur = 0;
  double denominateur = 0;

  for (final annee in annees) {
    final dx = annee.toDouble() - moyenneX;
    final dy = temperatures[annee]! - moyenneY;
    numerateur += dx * dy;
    denominateur += dx * dx;
  }

  if (denominateur == 0) return null;

  final pente = numerateur / denominateur;
  final origine = moyenneY - pente * moyenneX;
  final xDebut = annees.first.toDouble();
  final xFin = annees.last.toDouble();

  return DroiteTendance(
    xDebut: xDebut,
    yDebut: pente * xDebut + origine,
    xFin: xFin,
    yFin: pente * xFin + origine,
    penteParAn: pente,
  );
}
