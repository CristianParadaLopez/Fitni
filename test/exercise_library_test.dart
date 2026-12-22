import 'dart:io';
import 'package:looksmuxcle/core/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:looksmuxcle/core/models/exercise_definition.dart';
import 'package:looksmuxcle/features/workout/exercise_library_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late List<ExerciseDefinition> entries;
  setUpAll(() async {
    entries = await ExerciseDefinition.loadBundled();
  });

  test(
    'la biblioteca tiene identificadores únicos y fotografías locales',
    () async {
      final entries = await ExerciseDefinition.loadBundled();
      expect(entries.length, 20);
      expect(entries.map((e) => e.id).toSet().length, entries.length);
      for (final entry in entries) {
        expect(entry.instrucciones.length, greaterThanOrEqualTo(2));
        expect(
          entry.grupoMuscularRegistro,
          isIn(const [
            'Pectoral',
            'Espalda',
            'Cuadriceps',
            'Isquiosurales',
            'Gluteo',
            'Deltoides Lateral',
            'Deltoides Anterior',
            'Biceps',
            'Triceps',
            'Gemelos',
            'Abdominales',
          ]),
        );
        expect(entry.imagenes.length, 2);
        for (final path in entry.imagenes) {
          expect(File(path).existsSync(), isTrue, reason: path);
          expect(File(path).lengthSync(), greaterThan(1000), reason: path);
        }
      }
      expect(entries.where((e) => e.matches('biceps')).length, 2);
      expect(entries.where((e) => e.matches('CUADRICEPS')).length, 3);
    },
  );

  for (final width in [360.0, 1200.0]) {
    testWidgets('busca y abre una ficha a ancho $width', (tester) async {
      tester.view.physicalSize = Size(width, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: ExerciseLibraryScreen(seleccionar: true, exercises: entries),
        ),
      );
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'banca');
      await tester.pumpAndSettle();
      expect(find.text('1 resultados'), findsOneWidget);
      await tester.tap(find.text('Press de banca con barra'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      await tester.ensureVisible(find.text('Pausar'));
      await tester.tap(find.text('Pausar'));
      await tester.pumpAndSettle();
      expect(find.text('Animación del ejercicio'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('elegir devuelve el ejercicio al formulario anterior', (
    tester,
  ) async {
    ExerciseDefinition? selected;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async {
                selected = await Navigator.of(context).push<ExerciseDefinition>(
                  MaterialPageRoute(
                    builder: (_) => ExerciseLibraryScreen(
                      seleccionar: true,
                      exercises: entries,
                    ),
                  ),
                );
              },
              child: const Text('Abrir biblioteca'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Abrir biblioteca'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'banca');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Press de banca con barra'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.ensureVisible(find.text('Pausar'));
    await tester.tap(find.text('Pausar'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Usar este ejercicio'),
      200,
      scrollable: find
          .descendant(
            of: find.byType(BottomSheet),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.tap(find.text('Usar este ejercicio'));
    await tester.pumpAndSettle();
    expect(selected?.id, 'Barbell_Bench_Press_-_Medium_Grip');
    expect(find.text('Abrir biblioteca'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('filtra por músculo y muestra búsqueda sin resultados', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: ExerciseLibraryScreen(exercises: entries),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ChoiceChip, 'Abdominales'));
    await tester.pumpAndSettle();
    expect(find.text('2 resultados'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'sin coincidencias');
    await tester.pumpAndSettle();
    expect(find.text('0 resultados'), findsOneWidget);
    expect(find.textContaining('No hay coincidencias.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
