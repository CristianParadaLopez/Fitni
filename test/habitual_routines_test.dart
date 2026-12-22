import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:looksmuxcle/core/data/habitual_routines.dart';
import 'package:looksmuxcle/core/data/routine_exercise_options.dart';
import 'package:looksmuxcle/core/models/routine.dart';
import 'package:looksmuxcle/core/models/workout_session_draft.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'tres plantillas aprobadas conservan ejercicios exactos, objetivos y descansos',
    () async {
      final library = await loadRoutineExercises();
      final routines = buildHabitualRoutines(library);
      expect(routines.map((r) => r.nombre), [
        'Pierna',
        'Pecho y espalda',
        'Brazos',
      ]);
      expect(routines.map((r) => r.id).toSet().length, 3);
      expect(routines.map((r) => r.validationError), everyElement(isNull));
      expect(routines.map((r) => r.ejercicios.length), [5, 6, 5]);
      final expected = [
        [
          ('Lying_Leg_Curls', 3, 10, 180),
          ('calf_raise_machine_unknown', 4, 12, 120),
          ('hack_squat', 3, 10, 180),
          ('bulgarian_split_squat_smith', 2, 10, 150),
          ('adduction_machine', 2, 10, 150),
        ],
        [
          ('incline_press_dumbbell', 3, 10, 180),
          ('bench_press_dumbbell', 2, 10, 180),
          ('lat_pulldown', 3, 10, 150),
          ('seated_row_machine', 3, 10, 150),
          ('Side_Lateral_Raise', 3, 12, 120),
          ('rear_delt_peck_deck', 2, 10, 150),
        ],
        [
          ('Incline_Dumbbell_Curl', 3, 10, 150),
          ('french_press_barbell', 3, 10, 180),
          ('preacher_curl_barbell', 3, 10, 150),
          ('triceps_pushdown_unknown', 3, 10, 150),
          ('wrist_flexion', 3, 12, 120),
        ],
      ];
      for (var i = 0; i < routines.length; i++) {
        final r = routines[i];
        expect(
          r.ejercicios.map(
            (e) => (e.exercise.recordId, e.series, e.reps, e.descansoSegundos),
          ),
          expected[i],
        );
        final restored = Routine.fromMap(r.toMap(), r.id);
        expect(restored.toMap(), r.toMap());
        final session = WorkoutSessionDraft(
          id: 'prueba',
          routine: r,
          inicio: DateTime.now(),
        );
        expect(session.completedCount, 0);
        expect(
          session.ejercicios.expand((e) => e.series).map((s) => s.peso),
          everyElement(0),
        );
        expect(
          session.ejercicios.expand((e) => e.series).map((s) => s.completada),
          everyElement(false),
        );
      }
      expect(routines.first.ejercicios[2].notas, contains('rodilla'));
      const exportPath = String.fromEnvironment('ROUTINE_EXPORT_PATH');
      if (exportPath.isNotEmpty) {
        File(exportPath).writeAsStringSync(
          const JsonEncoder.withIndent('  ').convert([
            for (final r in routines) {'id': r.id, ...r.toMap()},
          ]),
        );
      }
    },
  );

  test(
    'selector amplía opciones sin mezclar identidades ni prestar imágenes',
    () async {
      final library = await loadRoutineExercises();
      expect(library.map((e) => e.id).toSet().length, library.length);
      for (final ids in [
        ['bulgarian_split_squat_smith', 'bulgarian_split_squat_dumbbell'],
        ['wrist_flexion', 'wrist_extension'],
        ['seated_row_machine', 'cable_row_unilateral'],
      ]) {
        final selected = ids.map(
          (id) => library.singleWhere((e) => e.recordId == id),
        );
        expect(selected.map((e) => e.recordId).toSet().length, 2);
        expect(selected.map((e) => e.imagenes), everyElement(isEmpty));
      }
      final a = buildHabitualRoutines(library);
      a.first.ejercicios.first.series = 9;
      expect(buildHabitualRoutines(library).first.ejercicios.first.series, 3);
    },
  );
}
