import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../core/data/behavioral_log_store.dart';
import '../../core/localization/app_localization.dart';
import '../widgets/glass_panel.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF000000), Color(0xFF0D1B2A)],
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 20),
                Text(
                  context.tr('dashboard').toUpperCase(),
                  style: Theme.of(context).textTheme.displayLarge?.copyWith(
                    fontSize: 32,
                    letterSpacing: 2,
                    color: Colors.cyanAccent,
                  ),
                ),
                const SizedBox(height: 30),
                StreamBuilder<void>(
                  stream: BehavioralLogStore.instance.watchLogs(),
                  builder: (context, _) {
                    return FutureBuilder(
                      future: BehavioralLogStore.instance.recent(limit: 8),
                      builder: (context, snapshot) {
                        final logs = snapshot.data ?? [];
                        final spots = logs.isEmpty
                            ? const [FlSpot(0, 0)]
                            : logs.reversed
                                  .toList()
                                  .asMap()
                                  .entries
                                  .map(
                                    (entry) => FlSpot(
                                      entry.key.toDouble(),
                                      entry.value.confidence * 10,
                                    ),
                                  )
                                  .toList();

                        return _buildGlassCard(
                          context,
                          title: context.tr('real_time_activity'),
                          child: SizedBox(
                            height: 200,
                            child: LineChart(
                              LineChartData(
                                minY: 0,
                                maxY: 10,
                                gridData: const FlGridData(show: false),
                                titlesData: const FlTitlesData(show: false),
                                borderData: FlBorderData(show: false),
                                lineBarsData: [
                                  LineChartBarData(
                                    spots: spots,
                                    isCurved: true,
                                    color: Colors.cyanAccent,
                                    barWidth: 3,
                                    dotData: const FlDotData(show: false),
                                    belowBarData: BarAreaData(
                                      show: true,
                                      color: Colors.cyanAccent.withValues(
                                        alpha: 0.1,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),
                const SizedBox(height: 20),
                StreamBuilder<void>(
                  stream: BehavioralLogStore.instance.watchLogs(),
                  builder: (context, _) {
                    return FutureBuilder(
                      future: Future.wait([
                        BehavioralLogStore.instance.averageConfidence(),
                        BehavioralLogStore.instance.anomalyCount(),
                      ]),
                      builder: (context, snapshot) {
                        final values = snapshot.data;
                        final confidence = values == null
                            ? 0.0
                            : values[0] as double;
                        final count = values == null ? 0 : values[1] as int;
                        final stability = ((1 - confidence * 0.18) * 100).clamp(
                          0,
                          100,
                        );

                        return Row(
                          children: [
                            Expanded(
                              child: _buildGlassCard(
                                context,
                                title: context.tr('stability'),
                                child: Center(
                                  child: Text(
                                    "${stability.toStringAsFixed(1)}%",
                                    style: const TextStyle(
                                      color: Colors.cyanAccent,
                                      fontSize: 24,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 20),
                            Expanded(
                              child: _buildGlassCard(
                                context,
                                title: context.tr('anomalies'),
                                child: Center(
                                  child: Text(
                                    "$count",
                                    style: const TextStyle(
                                      color: Colors.redAccent,
                                      fontSize: 24,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        );
                      },
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildGlassCard(
    BuildContext context, {
    required String title,
    required Widget child,
  }) {
    return GlassPanel(
      glow: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              color: Theme.of(
                context,
              ).colorScheme.onSurface.withValues(alpha: 0.7),
              fontSize: 14,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 15),
          child,
        ],
      ),
    );
  }
}
