import 'package:cloud_firestore/cloud_firestore.dart';

class FirestoreService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  CollectionReference _userCol(String uid, String collection) {
    return _db.collection('users').doc(uid).collection(collection);
  }

  DocumentReference _userDoc(String uid, String collection, String docId) {
    return _userCol(uid, collection).doc(docId);
  }

  Stream<List<T>> streamCollection<T>(
    String uid,
    String collection,
    T Function(Map<String, dynamic> data, String id) fromMap, {
    Query Function(Query query)? queryBuilder,
  }) {
    Query query = _userCol(uid, collection);
    if (queryBuilder != null) {
      query = queryBuilder(query);
    }
    return query.snapshots().map(
      (snap) => snap.docs
          .map((doc) => fromMap(doc.data() as Map<String, dynamic>, doc.id))
          .toList(),
    );
  }

  Future<List<T>> getCollection<T>(
    String uid,
    String collection,
    T Function(Map<String, dynamic> data, String id) fromMap, {
    Query Function(Query query)? queryBuilder,
  }) async {
    Query query = _userCol(uid, collection);
    if (queryBuilder != null) {
      query = queryBuilder(query);
    }
    final snap = await query.get();
    return snap.docs
        .map((doc) => fromMap(doc.data() as Map<String, dynamic>, doc.id))
        .toList();
  }

  Stream<T?> streamDocument<T>(
    String uid,
    String collection,
    String docId,
    T Function(Map<String, dynamic> data) fromMap,
  ) {
    return _userDoc(uid, collection, docId).snapshots().map((doc) {
      if (!doc.exists) return null;
      return fromMap(doc.data() as Map<String, dynamic>);
    });
  }

  Future<T?> getDocument<T>(
    String uid,
    String collection,
    String docId,
    T Function(Map<String, dynamic> data) fromMap,
  ) async {
    final doc = await _userDoc(uid, collection, docId).get();
    if (!doc.exists) return null;
    return fromMap(doc.data() as Map<String, dynamic>);
  }

  Future<void> setDocument(
    String uid,
    String collection,
    String docId,
    Map<String, dynamic> data, {
    bool merge = false,
  }) {
    return _userDoc(uid, collection, docId).set(data, SetOptions(merge: merge));
  }

  Future<void> updateDocument(
    String uid,
    String collection,
    String docId,
    Map<String, dynamic> data,
  ) {
    return _userDoc(uid, collection, docId).update(data);
  }

  Future<String> addDocument(
    String uid,
    String collection,
    Map<String, dynamic> data,
  ) async {
    final doc = await _userCol(uid, collection).add(data);
    return doc.id;
  }

  Future<void> deleteDocument(String uid, String collection, String docId) {
    return _userDoc(uid, collection, docId).delete();
  }

  Future<void> updateDocuments(
    String uid,
    String collection,
    List<MapEntry<String, Map<String, dynamic>>> updates,
  ) async {
    for (var index = 0; index < updates.length; index += 450) {
      final end = index + 450 < updates.length ? index + 450 : updates.length;
      final batch = _db.batch();
      for (final entry in updates.sublist(index, end)) {
        if (entry.key.trim().isEmpty) continue;
        batch.set(
          _userDoc(uid, collection, entry.key),
          entry.value,
          SetOptions(merge: true),
        );
      }
      await batch.commit();
    }
  }

  Future<void> deleteDocuments(
    String uid,
    String collection,
    List<String> documentIds,
  ) async {
    for (var index = 0; index < documentIds.length; index += 450) {
      final end = index + 450 < documentIds.length
          ? index + 450
          : documentIds.length;
      final batch = _db.batch();
      for (final id in documentIds.sublist(index, end)) {
        if (id.trim().isNotEmpty) {
          batch.delete(_userDoc(uid, collection, id));
        }
      }
      await batch.commit();
    }
  }
}
