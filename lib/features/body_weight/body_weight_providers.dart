import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/models/body_weight.dart';
import '../../core/services/body_weight_repository.dart';
import '../../core/services/providers.dart';
import '../progress/training_history_provider.dart';

final bodyWeightUidProvider = Provider<String?>(
  (ref) => ref.watch(authStateProvider).asData?.value?.uid,
);
final bodyWeightRepositoryProvider = Provider<BodyWeightRepository>(
  (ref) => FirestoreBodyWeightRepository(),
);

class BodyWeightHistory {
  final List<BodyWeight> body;
  final List<BodyWeight> legacy;
  final Object? bodyCursor;
  final Object? legacyCursor;
  final bool moreBody, moreLegacy, loadingMore;
  final String? pageError;
  const BodyWeightHistory({
    this.body = const [],
    this.legacy = const [],
    this.bodyCursor,
    this.legacyCursor,
    this.moreBody = false,
    this.moreLegacy = false,
    this.loadingMore = false,
    this.pageError,
  });
  List<BodyWeight> get items => mergeBodyWeights(body, legacy);
  bool get hasMore => moreBody || moreLegacy;
  BodyWeightHistory status({bool loading = false, String? error}) =>
      BodyWeightHistory(
        body: body,
        legacy: legacy,
        bodyCursor: bodyCursor,
        legacyCursor: legacyCursor,
        moreBody: moreBody,
        moreLegacy: moreLegacy,
        loadingMore: loading,
        pageError: error,
      );
}

String bodyWeightError(Object error) {
  if (error.toString().contains('resource-exhausted')) {
    return 'Se alcanzó la cuota gratuita. Conservamos los datos cargados; no se reintenta automáticamente.';
  }
  return 'No se pudo cargar el peso. Comprueba la conexión y vuelve a intentarlo.';
}

final bodyWeightHistoryProvider =
    AsyncNotifierProvider.family<
      BodyWeightHistoryController,
      BodyWeightHistory,
      TimeRange
    >(BodyWeightHistoryController.new, retry: (_, _) => null);

class BodyWeightHistoryController extends AsyncNotifier<BodyWeightHistory> {
  final TimeRange range;
  BodyWeightHistoryController(this.range);
  int _generation = 0;
  late DateTime _cutoff;
  @override
  Future<BodyWeightHistory> build() async {
    _generation++;
    final day = historyCutoff(range);
    _cutoff = DateTime.utc(day.year, day.month, day.day, 6);
    final uid = ref.watch(bodyWeightUidProvider);
    if (uid == null) return const BodyWeightHistory();
    return _next(ref.watch(bodyWeightRepositoryProvider), uid, null);
  }

  Future<BodyWeightHistory> _next(
    BodyWeightRepository repository,
    String uid,
    BodyWeightHistory? previous,
  ) async {
    final pages = await Future.wait([
      previous == null || previous.moreBody
          ? repository.page(
              uid,
              'bodyWeights',
              _cutoff,
              cursor: previous?.bodyCursor,
            )
          : Future.value(BodyWeightPage(const [], cursor: previous.bodyCursor)),
      previous == null || previous.moreLegacy
          ? repository.page(
              uid,
              'dailyLogs',
              _cutoff,
              cursor: previous?.legacyCursor,
            )
          : Future.value(
              BodyWeightPage(const [], cursor: previous.legacyCursor),
            ),
    ]);
    return BodyWeightHistory(
      body: {
        for (final item in [...?previous?.body, ...pages[0].items])
          item.id: item,
      }.values.toList(),
      legacy: {
        for (final item in [...?previous?.legacy, ...pages[1].items])
          item.id: item,
      }.values.toList(),
      bodyCursor: pages[0].cursor,
      legacyCursor: pages[1].cursor,
      moreBody: pages[0].hasMore,
      moreLegacy: pages[1].hasMore,
    );
  }

  Future<void> loadMore() async {
    final previous = state.asData?.value;
    final uid = ref.read(bodyWeightUidProvider);
    if (previous == null ||
        !previous.hasMore ||
        previous.loadingMore ||
        uid == null) {
      return;
    }
    final generation = _generation;
    final repository = ref.read(bodyWeightRepositoryProvider);
    state = AsyncData(previous.status(loading: true));
    try {
      final next = await _next(repository, uid, previous);
      if (ref.mounted && generation == _generation) state = AsyncData(next);
    } catch (error) {
      if (ref.mounted && generation == _generation) {
        state = AsyncData(previous.status(error: bodyWeightError(error)));
      }
    }
  }
}

/// Última observación cargada, no peso supuesto para el día de hoy.
final latestBodyWeightProvider = FutureProvider<BodyWeight?>((ref) async {
  final history = await ref.watch(
    bodyWeightHistoryProvider(TimeRange.all).future,
  );
  final items = history.items;
  return items.isEmpty ? null : items.last;
}, retry: (_, _) => null);
