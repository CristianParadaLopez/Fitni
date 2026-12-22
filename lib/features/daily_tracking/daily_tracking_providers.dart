import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/models/daily_log.dart';
import '../../core/services/providers.dart';

String _dailyDocId(DateTime date) {
  return '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
}

final todayDailyLogProvider = FutureProvider<DailyLog?>((ref) async {
  final uid = ref.watch(authStateProvider).value?.uid;
  if (uid == null) return null;
  final today = DateTime.now();
  return ref
      .read(firestoreServiceProvider)
      .getDocument(uid, 'dailyLogs', _dailyDocId(today), DailyLog.fromMap);
});

final saveDailyLogProvider = Provider<Future<void> Function(DailyLog)>((ref) {
  final firestore = ref.read(firestoreServiceProvider);
  return (log) async {
    final uid = ref.read(authStateProvider).value?.uid;
    if (uid == null) return;
    await firestore.setDocument(
      uid,
      'dailyLogs',
      log.documentId,
      log.toMap(),
      merge: true,
    );
    ref.invalidate(todayDailyLogProvider);
  };
});
