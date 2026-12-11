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
    final couleur = Theme.of(context).colorScheme;
    final points = <FlSpot>[
      FlSpot(0, -cout),
      for (var i = 0; i < cumuls.length; i++)
        FlSpot((i + 1).toDouble(), cumuls[i] - cout),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Bilan cumulé (gains - coût), en €',
            style: Theme.of(context).textTheme.titleSmall),
        const SizedBox(height: 8),
        SizedBox(
          height: 220,
          child: LineChart(
            LineChartData(
              minX: 0,
              maxX: cumuls.length.toDouble(),
              gridData: const FlGridData(show: true),
              borderData: FlBorderData(show: false),
              titlesData: FlTitlesData(
                topTitles: const AxisTitles(),
                rightTitles: const AxisTitles(),
                bottomTitles: AxisTitles(
                  axisNameWidget: const Text('années'),
                  sideTitles: SideTitles(
                    showTitles: true,
                    interval: 5,
                    getTitlesWidget: (v, _) => Text(v.toInt().toString()),
                  ),
                ),
                leftTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 52,
                    getTitlesWidget: (v, meta) => Text(
                      meta.formattedValue,
                      style: const TextStyle(fontSize: 10),
                    ),
                  ),
                ),
              ),
              // Ligne à 0 : coût entièrement amorti.
              extraLinesData: ExtraLinesData(horizontalLines: [
                HorizontalLine(y: 0, color: couleur.outline, strokeWidth: 1),
              ]),
              lineBarsData: [
                LineChartBarData(
                  spots: points,
                  isCurved: false,
                  color: couleur.primary,
                  barWidth: 3,
                  dotData: const FlDotData(show: false),
                  belowBarData: BarAreaData(
                    show: true,
                    color: couleur.primary.withValues(alpha: 0.12),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}