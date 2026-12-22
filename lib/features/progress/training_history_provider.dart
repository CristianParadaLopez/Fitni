import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/models/workout_set.dart';
import '../../core/models/workout_session.dart';
import '../../core/services/providers.dart';
import '../../core/services/training_history_repository.dart';

enum TimeRange { month, quarter, halfYear, year, all }

DateTime historyCutoff(TimeRange range) {
  final days = switch (range) {
    TimeRange.month => 30,
    TimeRange.quarter => 90,
    TimeRange.halfYear => 180,
    TimeRange.year => 365,
    TimeRange.all => null,
  };
  return days == null
      ? DateTime(2000)
      : DateTime.now().subtract(Duration(days: days));
}

final trainingHistoryRepositoryProvider = Provider<TrainingHistoryRepository>(
  (ref) => FirestoreTrainingHistoryRepository(),
);

class TrainingHistory {
  final List<WorkoutSet> sets;
  final List<WorkoutSession> sessions;
  final Object? setCursor;
  final Object? sessionCursor;
  final bool moreSets;
  final bool moreSessions;
  final bool loadingMore;
  final String? pageError;
  const TrainingHistory({
    this.sets = const [],
    this.sessions = const [],
    this.setCursor,
    this.sessionCursor,
    this.moreSets = false,
    this.moreSessions = false,
    this.loadingMore = false,
    this.pageError,
  });
  bool get hasMore => moreSets || moreSessions;

  TrainingHistory withStatus({bool loading = false, String? error}) =>
      TrainingHistory(
        sets: sets,
        sessions: sessions,
        setCursor: setCursor,
        sessionCursor: sessionCursor,
        moreSets: moreSets,
        moreSessions: moreSessions,
        loadingMore: loading,
        pageError: error,
      );
}

String historyError(Object error) {
  final text = error.toString();
  if (text.contains('resource-exhausted')) {
    return 'Se alcanzó la cuota de Firebase. Conservamos los datos cargados; '
        'espera al restablecimiento de la cuota antes de reintentar.';
  }
  if (text.contains('failed-precondition')) {
    return 'La consulta necesita un índice de Firestore. Revisa la configuración.';
  }
  return 'No se pudo cargar el historial. Comprueba la conexión y vuelve a intentarlo.';
}

final trainingHistoryProvider =
    AsyncNotifierProvider.family<
      TrainingHistoryController,
      TrainingHistory,
      TimeRange
    >(TrainingHistoryController.new, retry: (_, _) => null);

final exerciseRecordHistoryProvider =
    AsyncNotifierProvider.family<
      TrainingHistoryController,
      TrainingHistory,
      ({TimeRange range, String ids})
    >(
      (scope) => TrainingHistoryController(scope.range, exerciseIds: scope.ids),
      retry: (_, _) => null,
    );

class TrainingHistoryController extends AsyncNotifier<TrainingHistory> {
  final TimeRange range;
  final String? exerciseIds;
  TrainingHistoryController(this.range, {this.exerciseIds});
  int _generation = 0;
  late DateTime _cutoff;

  @override
  Future<TrainingHistory> build() async {
    _generation++;
    _cutoff = historyCutoff(range);
    final uid = ref.watch(authStateProvider).asData?.value?.uid;
    if (uid == null) return const TrainingHistory();
    final repository = ref.watch(trainingHistoryRepositoryProvider);
    return _next(repository, uid, _cutoff, null);
  }

  Future<TrainingHistory> _next(
    TrainingHistoryRepository repository,
    String uid,
    DateTime cutoff,
    TrainingHistory? previous,
  ) async {
    final pages = await Future.wait<Object>([
      previous == null || previous.moreSets
          ? (exerciseIds == null
                ? repository.sets(uid, cutoff, cursor: previous?.setCursor)
                : repository.exerciseSets(
                    uid,
                    cutoff,
                    exerciseIds!.split(','),
                    cursor: previous?.setCursor,
                  ))
          : Future.value(
              HistoryPage<WorkoutSet>(const [], cursor: previous.setCursor),
            ),
      exerciseIds == null && (previous == null || previous.moreSessions)
          ? repository.sessions(uid, cutoff, cursor: previous?.sessionCursor)
          : Future.value(
              HistoryPage<WorkoutSession>(
                const [],
                cursor: previous?.sessionCursor,
              ),
            ),
    ]);
    final sets = pages[0] as HistoryPage<WorkoutSet>;
    final sessions = pages[1] as HistoryPage<WorkoutSession>;
    return TrainingHistory(
      sets: {
        for (final s in [...?previous?.sets, ...sets.items]) s.id: s,
      }.values.toList(),
      sessions: {
        for (final s in [...?previous?.sessions, ...sessions.items]) s.id: s,
      }.values.toList(),
      setCursor: sets.cursor,
      sessionCursor: sessions.cursor,
      moreSets: sets.hasMore,
      moreSessions: sessions.hasMore,
    );
  }

  Future<void> loadMore() async {
    final previous = state.asData?.value;
    if (previous == null || !previous.hasMore || previous.loadingMore) return;
    final uid = ref.read(authStateProvider).value?.uid;
    if (uid == null) return;
    final generation = _generation;
    final repository = ref.read(trainingHistoryRepositoryProvider);
    state = AsyncData(previous.withStatus(loading: true));
    try {
      final next = await _next(repository, uid, _cutoff, previous);
      if (ref.mounted && generation == _generation) state = AsyncData(next);
    } catch (error) {
      if (ref.mounted && generation == _generation) {
        state = AsyncData(previous.withStatus(error: historyError(error)));
      }
    }
  }
}
