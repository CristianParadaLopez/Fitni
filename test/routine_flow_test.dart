// Dobles locales de Firebase usados solo para comprobar seguridad sin red.
// ignore_for_file: subtype_of_sealed_class
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:looksmuxcle/core/models/exercise_definition.dart';
import 'package:looksmuxcle/core/models/routine.dart';
import 'package:looksmuxcle/core/models/workout_session_draft.dart';
import 'package:looksmuxcle/core/models/workout_set.dart';
import 'package:looksmuxcle/core/services/training_repository.dart';
import 'package:looksmuxcle/core/theme/app_theme.dart';
import 'package:looksmuxcle/features/workout/routine_editor_screen.dart';
import 'package:looksmuxcle/features/workout/routine_providers.dart';
import 'package:looksmuxcle/features/workout/workout_session_screen.dart';
import 'package:looksmuxcle/features/workout/workout_hub_screen.dart';

late List<ExerciseDefinition> library;
Routine routine() => Routine(
  nombre: 'Torso',
  ejercicios: [
    RoutineExercise(
      exercise: library.first,
      series: 2,
      reps: 8,
      descansoSegundos: 90,
    ),
  ],
);
WorkoutSessionDraft draft() => WorkoutSessionDraft(
  id: 'session-test',
  routine: routine(),
  inicio: DateTime(2026, 11, 6, 10),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    library = await ExerciseDefinition.loadBundled();
  });

  test('la rutina conserva imagen, orden, notas y objetivos al serializar', () {
    final original = routine();
    original.ejercicios.first.notas = 'Mantener técnica';
    original.ejercicios.add(RoutineExercise(exercise: library[1], series: 4));
    final restored = Routine.fromMap(original.toMap(), 'routine-test');
    expect(
      restored.ejercicios.map((e) => e.exercise.id),
      original.ejercicios.map((e) => e.exercise.id),
    );
    expect(restored.ejercicios.first.notas, 'Mantener técnica');
    expect(restored.ejercicios.first.exercise.imagenes, library.first.imagenes);
    expect(restored.validationError, isNull);
    expect(Routine(nombre: '', ejercicios: []).validationError, isNotNull);
  });

  test(
    'solo registra series marcadas, convierte descanso y conserva el nombre',
    () {
      final session = draft();
      session.ejercicios.first.notas = 'Molestia en hombro';
      final set = session.ejercicios.first.series.first;
      set.peso = 40;
      set.reps = 8;
      set.rir = 2;
      set.completada = true;
      set.fechaCompletada = DateTime(2026, 11, 6, 10, 5);
      final docs = session.completedDocuments();
      expect(docs, hasLength(1));
      expect(docs.first['ejercicioOriginal'], library.first.nombre);
      expect(docs.first['descansoMin'], 1.5);
      expect(docs.first['ajusteTecnicoDolor'], 'Molestia en hombro');
      expect(docs.first['stressIndex'], closeTo(.8, .0001));
      expect(docs.first['sessionId'], session.id);
      expect(session.volumen, 320);
      expect(session.completedCount, 1);
      expect(WorkoutSet.fromMap(docs.first, 'new').reps, 8);
      set.peso = double.nan;
      expect(session.completedDocuments, throwsStateError);
    },
  );

  test(
    'el borrador no cambia la plantilla y no mezcla variantes anteriores',
    () {
      final template = routine();
      final session = WorkoutSessionDraft(
        id: 'a',
        routine: template,
        inicio: DateTime.now(),
      );
      session.ejercicios.first.template.series = 5;
      expect(template.ejercicios.first.series, 2);
      final records = [
        WorkoutSet.create(
          fecha: DateTime(2026, 11, 5),
          rutina: 'A',
          ejercicio: 'Press inclinado con barra',
          grupoMuscular: 'Pectoral',
        ),
        WorkoutSet.create(
          fecha: DateTime(2026, 11, 4),
          rutina: 'A',
          ejercicio: library.first.nombre,
          grupoMuscular: 'Pectoral',
        ),
        WorkoutSet.create(
          fecha: DateTime(2026, 11, 3),
          rutina: 'A',
          ejercicio: library.first.nombre,
          grupoMuscular: 'Pectoral',
        ),
      ];
      expect(
        WorkoutSessionDraft.previousFor(library.first.nombre, records),
        hasLength(1),
      );
      expect(
        WorkoutSessionDraft.previousFor('Otro ejercicio', records),
        isEmpty,
      );
    },
  );

  test(
    'fallar no guarda parcialmente y reintentar no duplica ni toca historial',
    () async {
      final db = MemoryFirestore();
      db.data['users/u/workoutSets/historical'] = {
        'ejercicio': 'Nota original',
      };
      final repository = FirestoreTrainingRepository(uid: 'u', firestore: db);
      final session = draft();
      final set = session.ejercicios.first.series.first;
      set.peso = 40;
      set.rir = 2;
      set.completada = true;
      set.fechaCompletada = DateTime(2026, 11, 6, 10, 5);
      db.failNextCommit = true;
      await expectLater(
        repository.finishSession(session, DateTime.now()),
        throwsStateError,
      );
      expect(db.data.length, 1);
      await repository.finishSession(session, DateTime.now());
      final count = db.data.length;
      await repository.finishSession(session, DateTime.now());
      expect(db.data.length, count);
      expect(count, 3);
      expect(db.data['users/u/workoutSets/historical'], {
        'ejercicio': 'Nota original',
      });
      expect(db.readPaths.toSet(), {'users/u/workoutSessions/session-test'});
    },
  );

  test('reintentar una plantilla conserva un único documento', () async {
    final db = MemoryFirestore();
    final repository = FirestoreTrainingRepository(uid: 'u', firestore: db);
    final template = Routine(
      id: repository.newRoutineId(),
      nombre: 'Torso',
      ejercicios: routine().ejercicios,
    );
    db.failNextCommit = true;
    await expectLater(repository.saveRoutine(template), throwsStateError);
    expect(db.data, isEmpty);
    await repository.saveRoutine(template);
    await repository.saveRoutine(template);
    expect(db.data.length, 1);
  });

  test(
    'editar solo cambia la rutina, conserva metadatos y es idempotente',
    () async {
      final db = MemoryFirestore();
      final original = routine();
      db.data['users/u/routines/base'] = {
        ...original.toMap(),
        'creadoEn': 'fecha-original',
        'datoAntiguo': 'conservar',
      };
      db.data['users/u/workoutSets/historia'] = {'nota': 'original'};
      db.data['users/u/workoutSessions/iniciada'] = {
        'plantilla': original.toMap(),
      };
      final repository = FirestoreTrainingRepository(uid: 'u', firestore: db);
      final edited = Routine(
        id: 'base',
        nombre: 'Torso nuevo',
        ejercicios: [
          RoutineExercise(exercise: library[1], series: 4, reps: 12),
        ],
      );
      await repository.updateRoutine(
        edited,
        expectedRevision: 0,
        editId: 'edicion-1',
      );
      final stored = db.data['users/u/routines/base']!;
      expect(stored['nombre'], 'Torso nuevo');
      expect(stored['revision'], 1);
      expect(stored['creadoEn'], 'fecha-original');
      expect(stored['datoAntiguo'], 'conservar');
      expect(db.data['users/u/workoutSets/historia'], {'nota': 'original'});
      expect(db.data['users/u/workoutSessions/iniciada'], {
        'plantilla': original.toMap(),
      });
      await repository.updateRoutine(
        edited,
        expectedRevision: 0,
        editId: 'edicion-1',
      );
      expect(db.data['users/u/routines/base']!['revision'], 1);
      expect(db.readPaths.toSet(), {'users/u/routines/base'});
      final loaded = Routine.fromMap(stored, 'base');
      expect(loaded.revision, 1);
    },
  );

  test(
    'revisión obsoleta, rutina ausente e intención distinta no se sobrescriben',
    () async {
      final db = MemoryFirestore();
      final repository = FirestoreTrainingRepository(uid: 'u', firestore: db);
      final edited = Routine(
        id: 'base',
        nombre: 'Cambio',
        ejercicios: routine().ejercicios,
      );
      await expectLater(
        repository.updateRoutine(edited, expectedRevision: 0, editId: 'a'),
        throwsA(isA<RoutineConflictException>()),
      );
      expect(db.data, isEmpty);
      db.data['users/u/routines/base'] = {
        ...routine().toMap(),
        'revision': 2,
        'lastEditId': 'otra',
      };
      await expectLater(
        repository.updateRoutine(edited, expectedRevision: 0, editId: 'b'),
        throwsA(isA<RoutineConflictException>()),
      );
      final before = Map<String, dynamic>.from(
        db.data['users/u/routines/base']!,
      );
      await expectLater(
        repository.updateRoutine(edited, expectedRevision: 2, editId: 'otra'),
        throwsA(isA<RoutineConflictException>()),
      );
      expect(db.data['users/u/routines/base'], before);
    },
  );

  test(
    'fallo de edición conserva la versión anterior y permite reintento explícito',
    () async {
      final db = MemoryFirestore();
      db.data['users/u/routines/base'] = routine().toMap();
      final repository = FirestoreTrainingRepository(uid: 'u', firestore: db);
      final edited = Routine(
        id: 'base',
        nombre: 'Cambio',
        ejercicios: routine().ejercicios,
      );
      db.failNextCommit = true;
      await expectLater(
        repository.updateRoutine(edited, expectedRevision: 0, editId: 'a'),
        throwsStateError,
      );
      expect(db.data['users/u/routines/base']!['nombre'], 'Torso');
      await repository.updateRoutine(edited, expectedRevision: 0, editId: 'a');
      expect(db.data['users/u/routines/base']!['nombre'], 'Cambio');
    },
  );

  for (final width in [360.0, 1200.0]) {
    testWidgets('crea una rutina con miniaturas a ancho $width', (
      tester,
    ) async {
      tester.view.physicalSize = Size(width, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final repository = MemoryTrainingRepository();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            bundledExercisesProvider.overrideWith((ref) async => library),
            trainingRepositoryProvider.overrideWithValue(repository),
          ],
          child: MaterialApp(
            theme: AppTheme.light,
            initialRoute: '/flow',
            routes: {
              '/': (_) => const Scaffold(),
              '/flow': (_) => const RoutineEditorScreen(),
            },
          ),
        ),
      );
      await tester.enterText(find.byType(TextField).first, 'Torso visual');
      await tester.tap(find.text('Añadir ejercicios'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).first, 'banca');
      await tester.pumpAndSettle();
      await tester.tap(find.byType(CheckboxListTile).first);
      await tester.pump();
      await tester.tap(find.text('Añadir (1)'));
      await tester.pumpAndSettle();
      expect(find.text(library.first.nombre), findsOneWidget);
      expect(find.byType(Image), findsWidgets);
      await tester.tap(find.text('Guardar rutina'));
      await tester.pumpAndSettle();
      expect(repository.saved, isNull);
      await tester.tap(find.text('Confirmar'));
      await tester.pumpAndSettle();
      expect(repository.saved?.nombre, 'Torso visual');
      expect(repository.saved?.ejercicios.first.series, 3);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets(
    'editar una rutina carga sus datos y no cambia la fuente ni una sesión iniciada',
    (tester) async {
      final source = Routine(
        id: 'base',
        nombre: 'Torso',
        revision: 4,
        ejercicios: routine().ejercicios,
      );
      final active = WorkoutSessionDraft(
        id: 'activa',
        routine: source,
        inicio: DateTime.now(),
      );
      final repository = MemoryTrainingRepository();
      await openEditor(tester, repository, source);
      expect(find.text('Editar rutina'), findsOneWidget);
      await tester.enterText(find.byType(TextField).first, 'Torso editado');
      await tester.tap(find.byTooltip('Aumentar Series').first);
      await tester.ensureVisible(find.text('Guardar cambios'));
      await tester.tap(find.text('Guardar cambios'));
      await tester.pumpAndSettle();
      expect(repository.updated, isNull);
      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Guardar cambios'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Confirmar'));
      await tester.pumpAndSettle();
      expect(repository.updated?.id, 'base');
      expect(repository.updated?.nombre, 'Torso editado');
      expect(repository.updated?.ejercicios.first.series, 3);
      expect(repository.expectedRevision, 4);
      expect(source.ejercicios.first.series, 2);
      expect(active.ejercicios.first.series.length, 2);
      expect(active.routine.revision, 4);
      expect(source.nombre, 'Torso');
      expect(repository.saved, isNull);
    },
  );

  testWidgets(
    'guardar como nueva variante crea otro ID y no actualiza la original',
    (tester) async {
      final source = Routine(
        id: 'base',
        nombre: 'Torso',
        revision: 7,
        ejercicios: routine().ejercicios,
      );
      final repository = MemoryTrainingRepository();
      await openEditor(tester, repository, source);
      await tester.ensureVisible(find.text('Guardar como nueva variante'));
      await tester.tap(find.text('Guardar como nueva variante'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Confirmar'));
      await tester.pumpAndSettle();
      expect(repository.updated, isNull);
      expect(repository.saved?.id, 'routine-test');
      expect(repository.saved?.revision, 0);
      expect(repository.saved?.nombre, 'Torso (variante)');
      expect(source.nombre, 'Torso');
    },
  );

  testWidgets(
    'sustituir variante conserva objetivos y añadir otro ejercicio conserva ambos',
    (tester) async {
      final source = Routine(
        id: 'base',
        nombre: 'Torso',
        ejercicios: routine().ejercicios,
      );
      final repository = MemoryTrainingRepository();
      await openEditor(tester, repository, source);
      await tester.tap(find.byTooltip('Opciones del ejercicio').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cambiar ejercicio o variante'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).first, 'martillo');
      await tester.pumpAndSettle();
      await tester.tap(find.byType(CheckboxListTile).first);
      await tester.pump();
      await tester.tap(find.text('Usar este ejercicio'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Añadir ejercicios'));
      await tester.tap(find.text('Añadir ejercicios'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).first, 'femoral');
      await tester.pumpAndSettle();
      await tester.tap(find.byType(CheckboxListTile).first);
      await tester.pump();
      await tester.tap(find.text('Añadir (1)'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Guardar cambios'));
      await tester.tap(find.text('Guardar cambios'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Confirmar'));
      await tester.pumpAndSettle();
      final rows = repository.updated!.ejercicios;
      expect(rows.map((r) => r.exercise.id), [
        'Hammer_Curls',
        'Lying_Leg_Curls',
      ]);
      expect(rows.first.series, 2);
      expect(rows.first.reps, 8);
      expect(rows.first.descansoSegundos, 90);
      expect(source.ejercicios.first.exercise.id, library.first.id);
    },
  );

  testWidgets(
    'fallo de guardado conserva intención y reintentar usa el mismo ID de edición',
    (tester) async {
      final repository = MemoryTrainingRepository()..failNextUpdate = true;
      await openEditor(
        tester,
        repository,
        Routine(id: 'base', nombre: 'Torso', ejercicios: routine().ejercicios),
      );
      await tester.enterText(
        find.byType(TextField).first,
        'Conservar este cambio',
      );
      for (var attempt = 0; attempt < 2; attempt++) {
        await tester.ensureVisible(find.text('Guardar cambios'));
        await tester.tap(find.text('Guardar cambios'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Confirmar'));
        await tester.pumpAndSettle();
      }
      expect(repository.editIds.length, 2);
      expect(repository.editIds.toSet().length, 1);
      expect(repository.updated?.nombre, 'Conservar este cambio');
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'conflicto conserva el formulario y permite salvar una nueva variante',
    (tester) async {
      final repository = MemoryTrainingRepository()..conflictNextUpdate = true;
      await openEditor(
        tester,
        repository,
        Routine(id: 'base', nombre: 'Torso', ejercicios: routine().ejercicios),
      );
      await tester.enterText(find.byType(TextField).first, 'Mi variante');
      await tester.tap(find.text('Guardar cambios'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Confirmar'));
      await tester.pumpAndSettle();
      expect(find.text('Mi variante'), findsOneWidget);
      await tester.tap(find.text('Guardar como nueva variante'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Confirmar'));
      await tester.pumpAndSettle();
      expect(repository.saved?.nombre, 'Mi variante');
      expect(repository.updated, isNull);
    },
  );

  testWidgets(
    'reordenar, quitar y cancelar salida no modifica la rutina original',
    (tester) async {
      final source = Routine(
        id: 'base',
        nombre: 'Torso',
        ejercicios: [
          ...routine().ejercicios,
          RoutineExercise(exercise: library[1], series: 4),
        ],
      );
      final repository = MemoryTrainingRepository();
      await openEditor(tester, repository, source);
      await tester.tap(find.byTooltip('Opciones del ejercicio').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Bajar'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Opciones del ejercicio').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Quitar de la rutina'));
      await tester.pumpAndSettle();
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();
      expect(find.text('Editar rutina'), findsOneWidget);
      await tester.tap(find.text('Guardar cambios'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Confirmar'));
      await tester.pumpAndSettle();
      expect(repository.updated!.ejercicios.map((r) => r.exercise.id), [
        library.first.id,
      ]);
      expect(source.ejercicios.length, 2);
    },
  );

  testWidgets(
    'la lista de rutinas permite abrir su editor sin modificar datos',
    (tester) async {
      final source = Routine(
        id: 'base',
        nombre: 'Torso',
        ejercicios: routine().ejercicios,
      );
      final repository = MemoryTrainingRepository();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            routinesProvider.overrideWith((ref) async => [source]),
            bundledExercisesProvider.overrideWith((ref) async => library),
            trainingRepositoryProvider.overrideWithValue(repository),
          ],
          child: MaterialApp(
            theme: AppTheme.light,
            home: const WorkoutHubScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Editar o crear variante'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Editar o crear variante'));
      await tester.pumpAndSettle();
      expect(find.text('Editar rutina'), findsOneWidget);
      expect(find.text('Guardar cambios'), findsOneWidget);
      expect(find.text('Guardar como nueva variante'), findsOneWidget);
      expect(repository.saved, isNull);
      expect(repository.updated, isNull);
    },
  );

  testWidgets(
    'cambiar de sesión con un editor abierto impide escribir en otra cuenta',
    (tester) async {
      final first = MemoryTrainingRepository(),
          second = MemoryTrainingRepository();
      final container = ProviderContainer(
        overrides: [
          bundledExercisesProvider.overrideWith((ref) async => library),
          trainingRepositoryProvider.overrideWithValue(first),
        ],
      );
      addTearDown(container.dispose);
      final source = Routine(
        id: 'base',
        nombre: 'Torso',
        ejercicios: routine().ejercicios,
      );
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: AppTheme.light,
            home: RoutineEditorScreen(routine: source),
          ),
        ),
      );
      await tester.pumpAndSettle();
      container.updateOverrides([
        bundledExercisesProvider.overrideWith((ref) async => library),
        trainingRepositoryProvider.overrideWithValue(second),
      ]);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Guardar cambios'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Confirmar'));
      await tester.pumpAndSettle();
      expect(first.updated, isNull);
      expect(second.updated, isNull);
      expect(first.saved, isNull);
      expect(second.saved, isNull);
      expect(find.text('Editar rutina'), findsOneWidget);
    },
  );

  testWidgets('registra una serie visual y exige confirmar antes de guardar', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final repository = MemoryTrainingRepository();
    final session = draft();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [trainingRepositoryProvider.overrideWithValue(repository)],
        child: MaterialApp(
          theme: AppTheme.light,
          initialRoute: '/flow',
          routes: {
            '/': (_) => const Scaffold(),
            '/flow': (_) => WorkoutSessionScreen(draft: session),
          },
        ),
      ),
    );
    await tester.enterText(find.byKey(const ValueKey('weight-0-0')), '45');
    await tester.tap(find.byType(DropdownButton<int>).first);
    await tester.pump();
    await tester.tap(find.text('2').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('done-0-0')));
    await tester.pump();
    expect(session.completedCount, 1);
    expect(find.textContaining('Descanso: '), findsOneWidget);
    await tester.tap(find.text('Finalizar'));
    await tester.pump();
    expect(repository.finished, isNull);
    await tester.tap(find.text('Confirmar'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(repository.finished, session);
    expect(repository.finished?.completedDocuments(), hasLength(1));
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });
}

Future<void> openEditor(
  WidgetTester tester,
  MemoryTrainingRepository repository,
  Routine source,
) async {
  tester.view.physicalSize = const Size(400, 1200);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        bundledExercisesProvider.overrideWith((ref) async => library),
        trainingRepositoryProvider.overrideWithValue(repository),
      ],
      child: MaterialApp(
        theme: AppTheme.light,
        initialRoute: '/edit',
        routes: {
          '/': (_) => const Scaffold(),
          '/edit': (_) => RoutineEditorScreen(routine: source),
        },
      ),
    ),
  );
  await tester.pumpAndSettle();
}

class MemoryTrainingRepository implements TrainingRepository {
  Routine? saved;
  Routine? updated;
  int? expectedRevision;
  bool failNextUpdate = false;
  bool conflictNextUpdate = false;
  final editIds = <String>[];
  WorkoutSessionDraft? finished;
  @override
  Future<List<Routine>> loadRoutines() async => [];
  @override
  Future<void> saveRoutine(Routine routine) async {
    saved = routine;
  }

  @override
  Future<void> updateRoutine(
    Routine routine, {
    required int expectedRevision,
    required String editId,
  }) async {
    editIds.add(editId);
    if (conflictNextUpdate) {
      conflictNextUpdate = false;
      throw const RoutineConflictException();
    }
    if (failNextUpdate) {
      failNextUpdate = false;
      throw StateError('Sin red');
    }
    updated = routine;
    this.expectedRevision = expectedRevision;
  }

  @override
  String newRoutineId() => 'routine-test';
  @override
  String newSessionId() => 'session-test';
  @override
  Future<void> finishSession(WorkoutSessionDraft draft, DateTime fin) async {
    finished = draft;
  }
}

// Doble local del contrato usado: no inicializa Firebase ni usa red.
class MemoryFirestore extends Fake implements FirebaseFirestore {
  final data = <String, Map<String, dynamic>>{};
  final readPaths = <String>[];
  int nextId = 0;
  bool failNextCommit = false;
  @override
  CollectionReference<Map<String, dynamic>> collection(String path) =>
      MemoryCollection(this, path);
  @override
  Future<T> runTransaction<T>(
    Future<T> Function(Transaction) handler, {
    Duration timeout = const Duration(seconds: 30),
    int maxAttempts = 5,
  }) async {
    final transaction = MemoryTransaction(this);
    final result = await handler(transaction);
    if (failNextCommit) {
      failNextCommit = false;
      throw StateError('Sin red');
    }
    data.addAll(transaction.pending);
    return result;
  }
}

class MemoryCollection extends Fake
    implements CollectionReference<Map<String, dynamic>> {
  final MemoryFirestore db;
  @override
  final String path;
  MemoryCollection(this.db, this.path);
  @override
  DocumentReference<Map<String, dynamic>> doc([String? id]) =>
      MemoryDocument(db, '$path/${id ?? 'auto-${db.nextId++}'}');
}

class MemoryDocument extends Fake
    implements DocumentReference<Map<String, dynamic>> {
  final MemoryFirestore db;
  @override
  final String path;
  MemoryDocument(this.db, this.path);
  @override
  String get id => path.split('/').last;
  @override
  CollectionReference<Map<String, dynamic>> collection(String name) =>
      MemoryCollection(db, '$path/$name');
}

class MemoryTransaction extends Fake implements Transaction {
  final MemoryFirestore db;
  final pending = <String, Map<String, dynamic>>{};
  MemoryTransaction(this.db);
  @override
  Future<DocumentSnapshot<T>> get<T extends Object?>(
    DocumentReference<T> ref,
  ) async {
    db.readPaths.add(ref.path);
    return MemorySnapshot<T>(db.data[ref.path] as T?);
  }

  @override
  Transaction set<T>(DocumentReference<T> ref, T data, [SetOptions? options]) {
    pending[ref.path] = Map<String, dynamic>.from(data as Map);
    return this;
  }
}

class MemorySnapshot<T extends Object?> extends Fake
    implements DocumentSnapshot<T> {
  final T? value;
  MemorySnapshot(this.value);
  @override
  bool get exists => value != null;
  @override
  T? data() => value;
}
