import '../models/exercise_definition.dart';

/// Variantes del historial para las plantillas. Sin imágenes de otra variante.
Future<List<ExerciseDefinition>> loadRoutineExercises() async {
  final original = await ExerciseDefinition.loadBundled();
  const extra = [
    (
      'calf_raise_machine_unknown',
      'Pantorrillas en máquina',
      'Gemelos',
      'Máquina; postura por confirmar',
    ),
    ('hack_squat', 'Sentadilla Hack', 'Cuádriceps', 'Máquina Hack'),
    (
      'bulgarian_split_squat_smith',
      'Sentadilla búlgara en Smith',
      'Glúteo',
      'Smith',
    ),
    (
      'bulgarian_split_squat_dumbbell',
      'Sentadilla búlgara con mancuernas',
      'Glúteo',
      'Mancuernas',
    ),
    (
      'adduction_machine',
      'Aducción de cadera en máquina',
      'Aductores',
      'Máquina',
    ),
    (
      'incline_press_dumbbell',
      'Press inclinado con mancuernas',
      'Pectoral',
      'Mancuernas',
    ),
    (
      'bench_press_dumbbell',
      'Press plano con mancuernas',
      'Pectoral',
      'Mancuernas',
    ),
    (
      'lat_pulldown',
      'Jalón al pecho (agarre sin especificar)',
      'Espalda',
      'Polea',
    ),
    ('seated_row_machine', 'Remo sentado en máquina', 'Espalda', 'Máquina'),
    ('cable_row_unilateral', 'Remo unilateral en polea', 'Espalda', 'Polea'),
    (
      'rear_delt_peck_deck',
      'Posteriores en Peck Deck',
      'Deltoides posterior',
      'Máquina Peck Deck',
    ),
    ('preacher_curl_barbell', 'Curl predicador con barra', 'Bíceps', 'Barra'),
    (
      'triceps_pushdown_unknown',
      'Extensión de tríceps en polea',
      'Tríceps',
      'Polea; agarre por confirmar',
    ),
    (
      'wrist_flexion',
      'Flexión de muñeca',
      'Antebrazos',
      'Implemento por confirmar',
    ),
    (
      'wrist_extension',
      'Extensión de muñeca',
      'Antebrazos',
      'Implemento por confirmar',
    ),
  ];
  return [
    ...original,
    for (final (id, name, muscle, equipment) in extra)
      ExerciseDefinition(
        id: id,
        nombre: name,
        grupoMuscular: muscle,
        equipo: equipment,
        imagenes: const [],
        instrucciones: const [
          'Confirma la variante y el equipo antes de registrar la carga.',
          'No compares automáticamente cargas de máquinas o implementos distintos.',
        ],
      ),
  ];
}
