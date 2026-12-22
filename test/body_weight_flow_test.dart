import 'dart:async';
import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:looksmuxcle/core/models/body_weight.dart';
import 'package:looksmuxcle/core/services/body_weight_repository.dart';
import 'package:looksmuxcle/features/body_weight/body_weight_providers.dart';
import 'package:looksmuxcle/features/body_weight/body_weight_widgets.dart';
import 'package:looksmuxcle/features/progress/training_history_provider.dart';
import 'package:looksmuxcle/core/models/daily_log.dart';
import 'package:looksmuxcle/features/daily_tracking/daily_tracking_screen.dart';
import 'package:looksmuxcle/features/daily_tracking/daily_tracking_providers.dart';
import 'package:looksmuxcle/shared/widgets/stepper_input.dart';
import 'package:looksmuxcle/features/dashboard/dashboard_screen.dart';
import 'package:looksmuxcle/features/dashboard/dashboard_providers.dart';

BodyWeight measured(String id, int day, double pounds) =>
    BodyWeight.manual(id: id, day: DateTime(2026, 11, day), pounds: pounds);

class WeightMemoryRepository implements BodyWeightRepository {
  final calls = <String>[];
  final saved = <BodyWeight>[];
  bool failSave = false, failMore = false;
  bool noBodyWeights = false;
  int nextId = 0;
  final editIds = <String>[];
  List<BodyWeight> legacyWeights = const [];
  Completer<BodyWeightPage>? oldPending;
  @override
  String newId(String uid) => 'manual_${nextId++}';
  @override
  Future<void> create(String uid, BodyWeight weight) async {
    editIds.add(weight.id);
    if (failSave) {
      failSave = false;
      throw StateError('Sin red');
    }
    saved.add(weight);
  }

  @override
  Future<BodyWeightPage> page(
    String uid,
    String collection,
    DateTime cutoff, {
    Object? cursor,
    int limit = 100,
  }) async {
    calls.add('$uid/$collection/${cursor ?? 'initial'}');
    if (collection == 'dailyLogs') return BodyWeightPage(legacyWeights);
    if (noBodyWeights) return const BodyWeightPage([]);
    if (cursor != null && failMore) throw StateError('resource-exhausted');
    if (uid == 'one' && cursor != null && oldPending != null) {
      return oldPending!.future;
    }
    return cursor == null
        ? BodyWeightPage(
            [measured(uid, 18, 135)],
            cursor: 'next',
            hasMore: true,
          )
        : BodyWeightPage([measured('older', 10, 137)]);
  }
}

void main() {
  test(
    'paginación manual conserva lo cargado y no relee dailyLogs agotado',
    () async {
      final repository = WeightMemoryRepository();
      final container = ProviderContainer(
        overrides: [
          bodyWeightUidProvider.overrideWithValue('u'),
          bodyWeightRepositoryProvider.overrideWithValue(repository),
        ],
      );
      addTearDown(container.dispose);
      final sub = container.listen(
        bodyWeightHistoryProvider(TimeRange.all),
        (_, _) {},
      );
      addTearDown(sub.close);
      final first = await container.read(
        bodyWeightHistoryProvider(TimeRange.all).future,
      );
      expect(first.items.single.pesoCorporalLbs, 135);
      expect(repository.calls.length, 2);
      await container
          .read(bodyWeightHistoryProvider(TimeRange.all).notifier)
          .loadMore();
      final history = container
          .read(bodyWeightHistoryProvider(TimeRange.all))
          .requireValue;
      expect(history.items.map((w) => w.day), ['2026-11-10', '2026-11-18']);
      expect(repository.calls.where((c) => c.contains('dailyLogs')).length, 1);
    },
  );

  test(
    'error de una página conserva datos y no se reintenta automáticamente',
    () async {
      final repository = WeightMemoryRepository()..failMore = true;
      final container = ProviderContainer(
        overrides: [
          bodyWeightUidProvider.overrideWithValue('u'),
          bodyWeightRepositoryProvider.overrideWithValue(repository),
        ],
      );
      addTearDown(container.dispose);
      final sub = container.listen(
        bodyWeightHistoryProvider(TimeRange.all),
        (_, _) {},
      );
      addTearDown(sub.close);
      await container.read(bodyWeightHistoryProvider(TimeRange.all).future);
      await container
          .read(bodyWeightHistoryProvider(TimeRange.all).notifier)
          .loadMore();
      expect(
        container
            .read(bodyWeightHistoryProvider(TimeRange.all))
            .requireValue
            .items
            .length,
        1,
      );
      expect(
        container
            .read(bodyWeightHistoryProvider(TimeRange.all))
            .requireValue
            .pageError,
        isNotNull,
      );
      expect(repository.calls.length, 3);
    },
  );

  test(
    'una página de otra cuenta no se mezcla tras cambiar de usuario',
    () async {
      final repository = WeightMemoryRepository()..oldPending = Completer();
      final container = ProviderContainer(
        overrides: [
          bodyWeightUidProvider.overrideWithValue('one'),
          bodyWeightRepositoryProvider.overrideWithValue(repository),
        ],
      );
      addTearDown(container.dispose);
      final sub = container.listen(
        bodyWeightHistoryProvider(TimeRange.all),
        (_, _) {},
      );
      addTearDown(sub.close);
      await container.read(bodyWeightHistoryProvider(TimeRange.all).future);
      final pending = container
          .read(bodyWeightHistoryProvider(TimeRange.all).notifier)
          .loadMore();
      container.updateOverrides([
        bodyWeightUidProvider.overrideWithValue('two'),
        bodyWeightRepositoryProvider.overrideWithValue(repository),
      ]);
      await container.pump();
      expect(
        (await container.read(
          bodyWeightHistoryProvider(TimeRange.all).future,
        )).items.single.id,
        'two',
      );
      repository.oldPending!.complete(
        BodyWeightPage([measured('privado', 1, 130)]),
      );
      await pending;
      expect(
        container
            .read(bodyWeightHistoryProvider(TimeRange.all))
            .requireValue
            .items
            .single
            .id,
        'two',
      );
    },
  );

  testWidgets('peso vacío no guarda y requiere confirmación explícita', (
    tester,
  ) async {
    final repository = WeightMemoryRepository();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          bodyWeightUidProvider.overrideWithValue('u'),
          bodyWeightRepositoryProvider.overrideWithValue(repository),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: Consumer(
              builder: (context, ref, _) => TextButton(
                onPressed: () => showBodyWeightEntry(context, ref),
                child: const Text('Abrir'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Abrir'));
    await tester.pumpAndSettle();
    final field = find.byKey(const ValueKey('body-weight-input'));
    expect(tester.widget<TextFormField>(field).controller!.text, isEmpty);
    await tester.tap(find.text('Guardar peso'));
    await tester.pumpAndSettle();
    expect(repository.saved, isEmpty);
    await tester.enterText(field, '134,70');
    await tester.tap(find.text('Guardar peso'));
    await tester.pumpAndSettle();
    expect(repository.saved, isEmpty);
    await tester.tap(find.text('Confirmar'));
    await tester.pumpAndSettle();
    expect(repository.saved.single.pesoCorporalLbs, 134.7);
    expect(repository.saved.single.toMap().containsKey('horasSueno'), false);
  });

  testWidgets('reintentar peso conserva el ID y el valor tras fallo', (
    tester,
  ) async {
    final repository = WeightMemoryRepository()..failSave = true;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          bodyWeightUidProvider.overrideWithValue('u'),
          bodyWeightRepositoryProvider.overrideWithValue(repository),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: Consumer(
              builder: (context, ref, _) => TextButton(
                onPressed: () => showBodyWeightEntry(context, ref),
                child: const Text('Abrir'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Abrir'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('body-weight-input')),
      '135',
    );
    for (var attempt = 0; attempt < 2; attempt++) {
      await tester.tap(find.text('Guardar peso'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Confirmar'));
      await tester.pumpAndSettle();
    }
    expect(repository.editIds.toSet().length, 1);
    expect(repository.saved.single.pesoCorporalLbs, 135);
  });

  testWidgets('historial muestra fecha, medición antigua y aviso parcial', (
    tester,
  ) async {
    final repository = WeightMemoryRepository();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          bodyWeightUidProvider.overrideWithValue('u'),
          bodyWeightRepositoryProvider.overrideWithValue(repository),
        ],
        child: const MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: BodyWeightHistoryCard(range: TimeRange.all),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('18/11/2026'), findsWidgets);
    expect(find.textContaining('135.00'), findsWidgets);
    expect(find.textContaining('Vista parcial'), findsOneWidget);
    expect(find.text('Peso actual'), findsNothing);
    await tester.tap(find.text('Cargar más mediciones'));
    await tester.pumpAndSettle();
    expect(
      find.text('Variación en el rango cargado: -2.00 lb'),
      findsOneWidget,
    );
    final chart = tester.widget<LineChart>(find.byType(LineChart));
    expect(chart.data.lineBarsData.single.isCurved, false);
    expect(chart.data.lineBarsData.single.spots.map((s) => s.x), [0, 8]);
    expect(tester.takeException(), isNull);
  });

  testWidgets('guardar sueño sin pesarse no inventa un peso predeterminado', (
    tester,
  ) async {
    final repository = WeightMemoryRepository();
    final saved = <DailyLog>[];
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          todayDailyLogProvider.overrideWith((ref) async => null),
          saveDailyLogProvider.overrideWithValue((log) async => saved.add(log)),
          bodyWeightUidProvider.overrideWithValue('u'),
          bodyWeightRepositoryProvider.overrideWithValue(repository),
        ],
        child: const MaterialApp(home: DailyTrackingScreen()),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(
      find
          .descendant(
            of: find.widgetWithText(StepperInput, 'Horas de sueño'),
            matching: find.byType(IconButton),
          )
          .last,
    );
    await tester.pump(const Duration(milliseconds: 800));
    expect(saved.single.pesoCorporalLbs, 0);
    expect(repository.saved, isEmpty);
  });

  testWidgets('peso heredado indica que proviene de un registro diario', (
    tester,
  ) async {
    final repository = WeightMemoryRepository()
      ..noBodyWeights = true
      ..legacyWeights = [
        BodyWeight.fromMap(
          measured('legacy', 18, 130).toMap(),
          'legacy',
          collection: 'dailyLogs',
        ),
      ];
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          bodyWeightUidProvider.overrideWithValue('u'),
          bodyWeightRepositoryProvider.overrideWithValue(repository),
        ],
        child: const MaterialApp(home: Scaffold(body: BodyWeightQuickCard())),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.text('Último peso en registro diario: 130.00 lb · 18/11/2026'),
      findsOneWidget,
    );
    expect(find.textContaining('Última medición cargada:'), findsNothing);
  });

  testWidgets('Resumen identifica el peso heredado como registro diario', (
    tester,
  ) async {
    final legacy = BodyWeight.fromMap(
      measured('legacy_dashboard', 18, 130).toMap(),
      'legacy_dashboard',
      collection: 'dailyLogs',
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          latestBodyWeightProvider.overrideWith((ref) async => legacy),
          weeklyLoadProvider.overrideWithValue(const {}),
          weeklyTotalVolumeProvider.overrideWithValue(0),
          weeklyWorkoutCountProvider.overrideWithValue(0),
          recoveryScoreProvider.overrideWithValue(100),
          trainingTipsProvider.overrideWithValue(const []),
        ],
        child: const MaterialApp(home: DashboardScreen()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Último peso en registro diario'), findsOneWidget);
    expect(find.text('Último peso cargado'), findsNothing);
  });
}
