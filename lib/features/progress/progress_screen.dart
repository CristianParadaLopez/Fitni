import 'package:looksmuxcle/core/theme/app_icons.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/app_colors.dart';
import 'progress_providers.dart';
import 'history_records_card.dart';
import '../body_weight/body_weight_widgets.dart';

class ProgressScreen extends ConsumerStatefulWidget {
  const ProgressScreen({super.key});

  @override
  ConsumerState<ProgressScreen> createState() => _ProgressScreenState();
}

class _ProgressScreenState extends ConsumerState<ProgressScreen> {
  TimeRange _range = TimeRange.quarter;
  String? _selectedExercise;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Progreso')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _TimeRangeSelector(
            selected: _range,
            onChanged: (r) => setState(() => _range = r),
          ),
          const SizedBox(height: 20),
          HistoryCoverageCard(range: _range),
          const SizedBox(height: 16),
          BodyWeightHistoryCard(range: _range),
          const SizedBox(height: 24),
          _VolumeSection(range: _range),
          const SizedBox(height: 24),
          _ExerciseSection(
            range: _range,
            selectedExercise: _selectedExercise,
            onExerciseChanged: (e) => setState(() => _selectedExercise = e),
          ),
          if (_selectedExercise != null) ...[
            const SizedBox(height: 24),
            ExerciseRecordsCard(exercise: _selectedExercise!, range: _range),
          ],
          const SizedBox(height: 24),
          _MuscleVolumeSection(range: _range),
          const SizedBox(height: 24),
          _ConsistencySection(range: _range),
          const SizedBox(height: 32),
        ],
      ),
    );
  }
}

class _TimeRangeSelector extends StatelessWidget {
  final TimeRange selected;
  final ValueChanged<TimeRange> onChanged;

  const _TimeRangeSelector({required this.selected, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    const labels = {
      TimeRange.month: '1M',
      TimeRange.quarter: '3M',
      TimeRange.halfYear: '6M',
      TimeRange.year: '1A',
      TimeRange.all: 'Todo',
    };
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: TimeRange.values.map((r) {
          final isSelected = r == selected;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: FilterChip(
              label: Text(labels[r]!),
              selected: isSelected,
              onSelected: (_) => onChanged(r),
            ),
          );
        }).toList(),
      ),
    );
  }
}

double _labelInterval(int count) {
  if (count <= 7) return 1;
  if (count <= 14) return 2;
  if (count <= 30) return 5;
  if (count <= 90) return 10;
  if (count <= 180) return 20;
  return 30;
}

class _StatChip extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  const _StatChip(this.label, this.value, this.color);

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 8),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: color,
                fontSize: 13,
              ),
            ),
            Text(
              label,
              style: const TextStyle(fontSize: 10, color: Colors.grey),
            ),
          ],
        ),
      ),
    );
  }
}

class _VolumeSection extends ConsumerWidget {
  final TimeRange range;
  const _VolumeSection({required this.range});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final weekly = ref.watch(weeklyVolumeProvider(range));
    if (weekly.isEmpty) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              Text(
                'Series efectivas por semana',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              const Text(
                'Sin datos de entrenos',
                style: TextStyle(color: Colors.grey),
              ),
            ],
          ),
        ),
      );
    }

    final volumes = weekly.map((e) => e.value).toList();
    final maxV = volumes.reduce((a, b) => a > b ? a : b);
    final avg = volumes.fold(0.0, (a, b) => a + b) / volumes.length;
    final chartMaxY = maxV <= 0 ? 4.0 : (maxV * 1.15).ceilToDouble();
    final labelStep = _labelInterval(weekly.length).round();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Series efectivas por semana',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                _StatChip('Promedio', avg.toStringAsFixed(1), AppColors.verde),
                const SizedBox(width: 8),
                _StatChip('Máx', maxV.toStringAsFixed(1), AppColors.amarillo),
              ],
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 200,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final chartWidth = weekly.length <= 12
                      ? constraints.maxWidth
                      : weekly.length * 28.0;
                  return SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: SizedBox(
                      width: chartWidth,
                      child: BarChart(
                        BarChartData(
                          alignment: BarChartAlignment.spaceAround,
                          maxY: chartMaxY,
                          barGroups: weekly
                              .asMap()
                              .entries
                              .map(
                                (e) => BarChartGroupData(
                                  x: e.key,
                                  barRods: [
                                    BarChartRodData(
                                      toY: e.value.value,
                                      color: AppColors.verde,
                                      width: 12,
                                      borderRadius: const BorderRadius.vertical(
                                        top: Radius.circular(4),
                                      ),
                                    ),
                                  ],
                                ),
                              )
                              .toList(),
                          titlesData: FlTitlesData(
                            bottomTitles: AxisTitles(
                              sideTitles: SideTitles(
                                showTitles: true,
                                reservedSize: 28,
                                interval: labelStep.toDouble(),
                                getTitlesWidget: (v, _) {
                                  final i = v.toInt();
                                  if (i < 0 || i >= weekly.length) {
                                    return const SizedBox.shrink();
                                  }
                                  final w = weekly[i].key;
                                  return Padding(
                                    padding: const EdgeInsets.only(top: 4),
                                    child: Text(
                                      '${w.month}/${w.day}',
                                      style: const TextStyle(fontSize: 8),
                                    ),
                                  );
                                },
                              ),
                            ),
                            leftTitles: AxisTitles(
                              sideTitles: SideTitles(
                                showTitles: true,
                                reservedSize: 32,
                                getTitlesWidget: (v, _) => Text(
                                  '${v.toInt()}',
                                  style: const TextStyle(fontSize: 10),
                                ),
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
                          ),
                          borderData: FlBorderData(show: false),
                          barTouchData: BarTouchData(
                            touchTooltipData: BarTouchTooltipData(
                              getTooltipItem: (group, i, rod, _) {
                                final idx = group.x;
                                if (idx < 0 || idx >= weekly.length) {
                                  return null;
                                }
                                final w = weekly[idx].key;
                                return BarTooltipItem(
                                  '${w.month}/${w.day}\n${rod.toY.toStringAsFixed(1)}',
                                  const TextStyle(color: Colors.white),
                                );
                              },
                            ),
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

class _ExerciseSection extends ConsumerWidget {
  final TimeRange range;
  final String? selectedExercise;
  final ValueChanged<String?> onExerciseChanged;

  const _ExerciseSection({
    required this.range,
    required this.selectedExercise,
    required this.onExerciseChanged,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final exercises = ref.watch(exerciseListProvider);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Progreso por Ejercicio',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              isExpanded: true,
              initialValue: selectedExercise,
              decoration: const InputDecoration(
                border: OutlineInputBorder(),
                labelText: 'Seleccionar ejercicio',
                isDense: true,
              ),
              items: exercises
                  .map(
                    (e) => DropdownMenuItem(
                      value: e,
                      child: Text(
                        e,
                        style: const TextStyle(fontSize: 14),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  )
                  .toList(),
              onChanged: onExerciseChanged,
            ),
          ],
        ),
      ),
    );
  }
}

class _MuscleVolumeSection extends ConsumerWidget {
  final TimeRange range;
  const _MuscleVolumeSection({required this.range});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final volumes = ref.watch(muscleVolumeProvider(range));
    if (volumes.isEmpty) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              Text(
                'Series efectivas por músculo',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              const Text('Sin datos', style: TextStyle(color: Colors.grey)),
            ],
          ),
        ),
      );
    }

    final sorted = volumes.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final maxV = sorted.first.value;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Series efectivas por músculo',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 12),
            for (final entry in sorted) ...[
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        SizedBox(
                          width: 110,
                          child: Text(
                            _nombreMusculo(entry.key),
                            style: const TextStyle(fontSize: 12),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Expanded(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: LinearProgressIndicator(
                              value: maxV > 0
                                  ? (entry.value / maxV).clamp(0, 1)
                                  : 0,
                              backgroundColor: Colors.grey.withValues(
                                alpha: 0.2,
                              ),
                              color: _muscleColor(entry.key),
                              minHeight: 10,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        SizedBox(
                          width: 36,
                          child: Text(
                            entry.value.toStringAsFixed(1),
                            textAlign: TextAlign.right,
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Color _muscleColor(String grupo) {
    final lower = grupo.toLowerCase();
    if (lower == 'pectoral' ||
        lower == 'deltoides anterior' ||
        lower == 'triceps') {
      return const Color(0xFFE53935);
    }
    if (lower == 'espalda' || lower == 'trapecios' || lower == 'lumbares') {
      return const Color(0xFF1E88E5);
    }
    if (lower == 'cuadriceps' ||
        lower == 'isquiosurales' ||
        lower == 'gluteo' ||
        lower == 'aductores' ||
        lower == 'abductores') {
      return const Color(0xFF8E24AA);
    }
    if (lower == 'biceps' || lower == 'antebrazos') {
      return const Color(0xFFFF6F00);
    }
    if (lower == 'abdominales') return const Color(0xFF00ACC1);
    if (lower == 'cuello') return const Color(0xFF6D4C41);
    if (lower.contains('deltoides')) return const Color(0xFFF4511E);
    return Colors.grey;
  }

  String _nombreMusculo(String grupo) {
    const nombres = {
      'Pectoral': 'Pectoral',
      'Espalda': 'Espalda',
      'Trapecios': 'Trapecios',
      'Lumbares': 'Lumbares',
      'Cuadriceps': 'Cuádriceps',
      'Isquiosurales': 'Isquiosurales',
      'Gluteo': 'Glúteo',
      'Glúteo': 'Glúteo',
      'Aductores': 'Aductores',
      'Abductores': 'Abductores',
      'Deltoides Anterior': 'Del. Anterior',
      'Deltoides Lateral': 'Del. Lateral',
      'Deltoides Posterior': 'Del. Posterior',
      'Biceps': 'Bíceps',
      'Bíceps': 'Bíceps',
      'Triceps': 'Tríceps',
      'Tríceps': 'Tríceps',
      'Antebrazos': 'Antebrazos',
      'Gemelos': 'Gemelos',
      'Abdominales': 'Abdominales',
      'Cuello': 'Cuello',
    };
    return nombres[grupo] ?? grupo;
  }
}

class _ConsistencySection extends ConsumerWidget {
  final TimeRange range;
  const _ConsistencySection({required this.range});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(consistencyProvider(range));
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Constancia', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 12),
            Row(
              children: [
                _ConsistencyCard(
                  icon: AppIcons.fire,
                  value: '${data.streak}',
                  label: 'Racha actual',
                  color: data.streak >= 5 ? AppColors.rojo : AppColors.amarillo,
                ),
                const SizedBox(width: 8),
                _ConsistencyCard(
                  icon: AppIcons.calendar,
                  value: '${data.thisWeekCount}/7',
                  label: 'Esta semana',
                  color: AppColors.verde,
                ),
                const SizedBox(width: 8),
                _ConsistencyCard(
                  icon: AppIcons.workout,
                  value: '${data.totalSets}',
                  label: 'Series totales',
                  color: AppColors.verde,
                ),
                const SizedBox(width: 8),
                _ConsistencyCard(
                  icon: AppIcons.noTraining,
                  value: '${data.longestBreakDays}',
                  label: 'Días sin registros',
                  color: data.longestBreakDays >= 14
                      ? AppColors.rojo
                      : AppColors.amarillo,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ConsistencyCard extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;
  final Color color;
  const _ConsistencyCard({
    required this.icon,
    required this.value,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 22),
            const SizedBox(height: 4),
            Text(
              value,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: color,
                fontSize: 18,
              ),
            ),
            Text(
              label,
              style: const TextStyle(fontSize: 10, color: Colors.grey),
            ),
          ],
        ),
      ),
    );
  }
}
