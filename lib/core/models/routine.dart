import 'exercise_definition.dart';

class RoutineExercise {
  final ExerciseDefinition exercise;
  int series;
  int reps;
  int descansoSegundos;
  String notas;
  RoutineExercise({
    required this.exercise,
    this.series = 3,
    this.reps = 10,
    this.descansoSegundos = 90,
    this.notas = '',
  });

  RoutineExercise copy() => RoutineExercise(
    exercise: exercise,
    series: series,
    reps: reps,
    descansoSegundos: descansoSegundos,
    notas: notas,
  );

  Map<String, dynamic> toMap() => {
    'exercise': {
      'id': exercise.id,
      'nombre': exercise.nombre,
      'grupoMuscular': exercise.grupoMuscular,
      'equipo': exercise.equipo,
      'imagenes': exercise.imagenes,
      'instrucciones': exercise.instrucciones,
    },
    'series': series,
    'reps': reps,
    'descansoSegundos': descansoSegundos,
    'notas': notas,
  };

  factory RoutineExercise.fromMap(Map<String, dynamic> map) => RoutineExercise(
    exercise: ExerciseDefinition.fromMap(
      Map<String, dynamic>.from(map['exercise'] as Map),
    ),
    series: (map['series'] as num?)?.toInt() ?? 3,
    reps: (map['reps'] as num?)?.toInt() ?? 10,
    descansoSegundos: (map['descansoSegundos'] as num?)?.toInt() ?? 90,
    notas: map['notas'] as String? ?? '',
  );
}

class Routine {
  final String id;
  final String nombre;
  final List<RoutineExercise> ejercicios;
  final int revision;
  Routine({
    this.id = '',
    required this.nombre,
    required this.ejercicios,
    this.revision = 0,
  });

  String? get validationError {
    if (nombre.trim().isEmpty || nombre.length > 80) {
      return 'Escribe un nombre de rutina de hasta 80 caracteres.';
    }
    if (ejercicios.isEmpty) return 'Añade al menos un ejercicio.';
    if (ejercicios.length > 20) return 'Puedes añadir hasta 20 ejercicios.';
    for (final row in ejercicios) {
      if (row.series < 1 ||
          row.series > 10 ||
          row.reps < 1 ||
          row.reps > 100 ||
          row.descansoSegundos < 0 ||
          row.descansoSegundos > 600) {
        return 'Revisa las series, repeticiones y descanso de cada ejercicio.';
      }
    }
    return null;
  }

  Map<String, dynamic> toMap() => {
    'version': 1,
    'revision': revision,
    'nombre': nombre,
    'ejercicios': ejercicios.map((e) => e.toMap()).toList(),
  };

  factory Routine.fromMap(Map<String, dynamic> map, String id) => Routine(
    id: id,
    revision: (map['revision'] as num?)?.toInt() ?? 0,
    nombre: map['nombre'] as String? ?? 'Rutina',
    ejercicios: (map['ejercicios'] as List? ?? [])
        .map(
          (e) => RoutineExercise.fromMap(Map<String, dynamic>.from(e as Map)),
        )
        .toList(),
  );
}
