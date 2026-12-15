import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';

/// Diagramme en barres de la production mensuelle (kWh).
class GrapheSolaire extends StatelessWidget {
  /// Clé 1 = janvier ... 12 = décembre, valeur en kWh.
  final Map<int, double> production;

  const GrapheSolaire({super.key, required this.production});

  static const List<String> _moisCourts = [
    'Jan',
    'Fév',
    'Mar',
    'Avr',
    'Mai',
    'Juin',
    'Juil',
    'Août',
    'Sep',
    'Oct',
    'Nov',
    'Déc',
  ];

  // Initiales sur une lettre pour garder l'axe horizontal lisible sur mobile.
  static const List<String> _initialesMois = [
    'J',
    'F',
    'M',
    'A',
    'M',
    'J',
    'J',
    'A',
    'S',
    'O',
    'N',
    'D',
  ];

  /// Pas "rond" (1, 2 ou 5 x 10^n) donnant environ 4 graduations.
  static double _pas(double maximum) {
    if (maximum <= 4) return 1; // jamais de graduation sous 1 kWh
    final brut = maximum / 4;
    final base = math.pow(10, (math.log(brut) / math.ln10).floor()).toDouble();
    for (final m in [1, 2, 5]) {
      if (brut <= m * base) return m * base;
    }
    return 10 * base;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    if (production.isEmpty) {
      return Card(
        child: SizedBox(
          height: 220,
          child: Center(
            child: Text(
              'Renseignez votre installation pour afficher le graphique',
              style: theme.textTheme.bodySmall,
              textAlign: TextAlign.center,
            ),
          ),
        ),
      );
    }

    // Valeur mensuelle maximale atteinte sur l'année (en kWh).
    final maximum = production.values.fold(0.0, math.max);
    // Écart arrondi entre deux lignes horizontales de la grille (ex. 100 ou 200 kWh).
    final pas = _pas(maximum);
    // Borne haute de l'axe vertical : multiple supérieur de `pas` pour garder de l'air au-dessus de la plus grande barre.
    final maxY = maximum <= 0 ? pas : (maximum / pas).ceil() * pas;

    final styleAxe = theme.textTheme.labelMedium!.copyWith(
      color: scheme.onSurfaceVariant,
    );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // En-tête : titre et indication d'interaction.
            Text(
              'Détail mois par mois en kWh',
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: 2),
            Text(
              'Touchez un mois pour voir la production',
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 18),

            // Diagramme en barres aux couleurs vertes du thème.
            SizedBox(
              height: 240,
              child: LayoutBuilder(
                builder: (context, contraintes) {
                  // La largeur des barres suit celle de l'écran.
                  final largeur = (contraintes.maxWidth / 12 * 0.58).clamp(
                    8.0,
                    22.0,
                  );

                  return BarChart(
                    BarChartData(
                      minY: 0,
                      maxY: maxY,
                      alignment: BarChartAlignment.spaceAround,
                      barGroups: [
                        for (var mois = 1; mois <= 12; mois++)
                          BarChartGroupData(
                            x: mois,
                            barRods: [
                              BarChartRodData(
                                toY: production[mois] ?? 0,
                                width: largeur,
                                color: scheme.primary,
                                borderRadius: const BorderRadius.vertical(
                                  top: Radius.circular(6),
                                ),
                              ),
                            ],
                          ),
                      ],
                      gridData: FlGridData(
                        drawVerticalLine: false,
                        horizontalInterval: pas,
                        getDrawingHorizontalLine: (_) => FlLine(
                          color: scheme.outlineVariant,
                          strokeWidth: 1,
                          dashArray: const [3, 3],
                        ),
                      ),
                      borderData: FlBorderData(show: false),
                      titlesData: FlTitlesData(
                        topTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ),
                        rightTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ),
                        leftTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            reservedSize: 40,
                            interval: pas,
                            getTitlesWidget: (valeur, meta) => Padding(
                              padding: const EdgeInsets.only(right: 6),
                              child: Text(
                                valeur.toStringAsFixed(0),
                                textAlign: TextAlign.right,
                                style: styleAxe,
                              ),
                            ),
                          ),
                        ),
                        bottomTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            reservedSize: 26,
                            getTitlesWidget: (valeur, meta) {
                              final mois = valeur.toInt();
                              return Padding(
                                padding: const EdgeInsets.only(top: 6),
                                child: Text(
                                  _initialesMois[mois - 1],
                                  style: styleAxe.copyWith(
                                    fontWeight: FontWeight.w700,
                                    color: scheme.primary,
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                      // Valeur exacte au toucher ou au survol d'une barre.
                      barTouchData: BarTouchData(
                        touchTooltipData: BarTouchTooltipData(
                          fitInsideHorizontally: true,
                          fitInsideVertically: true,
                          getTooltipColor: (_) => scheme.inverseSurface,
                          getTooltipItem:
                              (groupe, indexGroupe, barre, indexBarre) =>
                                  BarTooltipItem(
                                    '${_moisCourts[groupe.x - 1]} : '
                                    '${barre.toY.toStringAsFixed(0)} kWh',
                                    const TextStyle(color: Colors.white),
                                  ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}