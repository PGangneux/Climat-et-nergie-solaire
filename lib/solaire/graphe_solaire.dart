import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';

/// Diagramme en barres de la production mensuelle (kWh).
class GrapheSolaire extends StatelessWidget {
  /// Clé 1 = janvier ... 12 = décembre, valeur en kWh.
  final Map<int, double> production;

  const GrapheSolaire({
    super.key,
    required this.production,
  });

  static const List<String> _moisCourts = [
    'Jan', 'Fév', 'Mar', 'Avr', 'Mai', 'Juin',
    'Juil', 'Août', 'Sep', 'Oct', 'Nov', 'Déc',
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
    if (production.isEmpty) {
      return const SizedBox(
        height: 300,
        child: Center(child: Text('Remplir le formulaire')),
      );
    }

    final theme = Theme.of(context);
    final styleAxe = theme.textTheme.labelSmall!
        .copyWith(color: theme.colorScheme.onSurfaceVariant);

    final maximum = production.values.fold(0.0, math.max);
    final pas = _pas(maximum);
    final maxY = maximum <= 0 ? pas : (maximum / pas).ceil() * pas;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const SizedBox(height: 16),
        Text('Production mensuelle (kWh)', style: theme.textTheme.titleSmall),
        const SizedBox(height: 12),
        SizedBox(
          height: 300,
          child: LayoutBuilder(
            builder: (context, contraintes) {
              // La largeur des barres suit celle de l'écran.
              final largeur =
                  (contraintes.maxWidth / 12 * 0.6).clamp(6.0, 24.0);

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
                            color: theme.colorScheme.primary,
                            borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(4),
                            ),
                          ),
                        ],
                      ),
                  ],
                  gridData: FlGridData(
                    drawVerticalLine: false,
                    horizontalInterval: pas,
                    getDrawingHorizontalLine: (_) => FlLine(
                      color: theme.colorScheme.outlineVariant,
                      strokeWidth: 1,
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
                        reservedSize: 48,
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
                        reservedSize: 28,
                        getTitlesWidget: (valeur, meta) => Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(
                            _moisCourts[valeur.toInt() - 1],
                            style: styleAxe,
                          ),
                        ),
                      ),
                    ),
                  ),
                  // Valeur exacte au toucher ou au survol d'une barre.
                  barTouchData: BarTouchData(
                    touchTooltipData: BarTouchTooltipData(
                      fitInsideHorizontally: true,
                      fitInsideVertically: true,
                      getTooltipItem: (groupe, indexGroupe, barre, indexBarre) =>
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
    );
  }
}