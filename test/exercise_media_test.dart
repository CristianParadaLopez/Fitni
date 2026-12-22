import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:looksmuxcle/core/data/exercise_animation_assets.dart';
import 'package:looksmuxcle/core/models/exercise_definition.dart';
import 'package:looksmuxcle/core/models/routine.dart';
import 'package:looksmuxcle/shared/widgets/exercise_media.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late List<ExerciseDefinition> exercises;
  setUpAll(() async {
    exercises = await ExerciseDefinition.loadBundled();
  });

  test(
    'las animaciones asignadas son GIF reales de varios fotogramas y 180 px',
    () async {
      expect(exerciseAnimationAssets, hasLength(19));
      for (final path in exerciseAnimationAssets.values) {
        final bytes = await File(path).readAsBytes();
        final codec = await ui.instantiateImageCodec(bytes);
        expect(codec.frameCount, greaterThan(1), reason: path);
        final frame = await codec.getNextFrame();
        expect(frame.image.width, 180);
        expect(frame.image.height, 180);
        frame.image.dispose();
        codec.dispose();
      }
    },
  );

  test(
    'una rutina guardada antes del cambio obtiene animación por su id local',
    () {
      final row = RoutineExercise(exercise: exercises.first);
      final previousMap = row.toMap();
      expect(
        (previousMap['exercise'] as Map).containsKey('animacionAsset'),
        isFalse,
      );
      final restored = RoutineExercise.fromMap(previousMap);
      expect(
        restored.exercise.animacionAsset,
        exerciseAnimationAssets[exercises.first.id],
      );
      expect(restored.toMap(), previousMap);
    },
  );

  testWidgets('permite pausar y reanudar la demostración', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ExerciseAnimationPlayer(exercise: exercises.first),
        ),
      ),
    );
    await tester.pump();
    expect(find.text('Pausar'), findsOneWidget);
    await tester.tap(find.text('Pausar'));
    await tester.pump();
    expect(find.text('Reproducir'), findsOneWidget);
    final ticker = find.descendant(
      of: find.byType(ExerciseAnimationPlayer),
      matching: find.byType(TickerMode),
    );
    expect(tester.widget<TickerMode>(ticker).enabled, isFalse);
    await tester.tap(find.text('Reproducir'));
    await tester.pump();
    expect(tester.widget<TickerMode>(ticker).enabled, isTrue);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump();
    expect(tester.widget<TickerMode>(ticker).enabled, isFalse);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(tester.widget<TickerMode>(ticker).enabled, isTrue);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('respeta la reducción de movimiento', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: Scaffold(
            body: ExerciseAnimationPlayer(exercise: exercises.first),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.textContaining('accesibilidad'), findsOneWidget);
    final ticker = find.descendant(
      of: find.byType(ExerciseAnimationPlayer),
      matching: find.byType(TickerMode),
    );
    expect(tester.widget<TickerMode>(ticker).enabled, isFalse);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('no muestra otra variante si falta correspondencia', (
    tester,
  ) async {
    final hip = exercises.firstWhere((e) => e.id == 'Barbell_Hip_Thrust');
    expect(hip.animacionAsset, isNull);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: ExerciseAnimationPlayer(exercise: hip)),
      ),
    );
    await tester.pump();
    expect(find.text('Este ejercicio aún no tiene animación.'), findsOneWidget);
    expect(find.byType(Image), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });
}
