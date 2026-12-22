// Vista previa local con datos de ejemplo. No inicializa Firebase.
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:looksmuxcle/core/models/exercise_definition.dart';
import 'package:looksmuxcle/core/models/routine.dart';
import 'package:looksmuxcle/core/models/workout_session_draft.dart';
import 'package:looksmuxcle/core/services/training_repository.dart';
import 'package:looksmuxcle/core/theme/app_theme.dart';
import 'package:looksmuxcle/features/home/home_shell.dart';
import 'package:looksmuxcle/features/workout/exercise_library_screen.dart';
import 'package:looksmuxcle/features/workout/routine_providers.dart';
import 'package:looksmuxcle/features/workout/workout_hub_screen.dart';
import 'package:looksmuxcle/features/workout/workout_providers.dart';
import 'package:looksmuxcle/features/workout/workout_session_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(await buildVisualPreview(screen: Uri.base.queryParameters['screen']));
}

Future<Widget> buildVisualPreview({String? screen}) async {
  final exercises = await ExerciseDefinition.loadBundled();
  final routine = Routine(
    id: 'ejemplo',
    nombre: 'Pecho y tríceps',
    ejercicios: [
      for (final i in [0, 1, 16])
        RoutineExercise(exercise: exercises[i], series: 3, reps: 10),
    ],
  );
  final repository = _PreviewRepository([routine]);
  final draft = WorkoutSessionDraft(
    id: 'ejemplo-sesion',
    routine: routine,
    inicio: DateTime.now(),
  );
  final first = draft.ejercicios.first.series.first;
  first.peso = 45;
  first.reps = 10;
  first.rir = 2;
  first.completada = true;
  first.fechaCompletada = DateTime.now();
  final Widget home;
  if (screen == 'session') {
    home = WorkoutSessionScreen(draft: draft);
  } else if (screen == 'library') {
    home = ExerciseLibraryScreen(exercises: exercises);
  } else {
    home = HomeShell(
      initialIndex: 2,
      pageBuilders: [
        (_) => const _PreviewPlaceholder('Hoy'),
        (_) => const _PreviewPlaceholder('Fatiga'),
        (_) => const WorkoutHubScreen(),
        (_) => const _PreviewPlaceholder('Resumen'),
        (_) => const _PreviewPlaceholder('Progreso'),
        (_) => const _PreviewPlaceholder('Ajustes'),
      ],
    );
  }
  return ProviderScope(
    overrides: [
      trainingRepositoryProvider.overrideWithValue(repository),
      bundledExercisesProvider.overrideWith((ref) async => exercises),
      recentWorkoutSetsProvider.overrideWith((ref) async => []),
    ],
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      locale: const Locale('es'),
      supportedLocales: const [Locale('es')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      builder: (context, child) => Banner(
        message: 'VISTA PREVIA',
        textStyle: const TextStyle(
          fontFamily: 'Roboto',
          fontSize: 10,
          color: Colors.white,
          fontWeight: FontWeight.w700,
        ),
        location: BannerLocation.topEnd,
        child: child!,
      ),
      home: home,
    ),
  );
}

class _PreviewRepository implements TrainingRepository {
  final List<Routine> routines;
  int _next = 0;
  _PreviewRepository(this.routines);
  @override
  Future<List<Routine>> loadRoutines() async => routines;
  @override
  Future<void> saveRoutine(Routine routine) async {
    routines.insert(0, routine);
  }

  @override
  Future<void> updateRoutine(
    Routine routine, {
    required int expectedRevision,
    required String editId,
  }) async {
    final index = routines.indexWhere((item) => item.id == routine.id);
    if (index < 0) throw StateError('La rutina ya no existe.');
    routines[index] = routine;
  }

  @override
  String newRoutineId() => 'vista-previa-rutina-${_next++}';
  @override
  String newSessionId() => 'vista-previa-sesion-${_next++}';
  @override
  Future<void> finishSession(WorkoutSessionDraft draft, DateTime fin) async {}
}

class _PreviewPlaceholder extends StatelessWidget {
  final String title;
  const _PreviewPlaceholder(this.title);
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(title)),
    body: const Center(child: Text('Vista previa sin conexión a Firebase.')),
  );
}
