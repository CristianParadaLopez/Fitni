import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/models/workout_set.dart';
import '../../core/utils/training_advisor.dart';
import '../fatigue/fatigue_providers.dart';
import '../workout/workout_providers.dart';

final weeklyLoadProvider = Provider<Map<String, double>>((ref) {
  final sets = ref.watch(recentWorkoutSetsProvider).asData?.value ?? [];
  final today = DateTime.now();
  final weekAgo = today.subtract(const Duration(days: 7));

  final loads = <String, double>{};
  for (final s in sets) {
    if (s.tipoSerie != TipoSerie.efectiva) continue;
    if (s.fecha.isBefore(weekAgo) || s.fecha.isAfter(today)) continue;
    if ((s.segmentoSerie ?? 1) != 1) continue;
    if (!s.stressIndex.isFinite || s.stressIndex <= 0) continue;
    loads.update(
      s.grupoMuscular,
      (v) => v + s.stressIndex,
      ifAbsent: () => s.stressIndex,
    );
  }
  return loads;
});

final weeklyTotalVolumeProvider = Provider<double>((ref) {
  final loads = ref.watch(weeklyLoadProvider);
  return loads.values.fold(0.0, (a, b) => a + b);
});

final weeklyWorkoutCountProvider = Provider<int>((ref) {
  final sets = ref.watch(recentWorkoutSetsProvider).asData?.value ?? [];
  final today = DateTime.now();
  final weekAgo = today.subtract(const Duration(days: 7));
  return sets
      .where(
        (s) =>
            s.fecha.isAfter(weekAgo) &&
            s.fecha.isBefore(today.add(const Duration(days: 1))),
      )
      .map((s) => '${s.fecha.year}-${s.fecha.month}-${s.fecha.day}-${s.rutina}')
      .toSet()
      .length;
});

final recoveryScoreProvider = Provider<double>((ref) {
  final fatigue = ref.watch(todayFatigueLogProvider).asData?.value;
  if (fatigue == null) return 100;
  final map = {
    'pectoral': fatigue.pectoral,
    'espalda': fatigue.espalda,
    'trapecios': fatigue.trapecios,
    'cuadriceps': fatigue.cuadriceps,
    'isquiosurales': fatigue.isquiosurales,
    'gluteo': fatigue.gluteo,
    'aductores': fatigue.aductores,
    'abductores': fatigue.abductores,
    'deltoides_anterior': fatigue.deltoidesAnterior,
    'deltoides_lateral': fatigue.deltoidesLateral,
    'deltoides_posterior': fatigue.deltoidesPosterior,
    'biceps': fatigue.biceps,
    'triceps': fatigue.triceps,
    'antebrazos': fatigue.antebrazos,
    'gemelos': fatigue.gemelos,
    'abdominales': fatigue.abdominales,
    'cuello': fatigue.cuello,
    'lumbares': fatigue.lumbares,
  };
  return TrainingAdvisor.recoveryScore(map);
});

final weeklyVolumesProvider = Provider<List<double>>((ref) {
  final sets = ref.watch(recentWorkoutSetsProvider).asData?.value ?? [];
  final weekly = <String, double>{};
  for (final s in sets) {
    if (s.tipoSerie != TipoSerie.efectiva) continue;
    if ((s.segmentoSerie ?? 1) != 1) continue;
    if (!s.stressIndex.isFinite || s.stressIndex <= 0) continue;
    final d = DateTime(s.fecha.year, s.fecha.month, s.fecha.day);
    final weekStart = d.subtract(Duration(days: d.weekday - 1));
    final key = weekStart.toIso8601String();
    weekly.update(key, (v) => v + s.stressIndex, ifAbsent: () => s.stressIndex);
  }
  final sorted = weekly.entries.toList()
    ..sort((a, b) => a.key.compareTo(b.key));
  return sorted.map((e) => e.value).toList();
});

final trainingTipsProvider = Provider<List<TrainingTip>>((ref) {
  final fatigue = ref.watch(todayFatigueLogProvider).asData?.value;
  final weeklyVolumes = ref.watch(weeklyVolumesProvider);
  final weeksTraining = weeklyVolumes.length;
  final score = ref.watch(recoveryScoreProvider);

  final fatigueMap = fatigue != null
      ? {
          'pectoral': fatigue.pectoral,
          'espalda': fatigue.espalda,
          'trapecios': fatigue.trapecios,
          'cuadriceps': fatigue.cuadriceps,
          'isquiosurales': fatigue.isquiosurales,
          'gluteo': fatigue.gluteo,
          'aductores': fatigue.aductores,
          'abductores': fatigue.abductores,
          'deltoides_anterior': fatigue.deltoidesAnterior,
          'deltoides_lateral': fatigue.deltoidesLateral,
          'deltoides_posterior': fatigue.deltoidesPosterior,
          'biceps': fatigue.biceps,
          'triceps': fatigue.triceps,
          'antebrazos': fatigue.antebrazos,
          'gemelos': fatigue.gemelos,
          'abdominales': fatigue.abdominales,
          'cuello': fatigue.cuello,
          'lumbares': fatigue.lumbares,
        }
      : <String, int>{};

  return TrainingAdvisor.generateTips(
    fatigueValues: fatigueMap,
    weeklyVolumes: weeklyVolumes,
    weeksTraining: weeksTraining,
    recoveryScore: score,
  );
});
