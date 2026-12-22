import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:convert';
import '../models/routine.dart';
import '../models/workout_session_draft.dart';

abstract class TrainingRepository {
  Future<List<Routine>> loadRoutines();
  Future<void> saveRoutine(Routine routine);
  Future<void> updateRoutine(
    Routine routine, {
    required int expectedRevision,
    required String editId,
  });
  String newRoutineId();
  String newSessionId();
  Future<void> finishSession(WorkoutSessionDraft draft, DateTime fin);
}

class RoutineConflictException implements Exception {
  final String message;
  const RoutineConflictException({
    this.message =
        'La rutina cambió desde que la abriste. Conserva tus cambios como una '
        'rutina nueva o vuelve a abrir la versión actual.',
  });
}

class FirestoreTrainingRepository implements TrainingRepository {
  final String uid;
  final FirebaseFirestore db;
  FirestoreTrainingRepository({required this.uid, FirebaseFirestore? firestore})
    : db = firestore ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> _collection(String name) =>
      db.collection('users').doc(uid).collection(name);

  @override
  Future<List<Routine>> loadRoutines() async {
    final snapshot = await _collection(
      'routines',
    ).orderBy('creadoEn', descending: true).limit(50).get();
    return snapshot.docs
        .map((doc) => Routine.fromMap(doc.data(), doc.id))
        .toList();
  }

  @override
  Future<void> saveRoutine(Routine routine) async {
    if (routine.validationError != null) {
      throw StateError(routine.validationError!);
    }
    if (routine.id.isEmpty) {
      throw StateError('Falta el identificador de la rutina.');
    }
    final target = _collection('routines').doc(routine.id);
    await db.runTransaction((transaction) async {
      if ((await transaction.get(target)).exists) return;
      transaction.set(target, {
        ...routine.toMap(),
        'creadoEn': FieldValue.serverTimestamp(),
      });
    });
  }

  @override
  Future<void> updateRoutine(
    Routine routine, {
    required int expectedRevision,
    required String editId,
  }) async {
    if (routine.validationError != null) {
      throw StateError(routine.validationError!);
    }
    if (routine.id.isEmpty || editId.isEmpty || expectedRevision < 0) {
      throw StateError('Falta el identificador o la revisión de la rutina.');
    }
    final target = _collection('routines').doc(routine.id);
    String content(Routine value) {
      final map = value.toMap()..remove('revision');
      return jsonEncode(map);
    }

    await db.runTransaction((transaction) async {
      final snapshot = await transaction.get(target);
      final current = snapshot.data();
      if (!snapshot.exists || current == null) {
        throw const RoutineConflictException(
          message: 'La rutina ya no existe. Puedes guardarla como nueva.',
        );
      }
      if (current['lastEditId'] == editId) {
        if (content(Routine.fromMap(current, routine.id)) == content(routine)) {
          return;
        }
        throw const RoutineConflictException();
      }
      final revision = (current['revision'] as num?)?.toInt() ?? 0;
      if (revision != expectedRevision) {
        throw const RoutineConflictException();
      }
      transaction.set(target, {
        ...current,
        ...routine.toMap(),
        'revision': revision + 1,
        'lastEditId': editId,
        'actualizadoEn': FieldValue.serverTimestamp(),
      });
    }, maxAttempts: 1);
  }

  @override
  String newRoutineId() => _collection('routines').doc().id;

  @override
  String newSessionId() => _collection('workoutSessions').doc().id;

  @override
  Future<void> finishSession(WorkoutSessionDraft draft, DateTime fin) async {
    final sets = draft.completedDocuments();
    final session = _collection('workoutSessions').doc(draft.id);
    final targets = sets.map((_) => _collection('workoutSets').doc()).toList();
    // Una sola transacción: sesión y series se guardan juntas.
    // Reintentar el mismo id de sesión no duplica series.
    await db.runTransaction((transaction) async {
      if ((await transaction.get(session)).exists) return;
      transaction.set(session, {
        'version': 1,
        'routineId': draft.routine.id,
        'rutina': draft.routine.nombre,
        'estado': 'finalizada',
        'inicio': Timestamp.fromDate(draft.inicio),
        'fecha': Timestamp.fromDate(draft.inicio),
        'trainingDayEvidence': 'sesion_registrada',
        'fin': Timestamp.fromDate(fin),
        'duracionSegundos': fin.difference(draft.inicio).inSeconds,
        'totalSeries': sets.length,
        'volumenLbs': draft.volumen,
        'plantilla': draft.routine.toMap(),
      });
      for (var i = 0; i < sets.length; i++) {
        transaction.set(targets[i], sets[i]);
      }
    });
  }
}
