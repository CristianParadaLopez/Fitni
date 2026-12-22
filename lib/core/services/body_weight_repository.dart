import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/body_weight.dart';

class BodyWeightPage {
  final List<BodyWeight> items;
  final Object? cursor;
  final bool hasMore;
  const BodyWeightPage(this.items, {this.cursor, this.hasMore = false});
}

abstract class BodyWeightRepository {
  Future<BodyWeightPage> page(
    String uid,
    String collection,
    DateTime cutoff, {
    Object? cursor,
    int limit = 100,
  });
  String newId(String uid);
  Future<void> create(String uid, BodyWeight weight);
}

class FirestoreBodyWeightRepository implements BodyWeightRepository {
  final FirebaseFirestore db;
  FirestoreBodyWeightRepository({FirebaseFirestore? firestore})
    : db = firestore ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> _collection(
    String uid,
    String name,
  ) {
    if (!RegExp(r'^[A-Za-z0-9_-]{1,128}$').hasMatch(uid) ||
        !['bodyWeights', 'dailyLogs'].contains(name)) {
      throw ArgumentError('Destino de peso no admitido.');
    }
    return db.collection('users').doc(uid).collection(name);
  }

  @override
  Future<BodyWeightPage> page(
    String uid,
    String collection,
    DateTime cutoff, {
    Object? cursor,
    int limit = 100,
  }) async {
    if (limit < 1 || limit > 100) {
      throw ArgumentError('Página de peso inválida.');
    }
    Query<Map<String, dynamic>> query = _collection(uid, collection)
        .where('fecha', isGreaterThanOrEqualTo: Timestamp.fromDate(cutoff))
        .orderBy('fecha', descending: true)
        .limit(limit);
    if (cursor != null) {
      final doc = cursor as DocumentSnapshot<Map<String, dynamic>>;
      if (!doc.reference.path.startsWith('users/$uid/$collection/')) {
        throw ArgumentError('El cursor pertenece a otra cuenta o colección.');
      }
      query = query.startAfterDocument(doc);
    }
    final snapshot = await query.get();
    final items = <BodyWeight>[];
    for (final doc in snapshot.docs) {
      final data = doc.data();
      final value = data['pesoCorporalLbs'];
      if (collection == 'dailyLogs' &&
          (value is! num || !value.isFinite || value <= 0)) {
        continue;
      }
      items.add(BodyWeight.fromMap(data, doc.id, collection: collection));
    }
    return BodyWeightPage(
      items,
      cursor: snapshot.docs.isEmpty ? cursor : snapshot.docs.last,
      hasMore: snapshot.docs.length == limit,
    );
  }

  @override
  String newId(String uid) => _collection(uid, 'bodyWeights').doc().id;

  @override
  Future<void> create(String uid, BodyWeight weight) async {
    if (weight.collection != 'bodyWeights' ||
        !RegExp(r'^[A-Za-z0-9_-]{1,128}$').hasMatch(weight.id)) {
      throw ArgumentError('Identificador de peso inválido.');
    }
    final target = _collection(uid, 'bodyWeights').doc(weight.id);
    await db.runTransaction((transaction) async {
      final current = await transaction.get(target);
      if (current.exists) {
        final data = current.data()!;
        if (data['pesoCorporalLbs'] == weight.pesoCorporalLbs &&
            data['fechaDia'] == weight.day &&
            data['sourceKind'] == 'manual' &&
            weight.toMap()['sourceKind'] == 'manual') {
          return;
        }
        throw StateError('Ya existe otra medición. No se modificó.');
      }
      transaction.set(target, weight.toMap());
    }, maxAttempts: 1);
  }
}
