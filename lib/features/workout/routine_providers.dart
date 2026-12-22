import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/models/exercise_definition.dart';
import '../../core/models/routine.dart';
import '../../core/services/providers.dart';
import '../../core/services/training_repository.dart';
import '../../core/data/routine_exercise_options.dart';

final bundledExercisesProvider = FutureProvider<List<ExerciseDefinition>>(
  (ref) => loadRoutineExercises(),
);

final trainingRepositoryProvider = Provider<TrainingRepository>((ref) {
  final uid = ref.watch(authStateProvider).value?.uid;
  if (uid == null) throw StateError('No hay una sesión activa.');
  return FirestoreTrainingRepository(uid: uid);
});

final routinesProvider = FutureProvider<List<Routine>>(
  (ref) => ref.watch(trainingRepositoryProvider).loadRoutines(),
);
