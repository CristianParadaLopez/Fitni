import '../models/workout_set.dart';
import 'exercise_normalizer.dart';
import '../models/workout_session.dart';

class TrainingAnalytics {
  static String muscleLabel(String raw) {
    final key = ExerciseNormalizer.normalizeKey(raw).replaceAll('_', ' ');
    return const {
          'pectoral': 'Pectoral',
          'espalda': 'Espalda',
          'deltoides': 'Deltoides',
          'biceps': 'Bíceps',
          'triceps': 'Tríceps',
          'antebrazo': 'Antebrazo',
          'antebrazos': 'Antebrazo',
          'core': 'Abdominales',
          'abdominales': 'Abdominales',
          'cuadriceps': 'Cuádriceps',
          'gluteos': 'Glúteos',
          'gluteo': 'Glúteos',
          'isquios': 'Isquiotibiales',
          'isquiosurales': 'Isquiotibiales',
          'isquiotibiales': 'Isquiotibiales',
          'pantorrillas': 'Pantorrillas',
          'gemelos': 'Pantorrillas',
          'aductores': 'Aductores',
          'abductores': 'Abductores',
          'deltoides lateral': 'Deltoides lateral',
          'deltoides anterior': 'Deltoides anterior',
          'deltoides posterior': 'Deltoides posterior',
        }[key] ??
        raw;
  }

  static bool isPhysicalSet(WorkoutSet set) =>
      set.context.completed && (set.segmentoSerie ?? 1) == 1;

  static bool isWorkingSet(WorkoutSet set) =>
      isPhysicalSet(set) && set.tipoSerie == TipoSerie.efectiva;

  /// El día civil de Keep no depende de la zona horaria del teléfono.
  static DateTime dayOf(WorkoutSet set) =>
      DateTime.tryParse(set.context.toMap()['fechaDia'] as String? ?? '') ??
      DateTime(set.fecha.year, set.fecha.month, set.fecha.day);

  static Map<DateTime, double> weeklySets(Iterable<WorkoutSet> sets) {
    final result = <DateTime, double>{};
    for (final set in sets.where(isWorkingSet)) {
      final day = dayOf(set);
      final week = day.subtract(Duration(days: day.weekday - 1));
      result.update(week, (n) => n + 1, ifAbsent: () => 1);
    }
    return result;
  }

  static Map<String, double> muscleSets(Iterable<WorkoutSet> sets) {
    final result = <String, double>{};
    for (final set in sets.where(isWorkingSet)) {
      result.update(
        muscleLabel(set.grupoMuscular),
        (n) => n + 1,
        ifAbsent: () => 1,
      );
    }
    return result;
  }

  static List<DateTime> attendance(
    Iterable<WorkoutSet> sets,
    Iterable<WorkoutSession> sessions,
  ) {
    return {
      ...sets.where(isPhysicalSet).map(dayOf),
      ...sessions.where((s) => s.attendanceEvidence).map((s) => s.day),
    }.toList()..sort();
  }

  /// No deduce récords de cargas desconocidas, asistencias o repeticiones parciales.
  static bool eligibleForStrengthChart(WorkoutSet set) {
    final fields = set.context.toMap();
    final load = fields['load'];
    final eligibility = fields['metricEligibility'];
    if (!isWorkingSet(set) ||
        set.context.needsReview ||
        !set.context.canCompareWith(set.context) ||
        set.context.comparabilityKey == null ||
        set.exerciseDefinitionId == null ||
        (set.context.assistanceReps ?? 0) > 0 ||
        fields['assistanceScope'] != null ||
        (set.reps ?? 0) < 1 ||
        (set.reps ?? 0) > 12 ||
        (set.pesoLbs ?? 0) <= 0 ||
        !set.pesoLbs!.isFinite) {
      return false;
    }
    if (eligibility is Map && eligibility['personalRecords'] == false) {
      return false;
    }
    if (load is! Map || (load['recordedUnit'] ?? load['unit']) != 'lb') {
      return false;
    }
    final segments = set.context.segments;
    return segments.length <= 1 &&
        (fields['partialReps'] as num? ?? 0) == 0 &&
        segments.every(
          (s) =>
              (s.toMap()['partialReps'] as num? ?? 0) == 0 &&
              (s.toMap()['assistedReps'] as num? ?? 0) == 0,
        );
  }

  static String comparisonGroup(WorkoutSet set) =>
      '${set.exerciseDefinitionId}|${set.context.gymId}|'
      '${set.equipmentId}|${set.context.comparabilityKey}';
}
