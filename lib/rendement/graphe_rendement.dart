import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

/// Gains cumulés moins le coût net : la courbe passe par 0 au retour sur
/// investissement.
class GrapheRendement extends StatelessWidget {
  final List<double> cumuls; // gains cumulés, fin de chaque année
  final double cout;

  const GrapheRendement({super.key, required this.cumuls, required this.cout});

  @override
  Widget build(BuildContext context) {
    if (cumuls.isEmpty) return const SizedBox.shrink();

    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final styleAxe = theme.textTheme.labelMedium!
        .copyWith(color: scheme.onSurfaceVariant);

    // Point 0 = investissement initial (-coût), puis cumul net année par année.
    final points = <FlSpot>[
      FlSpot(0, -cout),
      for (var i = 0; i < cumuls.length; i++)
        FlSpot((i + 1).toDouble(), cumuls[i] - cout),
    ];

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // En-tête de la carte graphique.
            Text(
              'Bilan cumulé (gains - coût)',
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: 2),
            Text(
              'Évolution nette en € sur ${cumuls.length} ans',
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 16),

            SizedBox(
              height: 220,
              child: LineChart(
                LineChartData(
                  minX: 0,
                  maxX: cumuls.length.toDouble(),
                  gridData: FlGridData(
                    drawVerticalLine: false,
                    getDrawingHorizontalLine: (_) => FlLine(
                      color: scheme.outlineVariant,
                      strokeWidth: 1,
                      dashArray: const [3, 3],
                    ),
                  ),
                  borderData: FlBorderData(show: false),
                  titlesData: FlTitlesData(
                    topTitles: const AxisTitles(),
                    rightTitles: const AxisTitles(),
                    bottomTitles: AxisTitles(
                      axisNameWidget: Text('Années', style: styleAxe),
                      sideTitles: SideTitles(
                        showTitles: true,
                        interval: 5,
                        getTitlesWidget: (v, _) => Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(v.toInt().toString(), style: styleAxe),
                        ),
                      ),
                    ),
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 52,
                        getTitlesWidget: (v, meta) => Text(
                          meta.formattedValue,
                          style: styleAxe.copyWith(fontSize: 10.5),
                        ),
                      ),
                    ),
                  ),
                  // Ligne à 0 : seuil d'amortissement de l'installation.
                  extraLinesData: ExtraLinesData(
                    horizontalLines: [
                      HorizontalLine(
                        y: 0,
                        color: scheme.outline,
                        strokeWidth: 1.2,
                      ),
                    ],
                  ),
                  // Infobulle sombre au toucher, harmonisée avec les autres graphes.
                  lineTouchData: LineTouchData(
                    touchTooltipData: LineTouchTooltipData(
                      fitInsideHorizontally: true,
                      fitInsideVertically: true,
                      getTooltipColor: (_) => scheme.inverseSurface,
                      getTooltipItems: (spots) => spots.map((s) {
                        return LineTooltipItem(
                          'Année ${s.x.toInt()} : ${s.y.toStringAsFixed(0)} €',
                          const TextStyle(color: Colors.white),
                        );
                      }).toList(),
                    ),
                  ),
                  lineBarsData: [
                    LineChartBarData(
                      spots: points,
                      isCurved: false,
                      color: scheme.primary,
                      barWidth: 3,
                      dotData: const FlDotData(show: false),
                      belowBarData: BarAreaData(
                        show: true,
                        color: scheme.primary.withValues(alpha: 0.12),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}