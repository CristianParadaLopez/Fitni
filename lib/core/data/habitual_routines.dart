import '../models/exercise_definition.dart';
import '../models/routine.dart';

/// Objetivos nuevos aprobados, no objetivos inferidos de las notas históricas.
List<Routine> buildHabitualRoutines(List<ExerciseDefinition> library) {
  RoutineExercise row(
    String id,
    int sets,
    int reps,
    int rest, {
    String notes = '',
  }) {
    final exercise = library.singleWhere((e) => e.recordId == id);
    return RoutineExercise(
      exercise: exercise,
      series: sets,
      reps: reps,
      descansoSegundos: rest,
      notas: notes,
    );
  }

  return [
    Routine(
      id: 'base_pierna_v1',
      nombre: 'Pierna',
      ejercicios: [
        row('Lying_Leg_Curls', 3, 10, 180),
        row('calf_raise_machine_unknown', 4, 12, 120),
        row(
          'hack_squat',
          3,
          10,
          180,
          notes:
              'Existe una nota de molestia/lesión en rodilla derecha del 16/12/2026. '
              'No copiar automáticamente las cargas anteriores ni continuar si provoca dolor.',
        ),
        row(
          'bulgarian_split_squat_smith',
          2,
          10,
          150,
          notes:
              'La variante con mancuernas es otro ejercicio; no mezclar sus cargas con Smith.',
        ),
        row('adduction_machine', 2, 10, 150),
      ],
    ),
    Routine(
      id: 'base_pecho_espalda_v1',
      nombre: 'Pecho y espalda',
      ejercicios: [
        row(
          'incline_press_dumbbell',
          3,
          10,
          180,
          notes: 'Carga por una mancuerna; no confundir con el total de ambas.',
        ),
        row(
          'bench_press_dumbbell',
          2,
          10,
          180,
          notes: 'Carga por una mancuerna; no confundir con el total de ambas.',
        ),
        row(
          'lat_pulldown',
          3,
          10,
          150,
          notes: 'Conservar el contexto de gimnasio, polea y agarre.',
        ),
        row(
          'seated_row_machine',
          3,
          10,
          150,
          notes: 'No mezclar con remo unilateral en polea.',
        ),
        row('Side_Lateral_Raise', 3, 12, 120),
        row('rear_delt_peck_deck', 2, 10, 150),
      ],
    ),
    Routine(
      id: 'base_brazos_v1',
      nombre: 'Brazos',
      ejercicios: [
        row('Incline_Dumbbell_Curl', 3, 10, 150),
        row(
          'french_press_barbell',
          3,
          10,
          180,
          notes: 'Confirmar unidad y si la carga incluye la barra.',
        ),
        row(
          'preacher_curl_barbell',
          3,
          10,
          150,
          notes: 'Confirmar unidad y si la carga incluye la barra.',
        ),
        row(
          'triceps_pushdown_unknown',
          3,
          10,
          150,
          notes:
              'Registrar polea y agarre; no asumir comparabilidad entre equipos.',
        ),
        row(
          'wrist_flexion',
          3,
          12,
          120,
          notes: 'Flexión y extensión de muñeca son variantes distintas.',
        ),
      ],
    ),
  ];
}
