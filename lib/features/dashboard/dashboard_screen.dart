import 'package:looksmuxcle/core/theme/app_icons.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/training_advisor.dart';
import '../../shared/widgets/muscle_body_view.dart';
import 'dashboard_providers.dart';
import '../body_weight/body_weight_providers.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncWeight = ref.watch(latestBodyWeightProvider);
    final weight = asyncWeight.isLoading || asyncWeight.hasError
        ? null
        : asyncWeight.asData?.value;
    final weeklyLoads = ref.watch(weeklyLoadProvider);
    final totalVolume = ref.watch(weeklyTotalVolumeProvider);
    final workoutCount = ref.watch(weeklyWorkoutCountProvider);

    final sortedGroups = weeklyLoads.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    final recovery = ref.watch(recoveryScoreProvider);
    final tips = ref.watch(trainingTipsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Resumen')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _KpiRow(
            weight: weight?.pesoCorporalLbs,
            weightDate: weight?.formattedDate,
            legacyWeight: weight?.collection == 'dailyLogs',
            totalVolume: totalVolume,
            workoutCount: workoutCount,
          ),
          if (asyncWeight.hasError)
            const Text(
              'No se pudo cargar el peso. Revisa Progreso para reintentar.',
            ),
          const SizedBox(height: 16),
          _RecoveryCard(score: recovery),
          const SizedBox(height: 16),
          if (tips.isNotEmpty) ...[
            for (final tip in tips) ...[
              _TipCard(tip: tip),
              const SizedBox(height: 8),
            ],
          ],
          const SizedBox(height: 16),
          Text(
            'Carga semanal por grupo',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          for (final entry in sortedGroups) ...[
            _LoadRow(grupo: entry.key, carga: entry.value),
            const SizedBox(height: 4),
          ],
          if (sortedGroups.isEmpty)
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'No hay datos esta semana',
                style: TextStyle(color: Colors.grey),
              ),
            ),
          const SizedBox(height: 16),
          Text(
            'Mapa corporal de carga semanal',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          MuscleBodyView(valores: weeklyLoads, colorFor: stoplightCargaSemanal),
          const SizedBox(height: 20),
          Text(
            'Gráfico de carga semanal',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          SizedBox(height: 200, child: _WeeklyBarChart(loads: weeklyLoads)),
        ],
      ),
    );
  }
}

class _KpiRow extends StatelessWidget {
  final double? weight;
  final String? weightDate;
  final bool legacyWeight;
  final double totalVolume;
  final int workoutCount;

  const _KpiRow({
    required this.weight,
    this.weightDate,
    this.legacyWeight = false,
    required this.totalVolume,
    required this.workoutCount,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _KpiCard(
            label: legacyWeight
                ? 'Último peso en registro diario'
                : 'Último peso cargado',
            value: weight != null ? '${weight!.toStringAsFixed(2)} lb' : '---',
            detail: weightDate,
            icon: AppIcons.weight,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _KpiCard(
            label: 'Vol. semanal',
            value: totalVolume.toStringAsFixed(1),
            icon: AppIcons.progress,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _KpiCard(
            label: 'Entrenos',
            value: '$workoutCount',
            icon: AppIcons.workout,
          ),
        ),
      ],
    );
  }
}

class _KpiCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final String? detail;

  const _KpiCard({
    required this.label,
    required this.value,
    required this.icon,
    this.detail,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            Icon(icon, size: 24, color: Theme.of(context).colorScheme.primary),
            const SizedBox(height: 8),
            Text(
              value,
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
            ),
            Text(
              label,
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: Colors.grey),
            ),
            if (detail != null)
              Text(detail!, style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
      ),
    );
  }
}

class _LoadRow extends StatelessWidget {
  final String grupo;
  final double carga;

  const _LoadRow({required this.grupo, required this.carga});

  Color _color() => stoplightCargaSemanal(carga);

  double _fillFraction() {
    const maxCarga = 12.0;
    return (carga / maxCarga).clamp(0, 1);
  }

  @override
  Widget build(BuildContext context) {
    final color = _color();
    return Card(
      color: color.withValues(alpha: 0.1),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Row(
          children: [
            SizedBox(
              width: 120,
              child: Text(
                grupo,
                style: const TextStyle(fontWeight: FontWeight.w500),
              ),
            ),
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: _fillFraction(),
                  backgroundColor: Colors.grey.withValues(alpha: 0.2),
                  color: color,
                  minHeight: 12,
                ),
              ),
            ),
            const SizedBox(width: 12),
            SizedBox(
              width: 40,
              child: Text(
                carga.toStringAsFixed(1),
                textAlign: TextAlign.right,
                style: TextStyle(fontWeight: FontWeight.bold, color: color),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _WeeklyBarChart extends StatelessWidget {
  final Map<String, double> loads;

  const _WeeklyBarChart({required this.loads});

  @override
  Widget build(BuildContext context) {
    if (loads.isEmpty) {
      return const Center(child: Text('Sin datos'));
    }

    final entries = loads.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    final maxLoad = loads.values.reduce((a, b) => a > b ? a : b);
    final chartMaxY = maxLoad <= 0 ? 4.0 : (maxLoad * 1.15).ceilToDouble();

    return BarChart(
      BarChartData(
        alignment: BarChartAlignment.spaceAround,
        maxY: chartMaxY,
        barTouchData: BarTouchData(
          touchTooltipData: BarTouchTooltipData(
            getTooltipItem: (group, i, rod, _) {
              return BarTooltipItem(
                '${entries[i].key}\n${rod.toY.toStringAsFixed(1)}',
                const TextStyle(color: Colors.white, fontSize: 12),
              );
            },
          ),
        ),
        titlesData: FlTitlesData(
          leftTitles: AxisTitles(
            sideTitles: SideTitles(showTitles: true, reservedSize: 28),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 28,
              getTitlesWidget: (value, meta) {
                final idx = value.toInt();
                if (idx < 0 || idx >= entries.length) {
                  return const SizedBox.shrink();
                }
                return Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    entries[idx].key.substring(0, 1).toUpperCase(),
                    style: const TextStyle(fontSize: 10),
                  ),
                );
              },
            ),
          ),
          topTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          rightTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
        ),
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          horizontalInterval: 2,
        ),
        borderData: FlBorderData(show: false),
        barGroups: entries.asMap().entries.map((e) {
          final color = _barColor(e.value.value);
          return BarChartGroupData(
            x: e.key,
            barRods: [
              BarChartRodData(
                toY: e.value.value,
                color: color,
                width: 16,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(4),
                ),
              ),
            ],
          );
        }).toList(),
      ),
    );
  }

  Color _barColor(double carga) => stoplightCargaSemanal(carga);
}

class _RecoveryCard extends StatelessWidget {
  final double score;
  const _RecoveryCard({required this.score});

  @override
  Widget build(BuildContext context) {
    final color = score >= 70
        ? AppColors.verde
        : score >= 40
        ? AppColors.amarillo
        : AppColors.rojo;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            SizedBox(
              width: 64,
              height: 64,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  SizedBox(
                    width: 64,
                    height: 64,
                    child: CircularProgressIndicator(
                      value: score / 100,
                      strokeWidth: 6,
                      backgroundColor: Colors.grey.withValues(alpha: 0.2),
                      color: color,
                    ),
                  ),
                  Text(
                    '${score.toInt()}%',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: color,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Recuperación general',
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    score >= 70
                        ? 'Buena recuperación. Es buen momento para entrenar intenso.'
                        : score >= 40
                        ? 'Recuperación media. Cuida el volumen e intensidad.'
                        : 'Recuperación baja. Prioriza descanso, sueño y nutrición.',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey.withValues(alpha: 0.8),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TipCard extends StatelessWidget {
  final TrainingTip tip;
  const _TipCard({required this.tip});

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Colors.blue.withValues(alpha: 0.08),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(tip.icon ?? '💡', style: const TextStyle(fontSize: 18)),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    tip.title,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    tip.message,
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey.withValues(alpha: 0.8),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
