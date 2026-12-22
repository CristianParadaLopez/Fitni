import 'package:cloud_firestore/cloud_firestore.dart';

class FatigueLog {
  final DateTime fecha;
  final int pectoral;
  final int espalda;
  final int trapecios;
  final int cuadriceps;
  final int isquiosurales;
  final int gluteo;
  final int aductores;
  final int abductores;
  final int deltoidesAnterior;
  final int deltoidesLateral;
  final int deltoidesPosterior;
  final int biceps;
  final int triceps;
  final int antebrazos;
  final int gemelos;
  final int abdominales;
  final int cuello;
  final int lumbares;

  const FatigueLog({
    required this.fecha,
    required this.pectoral,
    required this.espalda,
    required this.trapecios,
    required this.cuadriceps,
    required this.isquiosurales,
    required this.gluteo,
    required this.aductores,
    required this.abductores,
    required this.deltoidesAnterior,
    required this.deltoidesLateral,
    required this.deltoidesPosterior,
    required this.biceps,
    required this.triceps,
    required this.antebrazos,
    required this.gemelos,
    required this.abdominales,
    required this.cuello,
    required this.lumbares,
  });

  String get documentId =>
      '${fecha.year.toString().padLeft(4, '0')}-${fecha.month.toString().padLeft(2, '0')}-${fecha.day.toString().padLeft(2, '0')}';

  factory FatigueLog.fromMap(Map<String, dynamic> map) {
    return FatigueLog(
      fecha: (map['fecha'] as Timestamp).toDate(),
      pectoral: map['pectoral'] as int? ?? 1,
      espalda: map['espalda'] as int? ?? 1,
      trapecios: map['trapecios'] as int? ?? 1,
      cuadriceps: map['cuadriceps'] as int? ?? 1,
      isquiosurales: map['isquiosurales'] as int? ?? 1,
      gluteo: map['gluteo'] as int? ?? 1,
      aductores: map['aductores'] as int? ?? 1,
      abductores: map['abductores'] as int? ?? 1,
      deltoidesAnterior: map['deltoides_anterior'] as int? ?? 1,
      deltoidesLateral: map['deltoides_lateral'] as int? ?? 1,
      deltoidesPosterior: map['deltoides_posterior'] as int? ?? 1,
      biceps: map['biceps'] as int? ?? 1,
      triceps: map['triceps'] as int? ?? 1,
      antebrazos: map['antebrazos'] as int? ?? 1,
      gemelos: map['gemelos'] as int? ?? 1,
      abdominales: map['abdominales'] as int? ?? 1,
      cuello: map['cuello'] as int? ?? 1,
      lumbares: map['lumbares'] as int? ?? 1,
    );
  }

  Map<String, dynamic> toMap() => {
    'fecha': Timestamp.fromDate(fecha),
    'pectoral': pectoral,
    'espalda': espalda,
    'trapecios': trapecios,
    'cuadriceps': cuadriceps,
    'isquiosurales': isquiosurales,
    'gluteo': gluteo,
    'aductores': aductores,
    'abductores': abductores,
    'deltoides_anterior': deltoidesAnterior,
    'deltoides_lateral': deltoidesLateral,
    'deltoides_posterior': deltoidesPosterior,
    'biceps': biceps,
    'triceps': triceps,
    'antebrazos': antebrazos,
    'gemelos': gemelos,
    'abdominales': abdominales,
    'cuello': cuello,
    'lumbares': lumbares,
  };
}
