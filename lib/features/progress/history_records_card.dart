import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/models/workout_set.dart';
import '../../core/utils/training_analytics.dart';
import 'progress_providers.dart';

class HistoryCoverageCard extends ConsumerWidget {
  final TimeRange range;
  final String? exerciseIds;
  const HistoryCoverageCard({super.key, required this.range, this.exerciseIds});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = exerciseIds == null
        ? trainingHistoryProvider(range)
        : exerciseRecordHistoryProvider((range: range, ids: exerciseIds!));
    final state = ref.watch(provider);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: state.when(
          loading: () => const Text('Cargando historial…'),
          error: (error, _) => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(historyError(error)),
              TextButton(
                onPressed: () => ref.invalidate(provider),
                child: const Text('Reintentar'),
              ),
            ],
          ),
          data: (history) => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                exerciseIds == null
                    ? '${history.sets.length} series y ${history.sessions.length} sesiones cargadas.'
                    : '${history.sets.length} series de este ejercicio cargadas.',
              ),
              Text(
                history.hasMore
                    ? 'Vista parcial: las estadísticas usan solo los registros cargados.'
                    : 'Se cargaron los registros disponibles del periodo.',
              ),
              const Text(
                'Un día sin registros no demuestra que faltaste al gimnasio.',
              ),
              if (history.pageError != null) Text(history.pageError!),
              if (history.hasMore)
                TextButton(
                  onPressed: history.loadingMore
                      ? null
                      : () => ref.read(provider.notifier).loadMore(),
                  child: Text(
                    history.loadingMore ? 'Cargando…' : 'Cargar otra página',
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Presenta cargas anotadas sin convertir placas, duplicar drops ni inventar PR.
class ExerciseRecordsCard extends ConsumerStatefulWidget {
  final String exercise;
  final TimeRange range;
  const ExerciseRecordsCard({
    super.key,
    required this.exercise,
    required this.range,
  });
  @override
  ConsumerState<ExerciseRecordsCard> createState() =>
      _ExerciseRecordsCardState();
}

class _ExerciseRecordsCardState extends ConsumerState<ExerciseRecordsCard> {
  String? _equipment;
  int _visible = 20;

  @override
  void didUpdateWidget(covariant ExerciseRecordsCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.exercise != widget.exercise ||
        oldWidget.range != widget.range) {
      _equipment = null;
      _visible = 20;
    }
  }

  String _contextKey(WorkoutSet set) =>
      '${set.context.gymId ?? 'sin_gimnasio'} / '
      '${set.equipmentId ?? set.context.toMap()['equipmentCandidateId'] ?? 'equipo_sin_confirmar'}';

  @override
  Widget build(BuildContext context) {
    final history = ref.watch(
      exerciseHistoryProvider((exercise: widget.exercise, range: widget.range)),
    );
    final query = ref.watch(
      exerciseQueryProvider((exercise: widget.exercise, range: widget.range)),
    );
    final contexts = history.map(_contextKey).toSet().toList()..sort();
    final filtered =
        history
            .where((s) => _equipment == null || _contextKey(s) == _equipment)
            .toList()
          ..sort((a, b) => b.fecha.compareTo(a.fecha));
    final comparable = filtered
        .where(TrainingAnalytics.eligibleForStrengthChart)
        .toList();
    final groups = comparable.map(TrainingAnalytics.comparisonGroup).toSet();
    final canEstimate =
        groups.length == 1 && (_equipment != null || contexts.length == 1);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.exercise,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            if (query != null)
              HistoryCoverageCard(range: widget.range, exerciseIds: query.ids),
            if (contexts.isNotEmpty) ...[
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                key: ValueKey('${widget.exercise}:${widget.range}:$_equipment'),
                initialValue: contexts.contains(_equipment) ? _equipment : null,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Gimnasio y equipo',
                ),
                items: [
                  const DropdownMenuItem(
                    value: null,
                    child: Text('Todos · solo registros'),
                  ),
                  for (final equipment in contexts)
                    DropdownMenuItem(
                      value: equipment,
                      child: Text(
                        _contextLabel(
                          history.firstWhere(
                            (s) => _contextKey(s) == equipment,
                          ),
                          contexts.indexOf(equipment) + 1,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
                onChanged: (value) => setState(() {
                  _equipment = value;
                  _visible = 20;
                }),
              ),
            ],
            const SizedBox(height: 12),
            if (canEstimate)
              Text(
                '1RM estimado: ${comparable.map((s) => estimar1RM(s.pesoLbs!, s.reps!)).reduce((a, b) => a > b ? a : b).toStringAsFixed(1)} lb. '
                'Solo series comparables verificadas de 1–12 repeticiones.',
              )
            else
              const Text(
                'Cargas registradas: el equipo y la carga deben estar '
                'verificados para comparar marcas o estimar 1RM.',
              ),
            if (canEstimate) _VerifiedStrengthChart(comparable),
            if (filtered.isEmpty)
              const Text('Sin series efectivas cargadas para este periodo.'),
            for (final set in filtered.take(_visible))
              ExpansionTile(
                tilePadding: EdgeInsets.zero,
                title: Text(_summary(set)),
                subtitle: Text(
                  '${TrainingAnalytics.dayOf(set).toIso8601String().substring(0, 10)} · '
                  '${_gymName(set.context.gymId)}',
                ),
                children: [
                  ListTile(
                    title: const Text('Detalle de la carga'),
                    subtitle: Text(_loadDetails(set)),
                  ),
                  if (set.ejercicioOriginal != null)
                    ListTile(
                      title: const Text('Nombre original'),
                      subtitle: Text(set.ejercicioOriginal!),
                    ),
                  if (set.notasOriginales != null)
                    ListTile(
                      title: const Text('Anotación original'),
                      subtitle: Text(set.notasOriginales!),
                    ),
                  if (set.ajusteTecnicoDolor != null)
                    ListTile(
                      title: const Text('Técnica y molestias'),
                      subtitle: Text(set.ajusteTecnicoDolor!),
                    ),
                ],
              ),
            if (filtered.length > _visible)
              TextButton(
                onPressed: () => setState(() => _visible += 20),
                child: const Text('Mostrar más series cargadas'),
              ),
          ],
        ),
      ),
    );
  }

  String _gymName(String? gym) =>
      const {'gym_v_five': 'Gym V-five', 'chteos': 'Gym Chteos'}[gym] ??
      'Gimnasio sin especificar';

  String _contextLabel(WorkoutSet set, int index) {
    final display = set.context.toMap()['equipmentDisplayName'];
    return '${_gymName(set.context.gymId)} · '
        '${display ?? 'Equipo pendiente de confirmar $index'}';
  }

  String _loadDetails(WorkoutSet set) {
    final load = set.context.toMap()['load'];
    if (load is! Map) return 'Solo se conserva la carga anotada.';
    final total = load['totalExternalLoadLbs'];
    final count = load['dumbbellCount'];
    final bar = load['barContributionLbs'];
    return [
      if (count != null) 'Mancuernas utilizadas: $count.',
      if (total != null) 'Carga externa derivada: $total lb.',
      if (bar != null) 'Contribución de la barra: $bar lb.',
      'Los valores anotados y los derivados se conservan por separado.',
    ].join(' ');
  }

  String _summary(WorkoutSet set) {
    final fields = set.context.toMap();
    final load = fields['load'];
    final rawUnit = load is Map ? load['recordedUnit'] ?? load['unit'] : 'lb';
    final unit =
        const {
          'lb': 'lb',
          'lbs': 'lb',
          'kg': 'kg',
          'plates': 'placas',
          'placas': 'placas',
          'bodyweight': 'peso corporal',
        }[rawUnit] ??
        'unidad sin confirmar';
    final weight = load is Map
        ? load['recordedValue'] ?? load['value'] ?? set.pesoLbs
        : set.pesoLbs;
    final segments = set.context.segments.length;
    final partials = set.context.segments.isEmpty
        ? 0
        : set.context.segments.first.toMap()['partialReps'] as num? ?? 0;
    final perHand = load is Map && load['perDumbbellLbs'] != null
        ? ' por mancuerna'
        : '';
    final assisted = set.context.assistanceReps ?? 0;
    return '${weight ?? '?'} $unit$perHand × '
        '${set.reps ?? '?'} rep'
        '${partials > 0 ? ' · $partials parciales' : ''}'
        '${assisted > 0 ? ' · $assisted asistidas incluidas' : ''}'
        '${segments > 1 ? ' · ${segments - 1} descensos' : ''}'
        '${set.actualRpe == null ? '' : ' · RPE ${set.actualRpe}'}';
  }
}

class _VerifiedStrengthChart extends StatelessWidget {
  final List<WorkoutSet> sets;
  const _VerifiedStrengthChart(this.sets);

  @override
  Widget build(BuildContext context) {
    final byDay = <DateTime, List<WorkoutSet>>{};
    for (final set in sets) {
      byDay.putIfAbsent(TrainingAnalytics.dayOf(set), () => []).add(set);
    }
    final days = byDay.keys.toList()..sort();
    final weights = <FlSpot>[];
    final estimates = <FlSpot>[];
    for (var i = 0; i < days.length; i++) {
      final records = byDay[days[i]]!;
      weights.add(
        FlSpot(
          i.toDouble(),
          records.map((s) => s.pesoLbs!).reduce((a, b) => a > b ? a : b),
        ),
      );
      estimates.add(
        FlSpot(
          i.toDouble(),
          records
              .map((s) => estimar1RM(s.pesoLbs!, s.reps!))
              .reduce((a, b) => a > b ? a : b),
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 12),
        const Text('Carga registrada (verde) · 1RM estimado (azul) · lb'),
        const SizedBox(height: 12),
        SizedBox(
          height: 210,
          child: LineChart(
            LineChartData(
              minX: 0,
              maxX: days.length > 1 ? (days.length - 1).toDouble() : 1,
              minY: 0,
              lineBarsData: [
                LineChartBarData(
                  spots: weights,
                  color: Colors.green,
                  dotData: const FlDotData(show: true),
                ),
                LineChartBarData(
                  spots: estimates,
                  color: Colors.blue,
                  dotData: const FlDotData(show: true),
                ),
              ],
              titlesData: FlTitlesData(
                topTitles: const AxisTitles(
                  sideTitles: SideTitles(showTitles: false),
                ),
                rightTitles: const AxisTitles(
                  sideTitles: SideTitles(showTitles: false),
                ),
                leftTitles: const AxisTitles(
                  sideTitles: SideTitles(showTitles: true, reservedSize: 44),
                ),
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 32,
                    interval: days.length > 6
                        ? (days.length / 5).ceilToDouble()
                        : 1,
                    getTitlesWidget: (value, _) {
                      final index = value.round();
                      if (index < 0 || index >= days.length) {
                        return const SizedBox.shrink();
                      }
                      final day = days[index];
                      return Text(
                        '${day.day}/${day.month}',
                        style: const TextStyle(fontSize: 10),
                      );
                    },
                  ),
                ),
              ),
              borderData: FlBorderData(show: false),
            ),
          ),
        ),
      ],
    );
  }
}
