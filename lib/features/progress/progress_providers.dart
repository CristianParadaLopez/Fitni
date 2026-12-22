import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/models/workout_set.dart';
import '../../core/utils/exercise_normalizer.dart';
import '../../core/utils/training_analytics.dart';
import '../../core/data/exercise_record_ids.dart';
import 'training_history_provider.dart';
export 'training_history_provider.dart';
import '../workout/workout_providers.dart';

DateTime _cutoff(TimeRange range) => historyCutoff(range);

DateTime _weekStart(DateTime d) {
  final date = DateTime(d.year, d.month, d.day);
  return date.subtract(Duration(days: date.weekday - 1));
}

final workoutSetsForRangeProvider =
    Provider.family<AsyncValue<List<WorkoutSet>>, TimeRange>(
      (ref, range) => ref
          .watch(trainingHistoryProvider(range))
          .whenData((history) => history.sets),
    );

final weeklyVolumeProvider =
    Provider.family<List<MapEntry<DateTime, double>>, TimeRange>((ref, range) {
      final sets =
          ref.watch(workoutSetsForRangeProvider(range)).asData?.value ?? [];
      final cutoff = _cutoff(range);
      final weekly = TrainingAnalytics.weeklySets(
        sets.where((s) => s.fecha.isAfter(cutoff)),
      );
      return weekly.entries.map((e) => MapEntry(e.key, e.value)).toList()
        ..sort((a, b) => a.key.compareTo(b.key));
    });

final exerciseListProvider = Provider<List<String>>((ref) {
  return ref.watch(allExercisesProvider);
});

typedef ExerciseSelection = ({String exercise, TimeRange range});
final exerciseQueryProvider =
    Provider.family<({TimeRange range, String ids})?, ExerciseSelection>((
      ref,
      selection,
    ) {
      final entries = ref.watch(exerciseCatalogProvider).asData?.value ?? [];
      final identities = entries
          .where((entry) => entry.nombre == selection.exercise)
          .map((entry) => entry.exerciseDefinitionId)
          .whereType<String>()
          .toSet();
      if (identities.isEmpty) return null;
      identities.addAll(
        exerciseRecordIds.entries
            .where((entry) => identities.contains(entry.value))
            .map((entry) => entry.key)
            .toList(),
      );
      final sorted = identities.toList()..sort();
      return (range: selection.range, ids: sorted.join(','));
    });

final exerciseHistoryProvider =
    Provider.family<List<WorkoutSet>, ExerciseSelection>((ref, selection) {
      final scope = ref.watch(exerciseQueryProvider(selection));
      final loaded =
          ref
              .watch(workoutSetsForRangeProvider(selection.range))
              .asData
              ?.value ??
          [];
      final scoped = scope == null
          ? const <WorkoutSet>[]
          : ref
                    .watch(exerciseRecordHistoryProvider(scope))
                    .asData
                    ?.value
                    .sets ??
                [];
      final matching = scope == null
          ? loaded.where(
              (s) =>
                  (s.ejercicioCanonico ??
                      ExerciseNormalizer.canonicalName(s.ejercicio)) ==
                  selection.exercise,
            )
          : [
              ...scoped,
              ...loaded.where(
                (s) =>
                    s.exerciseDefinitionId == null &&
                    (s.ejercicioCanonico ??
                            ExerciseNormalizer.canonicalName(s.ejercicio)) ==
                        selection.exercise,
              ),
            ];
      return {
        for (final set in matching.where(TrainingAnalytics.isWorkingSet))
          set.id: set,
      }.values.toList()..sort((a, b) => a.fecha.compareTo(b.fecha));
    });

double estimar1RM(double peso, int reps) {
  if (reps <= 0) return peso;
  if (reps == 1) return peso;
  return peso * (1 + reps / 30);
}

final muscleVolumeProvider = Provider.family<Map<String, double>, TimeRange>((
  ref,
  range,
) {
  final sets =
      ref.watch(workoutSetsForRangeProvider(range)).asData?.value ?? [];
  final cutoff = _cutoff(range);
  final volumes = TrainingAnalytics.muscleSets(
    sets.where((s) => s.fecha.isAfter(cutoff)),
  );
  return volumes;
});

final consistencyProvider = Provider.family<_ConsistencyData, TimeRange>((
  ref,
  range,
) {
  final sets =
      ref.watch(workoutSetsForRangeProvider(range)).asData?.value ?? [];
  final cutoff = _cutoff(range);
  final filtered = sets.where((s) => s.fecha.isAfter(cutoff)).toList();
  final sessions =
      ref.watch(trainingHistoryProvider(range)).asData?.value.sessions ?? [];
  final workoutDays = TrainingAnalytics.attendance(filtered, sessions);

  final today = DateTime.now();
  final todayDate = DateTime(today.year, today.month, today.day);
  int streak = 0;
  var check = workoutDays.contains(todayDate)
      ? todayDate
      : todayDate.subtract(const Duration(days: 1));
  while (workoutDays.any((d) => d == check)) {
    streak++;
    check = check.subtract(const Duration(days: 1));
  }

  var longestBreakDays = 0;
  for (var i = 1; i < workoutDays.length; i++) {
    final gap = workoutDays[i].difference(workoutDays[i - 1]).inDays - 1;
    if (gap > longestBreakDays) longestBreakDays = gap;
  }

  final weekStart = _weekStart(today);
  final thisWeekCount = workoutDays
      .where(
        (d) =>
            d.isAfter(weekStart.subtract(const Duration(days: 1))) &&
            d.isBefore(weekStart.add(const Duration(days: 7))),
      )
      .length;

  return _ConsistencyData(
    streak: streak,
    thisWeekCount: thisWeekCount,
    totalDays: workoutDays.length,
    workoutDays: workoutDays,
    totalSets: filtered.where(TrainingAnalytics.isPhysicalSet).length,
    dateCount: filtered.fold<int>(
      0,
      (totalRepetitions, s) => totalRepetitions + (s.reps ?? 0),
    ),
    longestBreakDays: longestBreakDays,
  );
});

class _ConsistencyData {
  final int streak;
  final int thisWeekCount;
  final int totalDays;
  final List<DateTime> workoutDays;
  final int totalSets;
  final int dateCount;
  final int longestBreakDays;

  const _ConsistencyData({
    required this.streak,
    required this.thisWeekCount,
    required this.totalDays,
    required this.workoutDays,
    required this.totalSets,
    required this.dateCount,
    required this.longestBreakDays,
  });
}
