import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/models/exercise_catalog_entry.dart';
import '../../core/models/workout_set.dart';
import '../../core/services/providers.dart';
import '../../core/utils/exercise_normalizer.dart';
import '../progress/training_history_provider.dart';

final recentWorkoutSetsProvider = FutureProvider<List<WorkoutSet>>((ref) async {
  final uid = ref.watch(authStateProvider).value?.uid;
  if (uid == null) return [];
  return ref
      .read(firestoreServiceProvider)
      .getCollection(
        uid,
        'workoutSets',
        WorkoutSet.fromMap,
        queryBuilder: (query) =>
            query.orderBy('fecha', descending: true).limit(100),
      );
});

final allExercisesProvider = Provider<List<String>>((ref) {
  final entries = ref.watch(exerciseCatalogProvider).asData?.value ?? [];
  if (entries.isNotEmpty) {
    return entries.map((entry) => entry.nombre).toList()
      ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
  }

  final sets = ref.watch(recentWorkoutSetsProvider).asData?.value ?? [];
  return sets
      .map(
        (s) =>
            s.ejercicioCanonico ??
            ExerciseNormalizer.canonicalName(s.ejercicio),
      )
      .where(_esNombreEjercicioValido)
      .toSet()
      .toList()
    ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
});

final exerciseCatalogProvider = FutureProvider<List<ExerciseCatalogEntry>>((
  ref,
) async {
  final uid = ref.watch(authStateProvider).value?.uid;
  if (uid == null) return [];

  final stored = await ref
      .read(firestoreServiceProvider)
      .getCollection(
        uid,
        'exerciseCatalog',
        ExerciseCatalogEntry.fromMap,
        queryBuilder: (query) => query.orderBy('nombre'),
      );
  final validStored = stored
      .where((entry) => ExerciseNormalizer.isLikelyExerciseName(entry.nombre))
      .toList();
  if (validStored.isNotEmpty) return validStored;
  return const [];
});

bool _esNombreEjercicioValido(String raw) {
  final nombre = raw.trim();
  if (nombre.isEmpty) return false;
  if (nombre.length < 3 || nombre.length > 80) return false;
  if (!RegExp(r'[a-zA-ZáéíóúüñÁÉÍÓÚÜÑ]').hasMatch(nombre)) return false;

  final comienzaConDato = RegExp(r'^[\s(.\-—]*\d').hasMatch(nombre);
  if (comienzaConDato) return false;

  final patronSerie = RegExp(
    r'\d+\s*(lbs?|r\b|rep\b|reps\b|serie\b|series\b|seg\b|segundos?\b|min\b|minutos?\b|placas?\b)',
    caseSensitive: false,
  );
  if (patronSerie.hasMatch(nombre)) return false;

  if (RegExp(r'@\s*\d').hasMatch(nombre)) return false;

  return true;
}

final saveWorkoutSetProvider = Provider<Future<String> Function(WorkoutSet)>((
  ref,
) {
  final firestore = ref.read(firestoreServiceProvider);
  return (set) async {
    final uid = ref.read(authStateProvider).value?.uid;
    if (uid == null) throw Exception('No hay una sesión activa');
    final id = await firestore.addDocument(uid, 'workoutSets', set.toMap());
    if (ref.mounted) {
      ref.invalidate(recentWorkoutSetsProvider);
      ref.invalidate(trainingHistoryProvider);
      ref.invalidate(exerciseRecordHistoryProvider);
    }
    return id;
  };
});
