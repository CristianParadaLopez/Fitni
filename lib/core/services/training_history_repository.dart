import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/workout_set.dart';
import '../models/workout_session.dart';

class HistoryPage<T> {
  final List<T> items;
  final Object? cursor;
  final bool hasMore;
  const HistoryPage(this.items, {this.cursor, this.hasMore = false});
}

abstract class TrainingHistoryRepository {
  Future<HistoryPage<WorkoutSet>> exerciseSets(
    String uid,
    DateTime cutoff,
    List<String> ids, {
    Object? cursor,
  });
  Future<HistoryPage<WorkoutSet>> sets(
    String uid,
    DateTime cutoff, {
    Object? cursor,
  });
  Future<HistoryPage<WorkoutSession>> sessions(
    String uid,
    DateTime cutoff, {
    Object? cursor,
  });
}

class FirestoreTrainingHistoryRepository implements TrainingHistoryRepository {
  static const pageSize = 200;
  final FirebaseFirestore db;
  FirestoreTrainingHistoryRepository({FirebaseFirestore? firestore})
    : db = firestore ?? FirebaseFirestore.instance;

  Future<HistoryPage<T>> _page<T>(
    String uid,
    String collection,
    String dateField,
    DateTime cutoff,
    T Function(Map<String, dynamic>, String) decode,
    Object? cursor, {
    List<String>? exerciseIds,
  }) async {
    if (uid.isEmpty) throw ArgumentError('Falta el usuario.');
    Query<Map<String, dynamic>> query = db
        .collection('users')
        .doc(uid)
        .collection(collection)
        .where(dateField, isGreaterThanOrEqualTo: Timestamp.fromDate(cutoff))
        .orderBy(dateField, descending: true)
        .limit(pageSize);
    if (exerciseIds != null) {
      if (exerciseIds.isEmpty || exerciseIds.length > 10) {
        throw ArgumentError(
          'La consulta requiere entre 1 y 10 identidades explícitas.',
        );
      }
      query = query.where('exerciseDefinitionId', whereIn: exerciseIds);
    }
    if (cursor != null) {
      query = query.startAfterDocument(
        cursor as DocumentSnapshot<Map<String, dynamic>>,
      );
    }
    final snapshot = await query.get();
    return HistoryPage(
      snapshot.docs.map((doc) => decode(doc.data(), doc.id)).toList(),
      cursor: snapshot.docs.isEmpty ? cursor : snapshot.docs.last,
      hasMore: snapshot.docs.length == pageSize,
    );
  }

  @override
  Future<HistoryPage<WorkoutSet>> exerciseSets(
    String uid,
    DateTime cutoff,
    List<String> ids, {
    Object? cursor,
  }) => _page(
    uid,
    'workoutSets',
    'fecha',
    cutoff,
    WorkoutSet.fromMap,
    cursor,
    exerciseIds: ids,
  );

  @override
  Future<HistoryPage<WorkoutSet>> sets(
    String uid,
    DateTime cutoff, {
    Object? cursor,
  }) => _page(uid, 'workoutSets', 'fecha', cutoff, WorkoutSet.fromMap, cursor);

  @override
  Future<HistoryPage<WorkoutSession>> sessions(
    String uid,
    DateTime cutoff, {
    Object? cursor,
  }) =>
      // Las sesiones previas de la app ya guardaban inicio.
      _page(
        uid,
        'workoutSessions',
        'inicio',
        cutoff,
        WorkoutSession.fromMap,
        cursor,
      );
}
