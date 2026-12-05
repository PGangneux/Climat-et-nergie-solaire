/// Modèle de calcul de la production photovoltaïque (voir README.md).
/// Dart pur, sans Flutter
library;

/// Ratio de performance retenu par défaut (toutes pertes confondues).
const double ratioPerformanceDefaut = 0.75;

/// Rendement de module supposé quand une des deux tailles manque.
const double rendementModuleDefaut = 0.20;


/// Rendement de module au-delà duquel la saisie est jugée incohérente.
const double rendementModuleMax = 0.30;

/// Nombre moyen de jours par mois (février tient compte des bissextiles).
const List<double> joursParMois = [
  31, 28.25, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31,
];

/// Rendement du module déduit de la puissance crête (kWc) et de la
/// surface (m²) : eta = Pc / (S x 1 kW/m²).
double rendementModule({
  required double puissanceCrete,
  required double surface,
}) =>
    puissanceCrete / surface ;

/// Complète la taille de l'installation à partir de la surface (m²) et/ou
/// de la puissance crête (kWc). Au moins une des deux doit être fournie.
/// Une puissance saisie est toujours prioritaire.
({double surface, double puissanceCrete}) dimensionner({
  double? surface,
  double? puissanceCrete,
}) {
  if (surface == null && puissanceCrete == null) {
    throw ArgumentError('Surface ou puissance crête requise');
  }
  final pc =
      puissanceCrete ?? surface! * rendementModuleDefaut;
  final s = surface ?? pc / rendementModuleDefaut;
  return (surface: s, puissanceCrete: pc);
}

/// Production estimée en kWh pour chaque mois (1 = janvier ... 12 = décembre).
///
/// E(m) = H(m) x N(m) x Pc / G_stc x PR
///
/// [ensoleillement] : H(m) en kWh/m²/jour, clés 1 à 12.
/// [puissanceCrete] : puissance crête de toute l'installation, en kWc.
Map<int, double> calculerProductionMensuelle({
  required Map<int, double> ensoleillement,
  required double puissanceCrete,
  double ratioPerformance = ratioPerformanceDefaut,
}) {
  return {
    for (var mois = 1; mois <= 12; mois++)
      mois: ensoleillement[mois]! *
          joursParMois[mois - 1] *
          puissanceCrete *
          ratioPerformance,
  };
}