import 'package:cloud_firestore/cloud_firestore.dart';

/// Una sesión con evidencia puede conservarse aunque sus series sean ilegibles.
class WorkoutSession {
  final String id;
  final DateTime fecha;
  final String? fechaDia;
  final bool attendanceEvidence;
  final bool partial;
  const WorkoutSession({
    required this.id,
    required this.fecha,
    this.fechaDia,
    this.attendanceEvidence = true,
    this.partial = false,
  });

  factory WorkoutSession.fromMap(Map<String, dynamic> map, String id) {
    final timestamp = map['fecha'] ?? map['inicio'];
    if (timestamp is! Timestamp) {
      throw const FormatException('La sesión no contiene una fecha válida.');
    }
    return WorkoutSession(
      id: id,
      fecha: timestamp.toDate(),
      fechaDia: map['fechaDia'] as String?,
      attendanceEvidence:
          map['ownershipOther'] != true &&
          map['ownershipPending'] != true &&
          (map['trainingDayEvidence'] != null || map['estado'] == 'finalizada'),
      partial:
          map['completeness'] is Map &&
          (map['completeness'] as Map)['status'] == 'partial',
    );
  }

  DateTime get day =>
      DateTime.tryParse(fechaDia ?? '') ??
      DateTime(fecha.year, fecha.month, fecha.day);
}
