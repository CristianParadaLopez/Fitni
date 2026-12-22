import '../utils/exercise_normalizer.dart';
import 'routine.dart';
import 'workout_set.dart';

class SessionSetDraft {
  double peso = 0;
  int reps;
  int? rir;
  TipoSerie tipo = TipoSerie.efectiva;
  bool completada = false;
  DateTime? fechaCompletada;
  SessionSetDraft({required this.reps});
  bool get valid =>
      peso.isFinite &&
      peso >= 0 &&
      peso <= 2000 &&
      reps > 0 &&
      reps <= 100 &&
      rir != null &&
      rir! >= 0 &&
      rir! <= 5;
}

class SessionExerciseDraft {
  final RoutineExercise template;
  late final List<SessionSetDraft> series = List.generate(
    template.series,
    (_) => SessionSetDraft(reps: template.reps),
  );
  String notas;
  SessionExerciseDraft(RoutineExercise source)
    : template = source.copy(),
      notas = source.notas;
}

class WorkoutSessionDraft {
  final String id;
  final Routine routine;
  final DateTime inicio;
  late final List<SessionExerciseDraft> ejercicios = routine.ejercicios
      .map(SessionExerciseDraft.new)
      .toList();
  WorkoutSessionDraft({
    required this.id,
    required Routine routine,
    required this.inicio,
  }) : routine = Routine(
         id: routine.id,
         nombre: routine.nombre,
         revision: routine.revision,
         ejercicios: routine.ejercicios.map((e) => e.copy()).toList(),
       );

  int get completedCount => ejercicios.fold(
    0,
    (count, e) => count + e.series.where((s) => s.completada).length,
  );
  double get volumen => ejercicios.fold(
    0,
    (sum, e) =>
        sum +
        e.series
            .where((s) => s.completada)
            .fold(0.0, (sum, s) => sum + s.peso * s.reps),
  );
  int get totalCount => ejercicios.fold(0, (sum, e) => sum + e.series.length);

  List<Map<String, dynamic>> completedDocuments() {
    final result = <Map<String, dynamic>>[];
    for (final e in ejercicios) {
      for (var index = 0; index < e.series.length; index++) {
        final s = e.series[index];
        if (!s.completada) continue;
        if (!s.valid || s.fechaCompletada == null) {
          throw StateError('Revisa las series marcadas antes de finalizar.');
        }
        final exercise = e.template.exercise;
        final set = WorkoutSet.create(
          fecha: s.fechaCompletada!,
          rutina: routine.nombre,
          ejercicio: exercise.nombre,
          ejercicioOriginal: exercise.nombre,
          ejercicioCanonico: exercise.nombre,
          grupoMuscular: exercise.grupoMuscularRegistro,
          serieNum: index + 1,
          tipoSerie: s.tipo,
          pesoLbs: s.peso,
          reps: s.reps,
          rir: s.rir,
          // El modelo histórico usa minutos; el temporizador usa segundos.
          descansoMin: e.template.descansoSegundos / 60,
          ajusteTecnicoDolor: e.notas.trim().isEmpty ? null : e.notas.trim(),
        );
        result.add({
          ...set.toMap(),
          'sessionId': id,
          'exerciseDefinitionId': exercise.recordId,
          'visualDefinitionId': exercise.id,
          'comparisonVerified': false,
          'targetReps': e.template.reps,
          'targetRpe': null,
          'actualRpe': null,
        });
      }
    }
    if (result.isEmpty || result.length > 200) {
      throw StateError('Completa entre 1 y 200 series antes de finalizar.');
    }
    return result;
  }

  /// Coincidencia exacta de nombre para no mezclar variantes agrupadas.
  static List<WorkoutSet> previousFor(String name, List<WorkoutSet> recent) {
    final key = ExerciseNormalizer.normalizeKey(name);
    final matching =
        recent
            .where((s) => ExerciseNormalizer.normalizeKey(s.ejercicio) == key)
            .toList()
          ..sort((a, b) => b.fecha.compareTo(a.fecha));
    if (matching.isEmpty) return [];
    final latest = matching.first.fecha;
    final day = matching
        .where(
          (s) =>
              s.fecha.year == latest.year &&
              s.fecha.month == latest.month &&
              s.fecha.day == latest.day,
        )
        .toList();
    day.sort((a, b) => (a.serieNum ?? 0).compareTo(b.serieNum ?? 0));
    return day;
  }
}
