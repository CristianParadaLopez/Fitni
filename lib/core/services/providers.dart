import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'auth_service.dart';
import 'firestore_service.dart';

final authServiceProvider = Provider((ref) => AuthService());

final authStateProvider = StreamProvider(
  (ref) => ref.watch(authServiceProvider).authStateChanges,
);

final firestoreServiceProvider = Provider((ref) => FirestoreService());
