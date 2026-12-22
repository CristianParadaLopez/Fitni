import 'dart:async';
import 'package:looksmuxcle/core/models/exercise_definition.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:looksmuxcle/core/models/workout_set.dart';
import 'package:looksmuxcle/core/models/workout_session.dart';
import 'package:looksmuxcle/core/services/providers.dart';
import 'package:looksmuxcle/core/services/training_history_repository.dart';
import 'package:looksmuxcle/core/utils/training_analytics.dart';
import 'package:looksmuxcle/features/progress/history_records_card.dart';
import 'package:looksmuxcle/features/progress/progress_providers.dart';

WorkoutSet record(String id, {Map<String, dynamic> extra = const {}}) =>
    WorkoutSet.fromMap({
      'fecha': Timestamp.fromDate(DateTime.utc(2024, 1, 2, 6)),
      'fechaDia': '2024-01-02',
      'ejercicio': 'Press de banca con barra',
      'ejercicioCanonico': 'Press de banca con barra',
      'ejercicioOriginal': 'Pecho barra (dolor)',
      'grupoMuscular': 'pectoral',
      'tipoSerie': 'efectiva',
      'pesoLbs': 100,
      'reps': 8,
      'exerciseDefinitionId': 'press_barra',
      'gymId': 'v_five',
      'equipmentId': 'barra_1',
      'load': {'recordedUnit': 'lb', 'recordedValue': 55},
      'metricEligibility': {'personalRecords': false},
      ...extra,
    }, id);

class _User implements User {
  @override
  final String uid;
  _User(this.uid);
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _HistoryRepository implements TrainingHistoryRepository {
  int setReads = 0, sessionReads = 0;
  List<String>? selectedIds;
  @override
  Future<HistoryPage<WorkoutSet>> exerciseSets(
    String uid,
    DateTime cutoff,
    List<String> ids, {
    Object? cursor,
  }) {
    selectedIds = ids;
    return sets(uid, cutoff, cursor: cursor);
  }

  bool failMore = false;
  final cutoffs = <DateTime>[];
  @override
  Future<HistoryPage<WorkoutSet>> sets(
    String uid,
    DateTime cutoff, {
    Object? cursor,
  }) async {
    setReads++;
    cutoffs.add(cutoff);
    if (cursor != null && failMore) throw Exception('resource-exhausted');
    return cursor == null
        ? HistoryPage([record('one')], cursor: 'next', hasMore: true)
        : HistoryPage([record('one'), record('two')], cursor: 'end');
  }

  @override
  Future<HistoryPage<WorkoutSession>> sessions(
    String uid,
    DateTime cutoff, {
    Object? cursor,
  }) async {
    sessionReads++;
    return HistoryPage([
      WorkoutSession(
        id: 'attendance-only',
        fecha: DateTime(2024, 1, 3),
        partial: true,
      ),
    ]);
  }
}

class _AccountRepository extends _HistoryRepository {
  final pending = Completer<HistoryPage<WorkoutSet>>();
  @override
  Future<HistoryPage<WorkoutSet>> sets(
    String uid,
    DateTime cutoff, {
    Object? cursor,
  }) async {
    if (uid == 'one' && cursor != null) return pending.future;
    return HistoryPage([record(uid)], cursor: 'next', hasMore: uid == 'one');
  }

  @override
  Future<HistoryPage<WorkoutSession>> sessions(
    String uid,
    DateTime cutoff, {
    Object? cursor,
  }) async => const HistoryPage([]);
}

void main() {
  test(
    'cambiar de usuario descarta incluso una página anterior pendiente',
    () async {
      final auth = StreamController<User?>();
      final repository = _AccountRepository();
      final container = ProviderContainer(
        overrides: [
          authStateProvider.overrideWith((ref) => auth.stream),
          trainingHistoryRepositoryProvider.overrideWithValue(repository),
        ],
      );
      addTearDown(() async {
        container.dispose();
        await auth.close();
      });
      final changed = Completer<void>();
      final authSubscription = container.listen(authStateProvider, (_, next) {
        if (next.asData?.value?.uid == 'two' && !changed.isCompleted) {
          changed.complete();
        }
      });
      addTearDown(authSubscription.close);
      auth.add(_User('one'));
      await container.read(authStateProvider.future);
      final historySubscription = container.listen(
        trainingHistoryProvider(TimeRange.all),
        (_, _) {},
      );
      addTearDown(historySubscription.close);
      expect(
        (await container.read(
          trainingHistoryProvider(TimeRange.all).future,
        )).sets.single.id,
        'one',
      );
      final oldPage = container
          .read(trainingHistoryProvider(TimeRange.all).notifier)
          .loadMore();
      auth.add(_User('two'));
      await changed.future;
      await container.pump();
      expect(
        (await container.read(
          trainingHistoryProvider(TimeRange.all).future,
        )).sets.single.id,
        'two',
      );
      repository.pending.complete(HistoryPage([record('old-private-record')]));
      await oldPage;
      expect(
        container
            .read(trainingHistoryProvider(TimeRange.all))
            .requireValue
            .sets
            .single
            .id,
        'two',
      );
    },
  );

  test(
    'puentes explícitos conservan el identificador visual de la biblioteca',
    () {
      final exercise = ExerciseDefinition(
        id: 'Lying_Triceps_Press',
        nombre: 'Press francés con barra',
        grupoMuscular: 'Tríceps',
        equipo: 'Barra',
        imagenes: const [],
        instrucciones: const [],
      );
      expect(exercise.id, 'Lying_Triceps_Press');
      expect(exercise.recordId, 'french_press_barbell');
      expect(TrainingAnalytics.muscleLabel('gluteos'), 'Glúteos');
      expect(TrainingAnalytics.muscleLabel('Glúteo'), 'Glúteos');
    },
  );

  test(
    'cuenta series sin RPE, un drop es una serie y excluye aproximación/no hecha',
    () {
      final sets = [
        record(
          'drop',
          extra: {
            'segments': [
              {'reps': 8},
              {'reps': 3},
            ],
          },
        ),
        record('old-drop-continuation', extra: {'segmentoSerie': 2}),
        record('warmup', extra: {'tipoSerie': 'aproximacion'}),
        record('not-done', extra: {'completed': false}),
      ];
      expect(TrainingAnalytics.weeklySets(sets).values.single, 1);
      expect(TrainingAnalytics.muscleSets(sets), {'Pectoral': 1});
    },
  );

  test(
    'asistencia conserva días sin series y no incluye notas de otra persona',
    () {
      final own = WorkoutSession.fromMap({
        'inicio': Timestamp.fromDate(DateTime(2024, 1, 3)),
        'trainingDayEvidence': 'nota_original_con_series',
        'completeness': {'status': 'partial'},
      }, 'own');
      final other = WorkoutSession.fromMap({
        'inicio': Timestamp.fromDate(DateTime(2024, 1, 4)),
        'trainingDayEvidence': 'nota_original_con_series',
        'ownershipOther': true,
      }, 'other');
      expect(own.partial, true);
      expect(TrainingAnalytics.attendance([record('set')], [own, other]), [
        DateTime(2024, 1, 2),
        DateTime(2024, 1, 3),
      ]);
    },
  );

  test(
    'preserva día civil y metadatos al serializar sin reescribir la fecha',
    () {
      final set = record(
        'a',
        extra: {
          'fecha': Timestamp.fromDate(DateTime.utc(2024, 1, 3, 1)),
          'rpeRange': [8, 9],
        },
      );
      expect(TrainingAnalytics.dayOf(set), DateTime(2024, 1, 2));
      expect(
        set.toMap()['fecha'],
        Timestamp.fromDate(DateTime.utc(2024, 1, 3, 1)),
      );
      expect(set.toMap()['metricEligibility'], {'personalRecords': false});
      expect(set.toMap()['rpeRange'], [8, 9]);
    },
  );

  test(
    'no estima marcas sin verificar ni con placas, asistencias o parciales',
    () {
      final valid = <String, dynamic>{
        'comparisonVerified': true,
        'comparabilityKey': 'barra_1_lb',
        'metricEligibility': {'personalRecords': true},
      };
      expect(TrainingAnalytics.eligibleForStrengthChart(record('a')), false);
      expect(
        TrainingAnalytics.eligibleForStrengthChart(record('a', extra: valid)),
        true,
      );
      for (final change in [
        {'assistanceReps': 2},
        {
          'load': {'unit': 'plates'},
        },
        {
          'segments': [
            {'reps': 7, 'partialReps': 1},
          ],
        },
        {
          'segments': [
            {'reps': 8},
            {'reps': 3},
          ],
        },
        {'reps': 20},
        {'revisionNecesaria': true},
      ]) {
        expect(
          TrainingAnalytics.eligibleForStrengthChart(
            record('a', extra: {...valid, ...change}),
          ),
          false,
          reason: '$change',
        );
      }
    },
  );

  test(
    'paginación explícita, caché, deduplicación y cuota sin perder datos',
    () async {
      final repository = _HistoryRepository();
      final container = ProviderContainer(
        overrides: [
          authStateProvider.overrideWith((ref) => Stream.value(_User('one'))),
          trainingHistoryRepositoryProvider.overrideWithValue(repository),
        ],
      );
      addTearDown(container.dispose);
      final authSubscription = container.listen(authStateProvider, (_, _) {});
      addTearDown(authSubscription.close);
      await container.read(authStateProvider.future);
      final historySubscription = container.listen(
        trainingHistoryProvider(TimeRange.all),
        (_, _) {},
      );
      addTearDown(historySubscription.close);
      final initial = await container.read(
        trainingHistoryProvider(TimeRange.all).future,
      );
      expect(initial.sets.length, 1);
      expect(initial.sessions.length, 1);
      expect(initial.hasMore, true);
      expect(repository.setReads, 1);
      await container.read(trainingHistoryProvider(TimeRange.all).future);
      expect(repository.setReads, 1);
      repository.failMore = true;
      await container
          .read(trainingHistoryProvider(TimeRange.all).notifier)
          .loadMore();
      final failed = container
          .read(trainingHistoryProvider(TimeRange.all))
          .requireValue;
      expect(failed.sets.length, 1);
      expect(failed.pageError, contains('cuota'));
      repository.failMore = false;
      await container
          .read(trainingHistoryProvider(TimeRange.all).notifier)
          .loadMore();
      final finished = container
          .read(trainingHistoryProvider(TimeRange.all))
          .requireValue;
      expect(finished.sets.map((s) => s.id), ['one', 'two']);
      expect(finished.hasMore, false);
      expect(repository.sessionReads, 1);
      expect(repository.cutoffs.toSet().length, 1);
      await container
          .read(trainingHistoryProvider(TimeRange.all).notifier)
          .loadMore();
      expect(repository.setReads, 3);
      final scope = (range: TimeRange.all, ids: 'press_barra');
      final subscription = container.listen(
        exerciseRecordHistoryProvider(scope),
        (_, _) {},
      );
      addTearDown(subscription.close);
      await container.read(exerciseRecordHistoryProvider(scope).future);
      expect(repository.selectedIds, ['press_barra']);
      expect(repository.sessionReads, 1);
    },
  );

  for (final width in [360.0, 1200.0]) {
    testWidgets('registros en español y contexto a ${width.toInt()} px', (
      tester,
    ) async {
      tester.view.physicalSize = Size(width, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      const exercise = 'Press de banca con barra';
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            exerciseQueryProvider((
              exercise: exercise,
              range: TimeRange.quarter,
            )).overrideWith((ref) => null),
            exerciseHistoryProvider((
              exercise: exercise,
              range: TimeRange.quarter,
            )).overrideWith(
              (ref) => [
                record(
                  'one',
                  extra: {
                    'notasOriginales': ['1 serie 55lbs 8r'],
                  },
                ),
                record(
                  'two',
                  extra: {
                    'load': {'value': 7, 'unit': 'plates'},
                  },
                ),
              ],
            ),
          ],
          child: const MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: ExerciseRecordsCard(
                  exercise: exercise,
                  range: TimeRange.quarter,
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('deben estar verificados'), findsOneWidget);
      expect(find.textContaining('7 placas'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
