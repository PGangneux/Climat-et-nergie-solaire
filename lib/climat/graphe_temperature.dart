import 'package:climat_et_energie_solaire/climat/calcul_climat.dart';
import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';

class GrapheTemperature extends StatelessWidget {
  final Map<int, double> temperatures;
  final List<int> annees;

  const GrapheTemperature({
    super.key,
    required this.temperatures,
    required this.annees,
  });

  @override
  Widget build(BuildContext context) {
    if (temperatures.isEmpty) {
      return const SizedBox(
        height: 300,
        child: Center(child: Text('Aucune température disponible')),
      );
    }

    final scheme = Theme.of(context).colorScheme;

    final spots = annees.map((annee) {
      return FlSpot(
        annee.toDouble(),
        temperatures[annee]!,
      );
    }).toList();

    final droiteTendance = calculerTendanceLineaire(
      temperatures: temperatures,
      annees: annees,
    );
    final tendance = droiteTendance == null
        ? const <FlSpot>[]
        : [
            FlSpot(droiteTendance.xDebut, droiteTendance.yDebut),
            FlSpot(droiteTendance.xFin, droiteTendance.yFin),
          ];

    final temperatureMin = temperatures.values.reduce(
      (a, b) => a < b ? a : b,
    );

    final temperatureMax = temperatures.values.reduce(
      (a, b) => a > b ? a : b,
    );

    return Padding(
      padding: const EdgeInsets.only(right: 20, left : 10),
      child: SizedBox(
        height: 300,
        child: LineChart(
          LineChartData(
            gridData: FlGridData(show: true),

            borderData: FlBorderData(show: false),

            titlesData: FlTitlesData(
              topTitles: const AxisTitles(
                sideTitles: SideTitles(showTitles: false),
              ),
              rightTitles: const AxisTitles(
                sideTitles: SideTitles(showTitles: false),
              ),

              bottomTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  interval: annees.length > 1
                      ? ((annees.last - annees.first) / 5)
                          .ceilToDouble()
                      : 1,
                  getTitlesWidget: (value, meta) {
                    return Text(value.toInt().toString());
                  },
                ),
              ),

              leftTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 45,
                  getTitlesWidget: (value, meta) {
                    return Text('${value.toStringAsFixed(1)}°');
                  },
                ),
              ),
            ),

            lineBarsData: [
              // Courbe des températures réelles
              LineChartBarData(
                spots: spots,
                isCurved: true,
                barWidth: 3,
                color: scheme.primary,
                dotData: FlDotData(
                  show: true,
                  getDotPainter: (spot, percent, barData, index) =>
                      FlDotCirclePainter(
                    radius: 3,
                    color: scheme.primary,
                    strokeWidth: 1.5,
                    strokeColor: scheme.surface,
                  ),
                ),

                // Pas de remplissage sous la courbe
                belowBarData: BarAreaData(show: false),
              ),

              // Droite de tendance
              if (tendance.isNotEmpty)
                LineChartBarData(
                  spots: tendance,
                  isCurved: false,
                  barWidth: 2,
                  color: scheme.tertiaryContainer,
                  dotData: FlDotData(show: false),
                  belowBarData: BarAreaData(show: false),
                ),
            ],

            minX: annees.first.toDouble(),
            maxX: annees.last.toDouble(),

            minY: temperatureMin - 1,
            maxY: temperatureMax + 1,
          ),
        ),
      ),
    );
  }
}