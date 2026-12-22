import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:looksmuxcle/core/theme/app_theme.dart';
import 'package:looksmuxcle/features/home/home_shell.dart';

void main() {
  testWidgets('navegación móvil bajo demanda y acceso a las secciones de Más', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final opened = <int>[];
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: HomeShell(
          pageBuilders: List.generate(
            6,
            (i) => (context) {
              opened.add(i);
              return Scaffold(body: Center(child: Text('Contenido $i')));
            },
          ),
        ),
      ),
    );
    expect(opened, [0]);
    expect(find.text('Más'), findsOneWidget);
    await tester.tap(find.text('Más'));
    await tester.pumpAndSettle();
    expect(opened, [0]);
    await tester.tap(find.text('Fatiga'));
    await tester.pumpAndSettle();
    expect(opened, [0, 1]);
    expect(find.text('Contenido 1'), findsOneWidget);
    await tester.tap(find.text('Entreno'));
    await tester.pumpAndSettle();
    expect(opened, [0, 1, 2]);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'en pantalla ancha muestra las seis secciones en la barra lateral',
    (tester) async {
      tester.view.physicalSize = const Size(1200, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: HomeShell(
            pageBuilders: List.generate(
              6,
              (i) =>
                  (_) => Scaffold(body: Center(child: Text('Contenido $i'))),
            ),
          ),
        ),
      );
      expect(find.byType(NavigationRail), findsOneWidget);
      expect(find.text('Ajustes'), findsOneWidget);
      await tester.tap(find.text('Progreso'));
      await tester.pumpAndSettle();
      expect(find.text('Contenido 4'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
