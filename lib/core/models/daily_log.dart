import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class DailyLog {
  final DateTime fecha;
  final double pesoCorporalLbs;
  final double horasSueno;
  final int calidadSueno;
  final int estresGeneral;
  final int pasosDiarios;
  final int motivacion;
  final int hambreSaciedad;
  final double proteinaG;
  final double carbosG;
  final double grasaG;
  final TimeOfDay? horaComidaPre;
  final TimeOfDay? horaComidaPost;

  const DailyLog({
    required this.fecha,
    required this.pesoCorporalLbs,
    required this.horasSueno,
    required this.calidadSueno,
    required this.estresGeneral,
    required this.pasosDiarios,
    required this.motivacion,
    required this.hambreSaciedad,
    required this.proteinaG,
    required this.carbosG,
    required this.grasaG,
    this.horaComidaPre,
    this.horaComidaPost,
  });

  double get caloriasTotales => proteinaG * 4 + carbosG * 4 + grasaG * 9;

  String get documentId =>
      '${fecha.year.toString().padLeft(4, '0')}-${fecha.month.toString().padLeft(2, '0')}-${fecha.day.toString().padLeft(2, '0')}';

  factory DailyLog.fromMap(Map<String, dynamic> map) {
    return DailyLog(
      fecha: (map['fecha'] as Timestamp).toDate(),
      pesoCorporalLbs: (map['pesoCorporalLbs'] as num?)?.toDouble() ?? 0,
      horasSueno: (map['horasSueno'] as num?)?.toDouble() ?? 0,
      calidadSueno: map['calidadSueno'] as int? ?? 5,
      estresGeneral: map['estresGeneral'] as int? ?? 5,
      pasosDiarios: map['pasosDiarios'] as int? ?? 0,
      motivacion: map['motivacion'] as int? ?? 5,
      hambreSaciedad: map['hambreSaciedad'] as int? ?? 5,
      proteinaG: (map['proteinaG'] as num?)?.toDouble() ?? 0,
      carbosG: (map['carbosG'] as num?)?.toDouble() ?? 0,
      grasaG: (map['grasaG'] as num?)?.toDouble() ?? 0,
      horaComidaPre: _decodeTimeOfDay(map['horaComidaPre'] as String?),
      horaComidaPost: _decodeTimeOfDay(map['horaComidaPost'] as String?),
    );
  }

  Map<String, dynamic> toMap() => {
    'fecha': Timestamp.fromDate(fecha),
    'horasSueno': horasSueno,
    'calidadSueno': calidadSueno,
    'estresGeneral': estresGeneral,
    'pasosDiarios': pasosDiarios,
    'motivacion': motivacion,
    'hambreSaciedad': hambreSaciedad,
    'proteinaG': proteinaG,
    'carbosG': carbosG,
    'grasaG': grasaG,
    'caloriasTotales': caloriasTotales,
    'horaComidaPre': _encodeTimeOfDay(horaComidaPre),
    'horaComidaPost': _encodeTimeOfDay(horaComidaPost),
  };

  static String? _encodeTimeOfDay(TimeOfDay? t) {
    if (t == null) return null;
    return '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
  }

  static TimeOfDay? _decodeTimeOfDay(String? s) {
    if (s == null || !s.contains(':')) return null;
    final parts = s.split(':');
    return TimeOfDay(hour: int.parse(parts[0]), minute: int.parse(parts[1]));
  }
}
